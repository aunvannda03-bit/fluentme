// Runs FluentMe migrations against PGlite with a Supabase-like auth stub,
// then checks RLS isolation and integrity constraints.
import { PGlite } from '@electric-sql/pglite';
import { readFileSync, readdirSync } from 'node:fs';
import { join } from 'node:path';

const dir = process.argv[2];
const db = new PGlite();
let pass = 0, fail = 0;
const ok = (name) => { pass++; console.log('  ✓', name); };
const bad = (name, e) => { fail++; console.log('  ✗', name, e ? `— ${e}` : ''); };

async function expectOk(name, sql) {
  try { await db.exec(sql); ok(name); } catch (e) { bad(name, e.message); }
}
async function expectErr(name, sql, re) {
  try { await db.exec(sql); bad(name, 'expected an error'); }
  catch (e) { (!re || re.test(e.message)) ? ok(name) : bad(name, e.message); }
}
async function val(sql) { const r = await db.query(sql); return r.rows[0] ? Object.values(r.rows[0])[0] : undefined; }
async function expectVal(name, sql, expected) {
  try { const v = await val(sql); String(v) === String(expected) ? ok(name) : bad(name, `got ${v}, want ${expected}`); }
  catch (e) { bad(name, e.message); }
}
const as = (uid) => `reset role; select set_config('request.jwt.claim.sub', '${uid}', false); set role authenticated;`;

// --- Supabase stub -----------------------------------------------------------
await db.exec(`
  create role anon nologin; create role authenticated nologin; create role service_role nologin bypassrls;
  create schema auth;
  create table auth.users (id uuid primary key default gen_random_uuid(), email varchar(255), raw_user_meta_data jsonb default '{}', raw_app_meta_data jsonb default '{}', created_at timestamptz default now(), last_sign_in_at timestamptz);
  create table auth.identities (id uuid primary key default gen_random_uuid(), user_id uuid references auth.users(id) on delete cascade, provider text, identity_data jsonb);
  create function auth.uid() returns uuid language sql stable as
    $$ select nullif(current_setting('request.jwt.claim.sub', true), '')::uuid $$;
  grant usage on schema auth, public to anon, authenticated, service_role;
  grant execute on function auth.uid() to anon, authenticated;
  alter default privileges in schema public grant all on tables to anon, authenticated, service_role;
  alter default privileges in schema public grant all on functions to anon, authenticated, service_role;
`);

console.log('Applying migrations');
for (const f of readdirSync(dir).filter((f) => f.endsWith('.sql')).sort()) {
  try { await db.exec(readFileSync(join(dir, f), 'utf8')); ok(f); }
  catch (e) { bad(f, e.message); process.exit(1); }
}

const A = '11111111-1111-1111-1111-111111111111';
const B = '22222222-2222-2222-2222-222222222222';
await db.exec(`insert into auth.users (id, email, raw_user_meta_data, raw_app_meta_data) values
  ('${A}', 'alice@example.com', '{"display_name":"Alice"}', '{"provider":"email"}'),
  ('${B}', 'bob@example.com', '{"full_name":"Bob Google"}', '{"provider":"google"}');`);

console.log('Signup trigger');
await expectVal('profile created with display name', `select display_name from profiles where id='${A}'`, 'Alice');
await expectVal('preferences default 60 = 30 + 30', `select daily_goal_minutes||'='||english_minutes||'+'||chinese_minutes from learner_preferences where user_id='${A}'`, '60=30+30');
await expectVal('streak row created', `select count(*) from learning_streaks`, 2);

console.log('RLS isolation');
await db.exec(as(A));
await expectVal('A sees only own profile', `select count(*) from profiles`, 1);
await expectVal('A cannot see B preferences', `select count(*) from learner_preferences where user_id='${B}'`, 0);
await expectOk('A updates own display name', `update profiles set display_name='Alice L' where id='${A}'`);
await expectVal('A update on B profile affects 0 rows', `with u as (update profiles set display_name='x' where id='${B}' returning 1) select count(*) from u`, 0);
await expectErr('A cannot change profile id column', `update profiles set id='${B}' where id='${A}'`, /permission denied/);
await expectOk('A creates English programme (B1)', `insert into language_programmes (user_id, language, current_level) values ('${A}','en','B1')`);
await expectOk('A creates Chinese programme (beginner)', `insert into language_programmes (user_id, language, current_level) values ('${A}','zh','beginner')`);
await expectErr('A cannot create programme for B', `insert into language_programmes (user_id, language, current_level) values ('${B}','en','B2')`, /row-level security/);
await expectErr('A cannot write streaks', `update learning_streaks set current_streak=99`, /permission denied/);
await expectErr('A cannot insert HSK syllabus', `insert into hsk_syllabus_versions (code, display_name) values ('HSK9.9','x')`, /permission denied/);
await expectVal('A can read HSK 3.0 levels', `select count(*) from hsk_levels l join hsk_syllabus_versions v on v.id=l.syllabus_version_id where v.code='HSK3.0'`, 9);

