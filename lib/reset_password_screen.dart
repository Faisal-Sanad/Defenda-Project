// FILE: lib/reset_password_screen.dart
import 'package:flutter/material.dart';
import 'package:amplify_flutter/amplify_flutter.dart';

class ResetPasswordScreen extends StatefulWidget {
  const ResetPasswordScreen({super.key});

  @override
  State<ResetPasswordScreen> createState() => _ResetPasswordScreenState();
}

class _ResetPasswordScreenState extends State<ResetPasswordScreen> {
  final _formKey = GlobalKey<FormState>();

  final _email = TextEditingController();
  final _code = TextEditingController();
  final _newPassword = TextEditingController();
  final _confirmPassword = TextEditingController();

  bool _obscure = true;
  bool _loading = false;

  @override
  void dispose() {
    _email.dispose();
    _code.dispose();
    _newPassword.dispose();
    _confirmPassword.dispose();
    super.dispose();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final arg = ModalRoute.of(context)?.settings.arguments;
    if (arg is String && _email.text.isEmpty) {
      _email.text = arg;
    }
  }

  Future<void> _onConfirmReset() async {
    final form = _formKey.currentState;
    if (form == null || !form.validate()) return;

    setState(() => _loading = true);

    final email = _email.text.trim();
    final code = _code.text.trim();
    final newPass = _newPassword.text.trim();

    try {
      await Amplify.Auth.confirmResetPassword(
        username: email,
        newPassword: newPass,
        confirmationCode: code,
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Password updated. Sign in now')),
      );

      Navigator.pushReplacementNamed(context, '/login');
    } on AuthException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message)),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Reset failed: $e')),
      );
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    const bg = Color(0xFFFFF1EB);
    const card = Color(0xFFF5E9E2);
    const brand = Color(0xFFA44A3F);
    const accent = Color(0xFFD46A59);

    return Scaffold(
      backgroundColor: bg,
      appBar: AppBar(
        backgroundColor: bg,
        elevation: 0,
        centerTitle: true,
        iconTheme: const IconThemeData(color: brand),
        title: const Text(
          'Reset Password',
          style: TextStyle(
            color: brand,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          child: Form(
            key: _formKey,
            child: Column(
              children: [
                const SizedBox(height: 8),
                Image.asset(
                  'assets/Images/Defenda_LOGO2.png',
                  width: 220,
                  height: 260,
                  fit: BoxFit.contain,
                ),
                const SizedBox(height: 18),

                // Email
                _InputCard(
                  child: TextFormField(
                    controller: _email,
                    keyboardType: TextInputType.emailAddress,
                    decoration: const InputDecoration(
                      border: InputBorder.none,
                      hintText: 'Email Address',
                      prefixIcon: Icon(Icons.email_outlined),
                    ),
                    validator: (v) {
                      final s = v?.trim() ?? '';
                      if (s.isEmpty) return 'Enter your email';
                      final ok =
                      RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(s);
                      return ok ? null : 'Enter a valid email';
                    },
                  ),
                ),
                const SizedBox(height: 12),

                // Code
                _InputCard(
                  child: TextFormField(
                    controller: _code,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      border: InputBorder.none,
                      hintText: 'Verification Code',
                      prefixIcon: Icon(Icons.verified_outlined),
                    ),
                    validator: (v) {
                      final s = v?.trim() ?? '';
                      if (s.isEmpty) return 'Enter the code from email';
                      return null;
                    },
                  ),
                ),
                const SizedBox(height: 12),

                // New password
                _InputCard(
                  child: TextFormField(
                    controller: _newPassword,
                    obscureText: _obscure,
                    decoration: InputDecoration(
                      border: InputBorder.none,
                      hintText: 'New Password',
                      prefixIcon: const Icon(Icons.lock_outline),
                      suffixIcon: IconButton(
                        icon: Icon(
                          _obscure ? Icons.visibility_off : Icons.visibility,
                        ),
                        onPressed: () =>
                            setState(() => _obscure = !_obscure),
                      ),
                    ),
                    validator: (v) {
                      final s = (v ?? '').trim();
                      if (s.isEmpty) return 'Enter a new password';
                      if (s.length < 12) return 'Min 12 characters';
                      if (!RegExp(r'[A-Z]').hasMatch(s)) {
                        return 'Add uppercase letter';
                      }
                      if (!RegExp(r'[a-z]').hasMatch(s)) {
                        return 'Add lowercase letter';
                      }
                      if (!RegExp(r'[0-9]').hasMatch(s)) {
                        return 'Add number';
                      }
                      if (!RegExp(r'[!@#\$%^&*(),.?":{}|<>_\-]').hasMatch(s)) {
                        return 'Add symbol';
                      }
                      return null;
                    },
                  ),
                ),
                const SizedBox(height: 12),

                // Confirm new password
                _InputCard(
                  child: TextFormField(
                    controller: _confirmPassword,
                    obscureText: _obscure,
                    decoration: const InputDecoration(
                      border: InputBorder.none,
                      hintText: 'Confirm New Password',
                      prefixIcon: Icon(Icons.lock_outline),
                    ),
                    validator: (v) {
                      final c = (v ?? '').trim();
                      final p = _newPassword.text.trim();
                      if (c.isEmpty) return 'Confirm your new password';
                      if (c != p) return 'Passwords do not match';
                      return null;
                    },
                  ),
                ),
                const SizedBox(height: 18),

                SizedBox(
                  width: double.infinity,
                  height: 46,
                  child: ElevatedButton(
                    onPressed: _loading ? null : _onConfirmReset,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: accent,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: _loading
                        ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                        : const Text(
                      'RESET PASSWORD',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _InputCard extends StatelessWidget {
  final Widget child;
  const _InputCard({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFFF5E9E2),
        borderRadius: BorderRadius.circular(14),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: child,
    );
  }
}

