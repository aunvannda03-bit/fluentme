import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/app_controller.dart';
import '../../data/content/chinese_course.dart';
import 'course_screens.dart';

/// "Chinese from Zero" entry on the Chinese Academy page.
class CourseCard extends ConsumerWidget {
  const CourseCard({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final done = {...?ref.watch(appProvider).data.seen[coursePool]};
    final all = [for (final s in chineseCourse) ...s.lessons];
    final n = all.where((l) => done.contains(l.id)).length;
    final stage = chineseCourse.firstWhere((s) => s.lessons.any((l) => !done.contains(l.id)), orElse: () => chineseCourse.last);
    return Material(
      color: Colors.transparent,
      child: Ink(
        decoration: BoxDecoration(
          gradient: const LinearGradient(colors: [Color(0xFFF26B3A), Color(0xFFC2261B)], begin: Alignment.topLeft, end: Alignment.bottomRight),
          borderRadius: BorderRadius.circular(20),
          boxShadow: [BoxShadow(color: const Color(0xFFC2261B).withValues(alpha: 0.3), blurRadius: 14, offset: const Offset(0, 6))],
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: () => context.push('/chinese/course'),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                const Text('学', style: TextStyle(color: Colors.white, fontSize: 40, fontWeight: FontWeight.w700)),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    const Text('Chinese from Zero', style: TextStyle(color: Colors.white, fontSize: 19, fontWeight: FontWeight.w800)),
                    Text('5 stages · $n/${all.length} lessons done', style: const TextStyle(color: Colors.white, fontSize: 13)),
                  ]),
                ),
                const Icon(Icons.chevron_right_rounded, color: Colors.white),
              ]),
              const SizedBox(height: 10),
              ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: LinearProgressIndicator(value: all.isEmpty ? 0 : n / all.length, minHeight: 7, backgroundColor: Colors.white24, color: Colors.white),
              ),
              const SizedBox(height: 8),
              Text('Now: Stage ${stage.number} · ${stage.title}', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
            ]),
          ),
        ),
      ),
    );
  }
}