console.log('Language separation');
await expectErr('English programme rejects HSK level', `update language_programmes set current_level='hsk1' where language='en'`, /level_matches_language/);
await expectOk('IELTS 7.5 goal on English programme', `insert into learning_goals (user_id, programme_id, language, goal_type, target_value)
  select '${A}', id, 'en', 'ielts_overall', 7.5 from language_programmes where language='en'`);
await expectErr('IELTS goal rejects 7.3 (half-band steps)', `insert into learning_goals (user_id, programme_id, language, goal_type, target_value)
  select '${A}', id, 'en', 'ielts_overall', 7.3 from language_programmes where language='en'`, /goal_matches_language/);
await expectErr('IELTS goal cannot attach to Chinese programme', `insert into learning_goals (user_id, programme_id, language, goal_type, target_value)
  select '${A}', id, 'en', 'ielts_overall', 7 from language_programmes where language='zh'`, /foreign key/);
await expectErr('Second active IELTS goal rejected', `insert into learning_goals (user_id, programme_id, language, goal_type, target_value)
  select '${A}', id, 'en', 'ielts_overall', 8 from language_programmes where language='en'`, /learning_goals_one_active/);

console.log('Plans and completions');
await expectOk('A creates today plan + items', `
  insert into daily_plans (id, user_id, plan_date, total_minutes) values ('aaaaaaaa-0000-0000-0000-000000000001','${A}', current_date, 60);
  insert into daily_plan_items (id, plan_id, user_id, language, skill, planned_minutes, position) values
   ('bbbbbbbb-0000-0000-0000-000000000001','aaaaaaaa-0000-0000-0000-000000000001','${A}','en','speaking',8,0),
   ('bbbbbbbb-0000-0000-0000-000000000002','aaaaaaaa-0000-0000-0000-000000000001','${A}','zh','pinyin',5,1);`);
await expectErr('Pinyin item rejected for English', `insert into daily_plan_items (plan_id, user_id, language, skill, planned_minutes, position)
  values ('aaaaaaaa-0000-0000-0000-000000000001','${A}','en','pinyin',5,2)`, /item_skill_matches_language/);
await expectErr('Chinese completion cannot link to English plan item', `insert into lesson_completions (user_id, language, skill, lesson_ref, plan_item_id, duration_seconds)
  values ('${A}','zh','speaking','zh-basics-1','bbbbbbbb-0000-0000-0000-000000000001',300)`, /foreign key/);
await expectErr('Score without source rejected', `insert into lesson_completions (user_id, language, skill, lesson_ref, duration_seconds, score, max_score)
  values ('${A}','en','reading','r1',300,7,10)`, /score_has_source/);
await expectErr('Client cannot store ai_estimate', `insert into lesson_completions (user_id, language, skill, lesson_ref, duration_seconds, score, max_score, score_source)
  values ('${A}','en','writing','w1',600,6.5,9,'ai_estimate')`, /row-level security/);
await expectOk('Client stores objective quiz score', `insert into lesson_completions (user_id, language, skill, lesson_ref, duration_seconds, score, max_score, score_source, plan_item_id)
  values ('${A}','en','speaking','s1',480,8,10,'objective','bbbbbbbb-0000-0000-0000-000000000001')`);
await expectErr('Completions are append-only', `update lesson_completions set score=10`, /permission denied/);

console.log('Streaks');
await expectVal('first completion → streak 1', `select current_streak from learning_streaks`, 1);
await db.exec(`reset role;`);
await db.exec(`insert into lesson_completions (user_id, language, skill, lesson_ref, duration_seconds, completed_at) values
  ('${A}','zh','vocabulary','v1',300, now()), ('${A}','zh','vocabulary','v2',300, now() + interval '1 day')`);
await expectVal('same day no change, next day → 2', `select current_streak from learning_streaks where user_id='${A}'`, 2);
await db.exec(`insert into lesson_completions (user_id, language, skill, lesson_ref, duration_seconds, completed_at) values
  ('${A}','en','reading','r2',300, now() + interval '4 days')`);
