import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/services/account.dart';
import '../../core/services/backend.dart';
import '../../core/theme/app_colors.dart';
import '../../shared/widgets/art.dart';
import '../../shared/widgets/common.dart';

class SignInScreen extends ConsumerStatefulWidget {
  const SignInScreen({super.key});
  @override
  ConsumerState<SignInScreen> createState() => _SignInScreenState();
}

class _SignInScreenState extends ConsumerState<SignInScreen> {
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _create = false;
  bool _busy = false;
  bool _hide = true;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  bool _validEmail(String e) => RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(e.trim());

  Future<void> _google() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await Account.signInWithGoogle();
      // The app returns here after Google; the auth listener opens Home.
    } catch (e) {
      setState(() => _error = e is AccountException ? e.message : friendlyAuthError(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _submit() async {
    final email = _email.text.trim(), pw = _password.text;
    if (_create && _name.text.trim().isEmpty) return setState(() => _error = 'Enter your name.');
    if (!_validEmail(email)) return setState(() => _error = 'Enter a valid email address.');
    if (pw.length < 8) return setState(() => _error = 'Use a password of at least 8 characters.');
    FocusScope.of(context).unfocus();
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      if (_create) {
        final signedIn = await Account.signUp(_name.text, email, pw);
        if (signedIn) _goHome();
        if (!signedIn && mounted) {
          setState(() => _error = 'Your account was created, but the server still asks for email confirmation. '
              'Check your inbox, or ask the administrator to turn confirmation off.');
        }
      } else {
        await Account.signIn(email, pw);
      }
      if (Account.signedIn) _goHome();
    } catch (e) {
      setState(() => _error = friendlyAuthError(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _forgot() async {
    final ctrl = TextEditingController(text: _email.text.trim());
    final sent = await showDialog<bool>(
      context: context,
      builder: (c) {
        var busy = false;
        String? err;
        return StatefulBuilder(
          builder: (c, set) => AlertDialog(
            title: const Text('Forgot password'),
            content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('Enter the Gmail address of your account. The FluentMe administrator will set a new password and email it to you.'),
              const SizedBox(height: 12),
              TextField(controller: ctrl, keyboardType: TextInputType.emailAddress, decoration: const InputDecoration(labelText: 'Gmail address')),
              if (err != null) Padding(padding: const EdgeInsets.only(top: 8), child: Text(err!, style: const TextStyle(color: AppColors.error))),
            ]),
            actions: [
              TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancel')),
              FilledButton(
                onPressed: busy
                    ? null
                    : () async {
                        if (!_validEmail(ctrl.text)) return set(() => err = 'Enter a valid email address.');
                        set(() => busy = true);
                        try {
                          await Account.requestPasswordReset(ctrl.text);
                          if (c.mounted) Navigator.pop(c, true);
                        } catch (_) {
                          set(() {
                            busy = false;
                            err = 'Could not send the request. Check your connection and try again.';
                          });
                        }
                      },
                child: Text(busy ? 'Sending…' : 'Send request'),
              ),
            ],
          ),
        );
      },
    );
    ctrl.dispose();
    if (sent == true && mounted) {
      await showDialog<void>(
        context: context,
        builder: (c) => AlertDialog(
          icon: const Icon(Icons.mark_email_read_rounded, color: AppColors.success, size: 40),
          title: const Text('Request sent'),
          content: const Text('If an account exists for that email, the administrator will send you a new password by email. '
              'After signing in, you can change it in Profile.'),
          actions: [FilledButton(onPressed: () => Navigator.pop(c), child: const Text('OK'))],
        ),
      );
    }
  }

  bool _left = false;

  /// Leaves the sign-in screen once a session exists (email or Google).
  void _goHome() {
    if (_left || !mounted) return;
    _left = true;
    context.go('/home');
  }

  @override
  Widget build(BuildContext context) {
    // Signed in (including on return from Google): go straight to Home.
    ref.listen<AsyncValue<Object?>>(authUserProvider, (_, next) {
      if (next.hasError && mounted) {
        setState(() => _error = 'Google sign-in did not finish: ${friendlyAuthError(next.error!)}');
      } else if (next.value != null) {
        _goHome();
      }
    });
    if (ref.read(authUserProvider).value != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _goHome());
    }
    if (!Backend.ready) {
      return Scaffold(
        appBar: AppBar(title: const Text('Sign in')),
        body: const Padding(
          padding: EdgeInsets.all(20),
          child: Text('This build is not connected to the FluentMe server, so accounts are not available. Your progress is saved on this phone.'),
        ),
      );
    }
    final dark = isDark(context);
    return Scaffold(
      body: Stack(children: [
        const Positioned.fill(child: Scene(SceneKind.globe)),
        SafeArea(
          child: Column(children: [
            Align(
              alignment: Alignment.centerLeft,
              child: IconButton(
                onPressed: () => context.canPop() ? context.pop() : context.go('/splash'),
                icon: const Icon(Icons.arrow_back_rounded, color: Colors.white),
              ),
            ),
            const LogoMark(size: 64, withBackground: false),
            const SizedBox(height: 4),
            const Wordmark(size: 30, light: true),
            const SizedBox(height: 16),
            Expanded(
              child: Container(
                width: double.infinity,
                decoration: BoxDecoration(
                  color: dark ? AppColors.bgDark : Colors.white,
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
                ),
                child: ListView(padding: const EdgeInsets.fromLTRB(22, 24, 22, 24), children: [
                  Text(_create ? 'Create your account' : 'Welcome back',
                      style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 4),
                  Text(_create ? 'One step: you are signed in straight away.' : 'Sign in to use your AI teachers.',
                      style: TextStyle(color: mutedText(context))),
                  const SizedBox(height: 18),
                  _GoogleButton(onPressed: _busy ? null : _google),
                  const SizedBox(height: 16),
                  Row(children: [
                    const Expanded(child: Divider()),
                    Padding(padding: const EdgeInsets.symmetric(horizontal: 10), child: Text('or with email', style: TextStyle(color: mutedText(context), fontSize: 13))),
                    const Expanded(child: Divider()),
                  ]),
                  const SizedBox(height: 16),
                  if (_create) ...[
                    TextField(
                      controller: _name,
                      textCapitalization: TextCapitalization.words,
                      autofillHints: const [AutofillHints.name],
                      decoration: const InputDecoration(labelText: 'Your name', prefixIcon: Icon(Icons.person_outline_rounded)),
                    ),
                    const SizedBox(height: 12),
                  ],
                  TextField(
                    controller: _email,
                    keyboardType: TextInputType.emailAddress,
                    autofillHints: const [AutofillHints.email],
                    decoration: const InputDecoration(labelText: 'Email', prefixIcon: Icon(Icons.mail_outline_rounded)),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _password,
                    obscureText: _hide,
                    autofillHints: [_create ? AutofillHints.newPassword : AutofillHints.password],
                    onSubmitted: (_) => _submit(),
                    decoration: InputDecoration(
                      labelText: 'Password',
                      prefixIcon: const Icon(Icons.lock_outline_rounded),
                      suffixIcon: IconButton(
                        onPressed: () => setState(() => _hide = !_hide),
                        icon: Icon(_hide ? Icons.visibility_outlined : Icons.visibility_off_outlined),
                        tooltip: _hide ? 'Show password' : 'Hide password',
                      ),
                    ),
                  ),
                  if (!_create)
                    Align(alignment: Alignment.centerRight, child: TextButton(onPressed: _busy ? null : _forgot, child: const Text('Forgot password?'))),
                  if (_error != null)
                    Container(
                      margin: const EdgeInsets.only(top: 8),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(color: AppColors.error.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(12)),
                      child: Text(_error!, style: const TextStyle(color: AppColors.error)),
                    ),
                  const SizedBox(height: 14),
                  FilledButton(
                    onPressed: _busy ? null : _submit,
                    child: _busy
                        ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 3, color: Colors.white))
                        : Text(_create ? 'Create account' : 'Sign in'),
                  ),
                  const SizedBox(height: 8),
                  TextButton(
                    onPressed: _busy ? null : () => setState(() {
                      _create = !_create;
                      _error = null;
                    }),
                    child: Text(_create ? 'I already have an account · Sign in' : 'New to FluentMe? Create an account'),
                  ),
                  if (_create)
                    Text(
                      'Your name, email and learning progress are visible to the FluentMe administrator so they can support you.',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 12, color: mutedText(context)),
                    ),
                ]),
              ),
            ),
          ]),
        ),
      ]),
    );
  }
}

