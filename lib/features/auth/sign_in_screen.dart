import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/services/backend.dart';
import '../../shared/widgets/art.dart';
import '../../shared/widgets/common.dart';

class SignInScreen extends StatefulWidget {
  const SignInScreen({super.key});
  @override
  State<SignInScreen> createState() => _SignInScreenState();
}

class _SignInScreenState extends State<SignInScreen> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _busy = false;
  bool _create = false;
  String? _error;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final email = _email.text.trim();
    final pw = _password.text;
    if (!email.contains('@') || pw.length < 8) {
      setState(() => _error = 'Enter a valid email and a password of at least 8 characters.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final auth = Supabase.instance.client.auth;
      if (_create) {
        final res = await auth.signUp(email: email, password: pw);
        if (res.session == null && mounted) {
          showMessage(context, 'Check your email to confirm your account, then sign in.');
          setState(() => _create = false);
          return;
        }
      } else {
        await auth.signInWithPassword(email: email, password: pw);
      }
      if (mounted) context.canPop() ? context.pop() : context.go('/home');
    } on AuthException catch (e) {
      setState(() => _error = e.message);
    } catch (_) {
      setState(() => _error = 'Could not reach the server. Check your connection and try again.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!Backend.ready) {
      return Scaffold(
        appBar: AppBar(title: const Text('Sign in')),
        body: const Padding(
          padding: EdgeInsets.all(20),
          child: Text('This build is not connected to a FluentMe server, so accounts are not available. '
              'Your progress is saved on this phone.'),
        ),
      );
    }
    return Scaffold(
      appBar: AppBar(title: Text(_create ? 'Create account' : 'Sign in')),
      body: ListView(padding: const EdgeInsets.all(20), children: [
        const Center(child: LogoMark(size: 72)),
        const SizedBox(height: 20),
        TextField(
          controller: _email,
          keyboardType: TextInputType.emailAddress,
          autofillHints: const [AutofillHints.email],
          decoration: const InputDecoration(labelText: 'Email'),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _password,
          obscureText: true,
          autofillHints: [_create ? AutofillHints.newPassword : AutofillHints.password],
          decoration: const InputDecoration(labelText: 'Password'),
          onSubmitted: (_) => _submit(),
        ),
        if (_error != null) ...[
          const SizedBox(height: 10),
          Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
        ],
        const SizedBox(height: 18),
        FilledButton(
          onPressed: _busy ? null : _submit,
          child: _busy
              ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 3))
              : Text(_create ? 'Create account' : 'Sign in'),
        ),
        TextButton(
          onPressed: () => setState(() => _create = !_create),
          child: Text(_create ? 'I already have an account' : 'Create a new account'),
        ),
      ]),
    );
  }
}