await expectVal('gap resets current to 1', `select current_streak from learning_streaks where user_id='${A}'`, 1);
await expectVal('longest kept at 2', `select longest_streak from learning_streaks where user_id='${A}'`, 2);

console.log('AI quota');
await db.exec(`reset role; grant execute on function public.consume_ai_quota(uuid, integer, integer) to service_role;`);
await expectVal('quota allows first request', `select public.consume_ai_quota('${A}', 2, 0)`, true);
await expectVal('quota allows second request', `select public.consume_ai_quota('${A}', 2, 0)`, true);
await expectVal('quota blocks third request (limit 2)', `select public.consume_ai_quota('${A}', 2, 0)`, false);
await expectVal('burst limit blocks rapid request', `select public.consume_ai_quota('${B}', 10, 60000) and public.consume_ai_quota('${B}', 10, 60000)`, false);
await db.exec(as(A));
await expectErr('learner cannot call quota function', `select public.consume_ai_quota('${A}', 999, 0)`, /permission denied/);
await expectVal('learner sees own usage only', `select count(*) from ai_usage`, 1);
await expectErr('learner cannot edit usage', `update ai_usage set requests = 0`, /permission denied/);

console.log('Admin and accounts');
const ADM = '33333333-3333-3333-3333-333333333333';
await db.exec(`reset role;`);
await expectVal('Google full_name used as display name', `select display_name from profiles where id='${B}'`, 'Bob Google');
await expectErr('admin email cannot sign up with a password', `insert into auth.users (email, raw_app_meta_data) values ('AunVannda06@gmail.com', '{"provider":"email"}')`, /only sign in with Google/);
await expectErr('password account cannot change its email to the admin email', `update auth.users set email='aunvannda06@gmail.com' where id='${A}'`, /only sign in with Google/);
await expectOk('admin signs up with Google', `insert into auth.users (id, email, raw_app_meta_data) values ('${ADM}', 'aunvannda06@gmail.com', '{"provider":"google"}');
  insert into auth.identities (user_id, provider, identity_data) values ('${ADM}', 'google', '{"email":"aunvannda06@gmail.com","email_verified":true}');`);