class _GoogleButton extends StatelessWidget {
  const _GoogleButton({required this.onPressed});
  final VoidCallback? onPressed;
  @override
  Widget build(BuildContext context) => OutlinedButton(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size.fromHeight(52),
          backgroundColor: Colors.white,
          foregroundColor: const Color(0xFF1F1F1F),
          side: const BorderSide(color: Color(0xFFDADCE0)),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(26)),
        ),
        onPressed: onPressed,
        child: const Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          SizedBox(width: 22, height: 22, child: CustomPaint(painter: _GoogleG())),
          SizedBox(width: 12),
          Text('Continue with Google', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
        ]),
      );
}

/// The multicoloured "G" used on Google sign-in buttons.
class _GoogleG extends CustomPainter {
  const _GoogleG();
  @override
  void paint(Canvas canvas, Size s) {
    final r = s.width / 2, c = Offset(r, r);
    final stroke = s.width * 0.2;
    final rect = Rect.fromCircle(center: c, radius: r - stroke / 2);
    Paint p(Color col) => Paint()
      ..color = col
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke;
    const deg = 3.14159265 / 180;
    canvas.drawArc(rect, -40 * deg, -100 * deg, false, p(const Color(0xFFEA4335)));
    canvas.drawArc(rect, -140 * deg, -90 * deg, false, p(const Color(0xFFFBBC05)));
    canvas.drawArc(rect, -230 * deg, -95 * deg, false, p(const Color(0xFF34A853)));
    canvas.drawArc(rect, 35 * deg, -75 * deg, false, p(const Color(0xFF4285F4)));
    canvas.drawRect(Rect.fromLTWH(r, r - stroke / 2, r - stroke / 4, stroke), Paint()..color = const Color(0xFF4285F4));
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
