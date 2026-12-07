import 'package:material_ui/material_ui.dart';

import '../core/app_state.dart';
import '../core/auth_service.dart';
import '../widgets/wood_frame.dart';
import 'app_shell.dart';

/// First-run sign-in: Google, Facebook, or play as a guest with a name and
/// avatar.
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _name = TextEditingController();
  int _avatar = 0;
  SocialProvider? _busy;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _go() {
    appState.login(_name.text, _avatar);
    Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const AppShell()));
  }

  Future<void> _social(SocialProvider p) async {
    if (_busy != null) return;
    setState(() => _busy = p);
    final r = await AuthService.signIn(p);
    if (!mounted) return;
    setState(() => _busy = null);
    if (r.success) {
      // Use the account's first name unless the player typed one.
      final typed = _name.text.trim();
      final fromAccount = (r.displayName ?? '').trim().split(' ').first;
      final n = typed.isNotEmpty ? typed : fromAccount;
      appState.login(n.length > 12 ? n.substring(0, 12) : n, _avatar);
      Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (_) => const AppShell()));
    } else if (!r.cancelled) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(r.error ?? 'Sign-in failed')));
    }
  }

  Widget _socialButton(SocialProvider p) {
    final google = p == SocialProvider.google;
    final busy = _busy == p;
    return SizedBox(
      height: 54,
      child: FilledButton.icon(
        style: FilledButton.styleFrom(
          backgroundColor: google ? Colors.white : const Color(0xFF1877F2),
          foregroundColor: google ? Colors.black87 : Colors.white,
        ),
        onPressed: _busy == null ? () => _social(p) : null,
        icon: busy
            ? const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(strokeWidth: 2))
            : google
                ? const Text('G',
                    style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w900,
                        color: Color(0xFFDB4437)))
                : const Text('f',
                    style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w900,
                        color: Colors.white)),
        label: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
              google ? 'Continue with Google' : 'Continue with Facebook',
              maxLines: 1,
              style:
                  const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: TableBackground(
        child: SafeArea(
          child: ListView(
            padding: const EdgeInsets.all(22),
            children: [
              const SizedBox(height: 10),
              const Center(child: Text('👑', style: TextStyle(fontSize: 54))),
              const Center(
                child: Text('LOGIN TO CONTINUE',
                    style: TextStyle(fontSize: 26, fontWeight: FontWeight.w900)),
              ),
              const SizedBox(height: 20),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(18),
                  color: const Color(0xFF0E2A66),
                  border: Border.all(color: Colors.amber, width: 2),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        _Perk(Icons.cloud_done, 'Saved on\nthis device'),
                        _Perk(Icons.emoji_events, 'Win\nrewards'),
                        _Perk(Icons.diamond, '+50\ngems'),
                      ],
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: _name,
                      maxLength: 12,
                      decoration: InputDecoration(
                        labelText: 'Your name',
                        counterText: '',
                        border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14)),
                      ),
                    ),
                    const SizedBox(height: 12),
                    const Text('Pick an avatar',
                        style: TextStyle(fontWeight: FontWeight.w800)),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      children: [
                        for (var i = 0; i < avatarEmojis.length; i++)
                          GestureDetector(
                            onTap: () => setState(() => _avatar = i),
                            child: Container(
                              width: 48,
                              height: 48,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: const Color(0xFF1E1A33),
                                border: Border.all(
                                    color: i == _avatar
                                        ? Colors.amber
                                        : Colors.white24,
                                    width: 3),
                              ),
                              child: Text(avatarEmojis[i],
                                  style: const TextStyle(fontSize: 24)),
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              _socialButton(SocialProvider.google),
              const SizedBox(height: 10),
              _socialButton(SocialProvider.facebook),
              const SizedBox(height: 14),
              const Center(
                child: Text('OR',
                    style: TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.w900,
                        color: Colors.amber)),
              ),
              const SizedBox(height: 10),
              SizedBox(
                height: 58,
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFF1E88E5),
                    side: const BorderSide(color: Colors.amber, width: 3),
                  ),
                  onPressed: _go,
                  child: const Text('Play as Guest',
                      style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900)),
                ),
              ),
              const SizedBox(height: 10),
              const Text(
                'Your progress is stored on this device. Signing in links your online identity.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.white60, fontSize: 12.5),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Perk extends StatelessWidget {
  const _Perk(this.icon, this.text);
  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) => Expanded(
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Column(
            children: [
              Icon(icon, color: Colors.lightBlueAccent, size: 30),
              const SizedBox(height: 4),
              Text(text,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                      fontSize: 12, fontWeight: FontWeight.w700)),
            ],
          ),
        ),
      );
}