await db.exec(as(B));
await expectVal('normal learner is not admin', `select public.is_admin()`, false);
await expectOk('learner uploads own summary', `insert into learner_summaries (user_id, display_name, en_minutes_total, streak) values ('${B}', 'Bob', 42, 3)`);
await expectErr('learner cannot write another summary', `insert into learner_summaries (user_id) values ('${ADM}')`, /row-level security/);
await expectErr('learner cannot list learners', `select * from public.admin_list_learners()`, /Not authorised/);
await expectVal('learner sees no reset requests', `select count(*) from password_reset_requests`, 0);
await db.exec(`reset role;`);
await expectOk('reset request recorded for existing account', `select public.request_password_reset(' Bob@Example.com ')`);
await expectOk('duplicate request within 15 min ignored', `select public.request_password_reset('bob@example.com')`);
await expectOk('unknown email silently ignored', `select public.request_password_reset('nobody@example.com')`);
await expectVal('one pending request stored', `select count(*) from password_reset_requests`, 1);
await db.exec(as(ADM));
await expectVal('Google admin is admin', `select public.is_admin()`, true);
await expectVal('admin lists all learners', `select count(*) from public.admin_list_learners()`, 3);
await expectVal('admin sees learner minutes', `select en_minutes_total from public.admin_list_learners() where email='bob@example.com'`, 42);
await expectVal('admin sees reset request', `select email from password_reset_requests`, 'bob@example.com');
await expectOk('admin closes request', `update password_reset_requests set status='done', handled_at=now()`);
await expectErr('admin cannot change request email', `update password_reset_requests set email='x@y.z'`, /permission denied/);
console.log('Backups');
await db.exec(as(A));
await expectOk('learner saves a backup', `insert into user_backups (data) values ('{"fm.profile":{"name":"A"}}')`);
await expectOk('learner updates own backup', `update user_backups set data='{"x":1}', updated_at=now()`);
await db.exec(as(B));
await expectVal('other learner cannot see it', `select count(*) from user_backups`, 0);
await expectErr('cannot write a backup for someone else', `insert into user_backups (user_id, data) values ('${A}', '{}')`, /row-level security/);
await db.exec(as(ADM));
await expectVal('admin cannot read learner backups', `select count(*) from user_backups`, 0);
await db.exec(`reset role;`);
console.log('Library');
const F = 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa/note-verbale.pdf';
await expectOk('admin adds a library item', `insert into library_items (title, category, file_path) values ('Note verbale template', 'note_verbale', '${F}')`);
await expectOk('IELTS item with a skill', `insert into library_items (title, category, subcategory, file_path) values ('Reading test', 'ielts', 'reading', 'cccccccc-cccc-cccc-cccc-cccccccccccc/r.pdf')`);
await expectErr('skill only for IELTS', `insert into library_items (title, category, subcategory, file_path) values ('x', 'grammar', 'reading', 'dddddddd-dddd-dddd-dddd-dddddddddddd/g.pdf')`, /library_subcategory_valid/);
await expectOk('General Knowledge with a sub-topic', `insert into library_items (title, category, subcategory, file_path) values ('ASEAN facts', 'general', 'asean', 'ffffffff-ffff-ffff-ffff-ffffffffffff/a.pdf')`);
await expectErr('IELTS skill not valid for General Knowledge', `insert into library_items (title, category, subcategory, file_path) values ('x', 'general', 'reading', '99999999-9999-9999-9999-999999999999/x.pdf')`, /library_subcategory_valid/);
await expectOk('General Knowledge: Administration topic', `insert into library_items (title, category, subcategory, file_path) values ('Admin law', 'general', 'administration', 'eeeeeeee-1111-eeee-eeee-eeeeeeeeeeee/b.pdf')`);
await expectOk('remove test general item', `delete from library_items where category='general'`);
await expectErr('unknown type rejected', `insert into library_items (title, category, file_path) values ('x', 'press_conference', 'eeeeeeee-eeee-eeee-eeee-eeeeeeeeeeee/p.pdf')`, /category_check/);
await expectOk('remove test IELTS item', `delete from library_items where category='ielts'`);
await expectErr('cannot publish before processing', `update library_items set published = true`, /publish_only_ready/);
await expectErr('bad file path rejected', `insert into library_items (title, file_path) values ('x', '../etc/passwd')`, /check/);
await expectOk('admin saves a lesson', `select library_save_lesson((select id from library_items limit 1), 3, 'text', '{"summary":"s"}'::jsonb)`);
await expectVal('lesson saved and ready', `select status || ':' || pages || ':' || (lesson->>'summary') from library_items`, 'ready:3:s');
await expectOk('admin publishes', `update library_items set published=true`);
await db.exec(as(B));
await expectVal('learner sees published item', `select count(*) from library_items`, 1);
await expectErr('learner cannot add items', `insert into library_items (title, file_path) values ('x', 'bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbbbbbb/x.pdf')`, /row-level security/);
await expectVal('learner update affects 0 rows', `with u as (update library_items set title='hacked' returning 1) select count(*) from u`, 0);
await expectErr('learner cannot write lesson content', `update library_items set lesson='{}'`, /permission denied/);
await expectErr('learner cannot call the save function', `select library_save_lesson((select id from library_items limit 1), 1, 'x', '{}'::jsonb)`, /admin only/);
await db.exec(as(ADM));
await expectOk('admin unpublishes', `update library_items set published=false`);
await db.exec(as(B));
await expectVal('learner no longer sees unpublished item', `select count(*) from library_items`, 0);
await db.exec(`reset role;`);
await db.exec(as(ADM));
await db.exec(`reset role; update auth.identities set identity_data = '{"email":"aunvannda06@gmail.com","email_verified":false}' where user_id='${ADM}';`);
await db.exec(as(ADM));
await expectVal('unverified Google email is not admin', `select public.is_admin()`, false);
await db.exec(`reset role;`);

console.log('Anon + B + account deletion');
await db.exec(`set role anon;`);
await expectErr('anon cannot read profiles', `select * from profiles`, /permission denied/);
await db.exec(as(B));
await db.exec(`set role anon;`);
await db.exec(as(B));
await expectVal('B sees none of A plans', `select count(*) from daily_plan_items`, 0);
await expectVal('B sees none of A completions', `select count(*) from lesson_completions`, 0);
await db.exec(`reset role; delete from auth.users where id='${A}';`);
await expectVal('deleting auth user cascades all data', `select (select count(*) from profiles where id='${A}') + (select count(*) from lesson_completions) + (select count(*) from daily_plans) + (select count(*) from learning_goals) + (select count(*) from ai_usage where user_id='${A}')`, 0);
await expectVal('HSK 2.0 kept separate (6 levels, historical)', `select count(*) from hsk_levels l join hsk_syllabus_versions v on v.id=l.syllabus_version_id where v.code='HSK2.0' and v.is_historical`, 6);

console.log(`\n${pass} passed, ${fail} failed`);
process.exit(fail ? 1 : 0);
