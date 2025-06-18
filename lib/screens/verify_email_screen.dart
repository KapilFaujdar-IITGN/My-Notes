import 'login_screen.dart';
import 'home_screen.dart';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';

class VerifyEmailScreen extends StatefulWidget {
  const VerifyEmailScreen({super.key});

  @override
  State<VerifyEmailScreen> createState() => _VerifyEmailScreenState();
}

class _VerifyEmailScreenState extends State<VerifyEmailScreen> {
  Timer? _pollTimer;
  Timer? _cooldownTimer;
  int _secondsRemaining = 0;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _sendVerificationEmail();
    _startPolling();
  }

  Future<void> _sendVerificationEmail() async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      await user?.sendEmailVerification();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Verification email sent")),
      );
      _startCooldown();
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Error: ${e.toString()}")),
      );
    }
  }

  void _startCooldown() {
    setState(() => _secondsRemaining = 60);
    _cooldownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_secondsRemaining == 0) {
        timer.cancel();
      } else {
        setState(() => _secondsRemaining--);
      }
    });
  }

  void _startPolling() {
    _pollTimer = Timer.periodic(const Duration(seconds: 5), (_) async {
      final user = FirebaseAuth.instance.currentUser;
      await user?.reload();
      if (user != null && user.emailVerified) {
        _pollTimer?.cancel();
        if (!mounted) return;
        Navigator.pushNamedAndRemoveUntil(context, '/home', (route) => false);
      }
    });
  }

  Future<void> _checkVerificationManually() async {
    setState(() => _isLoading = true);
    final user = FirebaseAuth.instance.currentUser;
    await user?.reload();
    if (user != null && user.emailVerified) {
      Navigator.pushNamedAndRemoveUntil(context, '/home', (route) => false);
    } else {
      setState(() => _isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Still not verified")),
      );
    }
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    _cooldownTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text("Verify Email")),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Center(
          child: _isLoading
              ? const CircularProgressIndicator()
              : Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.email_outlined, size: 80, color: theme.colorScheme.primary),
                    const SizedBox(height: 24),
                    Text(
                      "A verification email has been sent to your email address.",
                      style: const TextStyle(fontSize: 16),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 32),
                    ElevatedButton.icon(
                      onPressed: _secondsRemaining > 0 ? null : _sendVerificationEmail,
                      icon: const Icon(Icons.send),
                      label: Text(
                        _secondsRemaining > 0
                            ? 'Resend in $_secondsRemaining sec'
                            : 'Resend Verification Email',
                      ),
                    ),
                    const SizedBox(height: 16),
                    ElevatedButton.icon(
                      onPressed: _checkVerificationManually,
                      icon: const Icon(Icons.verified),
                      label: const Text("I Verified My Email"),
                    ),
                    const SizedBox(height: 32),
                    TextButton(
                      onPressed: () async {
                        await FirebaseAuth.instance.signOut();
                        Navigator.pushNamedAndRemoveUntil(context, '/login', (_) => false);
                      },
                      child: const Text("Use another account"),
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}
class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<User?>(
      future: checkAndReloadUser(), // 👈 This is now a top-level method below
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        final user = snapshot.data;

        if (user != null) {
          if (user.emailVerified) {
            return const HomeScreen();
          } else {
            return const VerifyEmailScreen();
          }
        } else {
          return const LoginScreen();
        }
      },
    );
  }
}

  Future<User?> checkAndReloadUser() async {
  final user = FirebaseAuth.instance.currentUser;

  if (user != null) {
    await user.reload();
    final refreshedUser = FirebaseAuth.instance.currentUser;

    if (refreshedUser != null) {
      return refreshedUser;
    } else {
      // user became null after reload — force sign out to reset things
      await FirebaseAuth.instance.signOut();
    }
  } else {
    // already null — force sign out to ensure app resets cleanly
    await FirebaseAuth.instance.signOut();
  }

  // this ensures user goes to login screen rather than waiting forever
  return FirebaseAuth.instance.currentUser;
}
