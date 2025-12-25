// FILE: lib/register_screen.dart
import 'package:flutter/material.dart';
import 'package:amplify_flutter/amplify_flutter.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  // Form controllers
  final _formKey = GlobalKey<FormState>();
  final _firstName = TextEditingController();
  final _lastName = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();

  // UI state
  bool _obscure = true;
  bool _loading = false;
  int _strength = 0;

  // Consent state
  bool _consentGiven = false;
  String? _consentError;

  @override
  void initState() {
    super.initState();
    _password.addListener(() {
      if (!mounted) return;
      setState(() {}); // refresh checklist as user types
    });
  }

  @override
  void dispose() {
    _firstName.dispose();
    _lastName.dispose();
    _email.dispose();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  // Password strength calculation
  void _updateStrength(String value) {
    if (value.isEmpty) {
      setState(() => _strength = 0);
      return;
    }

    final len = value.length;
    final hasUpper = RegExp(r'[A-Z]').hasMatch(value);
    final hasLower = RegExp(r'[a-z]').hasMatch(value);
    final hasDigit = RegExp(r'[0-9]').hasMatch(value);
    final hasSymbol = RegExp(r'[@#$%^&+=!._?]').hasMatch(value);
    final types =
        [hasUpper, hasLower, hasDigit, hasSymbol].where((e) => e).length;

    int s;
    if (len < 8 || types < 2) {
      s = 1;
    } else if (len < 10 || types < 3) {
      s = 2;
    } else if (len < 12 || types < 4) {
      s = 3;
    } else {
      s = 4;
    }

    setState(() => _strength = s);
  }

  Color _segmentColor(int index) {
    if (_strength == 0 || index >= _strength) return Colors.grey.shade300;
    if (_strength == 1) return Colors.redAccent;
    if (_strength == 2) return Colors.orange;
    if (_strength == 3) return Colors.amber;
    return Colors.green;
  }

  String _strengthLabel() {
    switch (_strength) {
      case 1:
        return 'Weak';
      case 2:
        return 'Fair';
      case 3:
        return 'Good';
      case 4:
        return 'Strong';
      default:
        return 'Password strength';
    }
  }

  // Requirement checks
  bool _hasUpper(String s) => RegExp(r'[A-Z]').hasMatch(s);
  bool _hasLower(String s) => RegExp(r'[a-z]').hasMatch(s);
  bool _hasDigit(String s) => RegExp(r'[0-9]').hasMatch(s);
  bool _hasSymbol(String s) => RegExp(r'[@#$%^&+=!._?]').hasMatch(s);

  // Single requirement row
  Widget _reqRow({required bool ok, required String text}) {
    return Row(
      children: [
        Icon(
          ok ? Icons.check_circle : Icons.cancel,
          size: 16,
          color: ok ? Colors.green : Colors.redAccent,
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            text,
            style: TextStyle(
              fontSize: 11,
              color: ok ? Colors.black87 : Colors.black54,
            ),
          ),
        ),
      ],
    );
  }

  // Checklist box shown under the strength bar
  Widget _passwordChecklist(String pass) {
    final lenOk = pass.length >= 12;
    final upperOk = _hasUpper(pass);
    final lowerOk = _hasLower(pass);
    final digitOk = _hasDigit(pass);
    final symOk = _hasSymbol(pass);

    return Container(
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: const Color(0xFFF5E9E2),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Password requirements',
            style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 8),
          _reqRow(ok: lenOk, text: 'At least 12 characters'),
          const SizedBox(height: 6),
          _reqRow(ok: upperOk, text: 'One uppercase letter'),
          const SizedBox(height: 6),
          _reqRow(ok: lowerOk, text: 'One lowercase letter'),
          const SizedBox(height: 6),
          _reqRow(ok: digitOk, text: 'One number'),
          const SizedBox(height: 6),
          _reqRow(ok: symOk, text: 'One symbol, @ # \$ % ^ & + = ! . _ ?'),
        ],
      ),
    );
  }

  // Terms and consent dialog
  void _showTermsDialog() {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Terms and consent for Defenda'),
          content: SizedBox(
            width: double.maxFinite,
            child: SingleChildScrollView(
              child: const Text(
                '1. Purpose\n'
                    'Defenda uses your email and basic profile data to create your account, show scan results, and calculate your security score.\n\n'
                    '2. Storage and security\n'
                    'Defenda stores account data in AWS services. Access control and secure storage practices are applied in line with Bahrain PDPL.\n\n'
                    '3. Sharing\n'
                    'Defenda shares personal data only with services required to operate features such as authentication and security scans. Defenda does not sell personal data.\n\n'
                    '4. Your rights\n'
                    'You can request access, correction, or deletion of your personal data. These rights follow Bahrain PDPL requirements.\n\n'
                    '5. Consent\n'
                    'You agree to Defenda processing your personal data to provide security features. You can withdraw consent at any time by requesting account deletion.',
                style: TextStyle(fontSize: 13),
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('CLOSE'),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    const bg = Color(0xFFFFF1EB);
    const card = Color(0xFFF5E9E2);
    const brand = Color(0xFFA44A3F);
    const accent = Color(0xFFD46A59);

    final label = _strengthLabel();

    return Scaffold(
      backgroundColor: bg,
      appBar: AppBar(
        backgroundColor: bg,
        elevation: 0,
        iconTheme: const IconThemeData(color: brand),
        title: const Text(
          'Register',
          style: TextStyle(color: brand, fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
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

                _InputCard(
                  child: TextFormField(
                    controller: _firstName,
                    decoration: const InputDecoration(
                      border: InputBorder.none,
                      hintText: 'First name',
                      prefixIcon: Icon(Icons.person_outline),
                    ),
                    validator: (v) => (v?.trim().isEmpty ?? true)
                        ? 'Enter your first name'
                        : null,
                  ),
                ),
                const SizedBox(height: 12),

                _InputCard(
                  child: TextFormField(
                    controller: _lastName,
                    decoration: const InputDecoration(
                      border: InputBorder.none,
                      hintText: 'Last name',
                      prefixIcon: Icon(Icons.person_outline),
                    ),
                    validator: (v) => (v?.trim().isEmpty ?? true)
                        ? 'Enter your last name'
                        : null,
                  ),
                ),
                const SizedBox(height: 12),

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
                      return RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(s)
                          ? null
                          : 'Enter a valid email';
                    },
                  ),
                ),
                const SizedBox(height: 12),

                _InputCard(
                  child: TextFormField(
                    controller: _password,
                    obscureText: _obscure,
                    onChanged: _updateStrength,
                    decoration: InputDecoration(
                      border: InputBorder.none,
                      hintText: 'Password',
                      prefixIcon: const Icon(Icons.lock_outline),
                      suffixIcon: IconButton(
                        icon: Icon(
                          _obscure ? Icons.visibility_off : Icons.visibility,
                        ),
                        onPressed: () => setState(() => _obscure = !_obscure),
                      ),
                    ),
                    validator: (v) {
                      final pass = (v ?? '').trim();
                      if (pass.length < 12) {
                        return 'Must be at least 12 characters';
                      }
                      return RegExp(
                        r'^(?=.*[A-Z])(?=.*[a-z])(?=.*\d)(?=.*[@#$%^&+=!._?]).{12,}$',
                      ).hasMatch(pass)
                          ? null
                          : 'Use upper, lower, number, and symbol';
                    },
                  ),
                ),
                const SizedBox(height: 8),

                // Strength indicator + checklist
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: List.generate(
                        4,
                            (i) => Expanded(
                          child: Container(
                            height: 6,
                            margin: EdgeInsets.only(right: i < 3 ? 4 : 0),
                            decoration: BoxDecoration(
                              color: _segmentColor(i),
                              borderRadius: BorderRadius.circular(4),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(label, style: const TextStyle(fontSize: 12)),
                    _passwordChecklist(_password.text),
                  ],
                ),

                const SizedBox(height: 12),

                _InputCard(
                  child: TextFormField(
                    controller: _confirm,
                    obscureText: _obscure,
                    decoration: const InputDecoration(
                      border: InputBorder.none,
                      hintText: 'Confirm Password',
                      prefixIcon: Icon(Icons.lock_outline),
                    ),
                    validator: (v) => (v?.trim() == _password.text.trim())
                        ? null
                        : 'Passwords do not match',
                  ),
                ),
                const SizedBox(height: 18),

                // Consent section
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Checkbox(
                            value: _consentGiven,
                            activeColor: accent,
                            onChanged: _loading
                                ? null
                                : (v) {
                              setState(() {
                                _consentGiven = v ?? false;
                                _consentError = null;
                              });
                            },
                          ),
                          const Expanded(
                            child: Text(
                              'I agree to Defenda processing my personal data to provide security features. Defenda follows Bahrain PDPL requirements for privacy and user rights.',
                              style: TextStyle(fontSize: 12),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'Defenda processes your email and basic profile data to provide login, phishing scan, breach scan, and security score. Defenda follows Bahrain PDPL requirements for privacy and user rights. You can request deletion at any time.',
                        style: TextStyle(fontSize: 11),
                      ),
                      TextButton(
                        onPressed: _loading ? null : _showTermsDialog,
                        child: const Text(
                          'Read full terms and consent',
                          style: TextStyle(fontSize: 12),
                        ),
                      ),
                      if (_consentError != null)
                        Text(
                          _consentError!,
                          style: const TextStyle(
                            fontSize: 11,
                            color: Colors.red,
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),

                SizedBox(
                  width: double.infinity,
                  height: 46,
                  child: ElevatedButton(
                    onPressed: _loading ? null : _onRegister,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: accent,
                      foregroundColor: Colors.white,
                    ),
                    child: _loading
                        ? const CircularProgressIndicator(color: Colors.white)
                        : const Text('CREATE ACCOUNT'),
                  ),
                ),

                const SizedBox(height: 10),

                OutlinedButton(
                  onPressed: _loading
                      ? null
                      : () => Navigator.pushReplacementNamed(context, '/login'),
                  style: OutlinedButton.styleFrom(
                    backgroundColor: card,
                    foregroundColor: brand,
                  ),
                  child: const Text('BACK TO LOGIN'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // Registration with Defenda consent validation
  Future<void> _onRegister() async {
    if (!_formKey.currentState!.validate()) return;

    if (!_consentGiven) {
      setState(() {
        _consentError = 'Consent required to create an account';
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Agree to Defenda consent first')),
      );
      return;
    }

    setState(() => _loading = true);

    final first = _firstName.text.trim();
    final last = _lastName.text.trim();
    final email = _email.text.trim();
    final full = '$first $last'.trim();
    final pass = _password.text.trim();

    try {
      final res = await Amplify.Auth.signUp(
        username: email,
        password: pass,
        options: SignUpOptions(
          userAttributes: {
            AuthUserAttributeKey.email: email,
            AuthUserAttributeKey.givenName: first,
            AuthUserAttributeKey.familyName: last,
            AuthUserAttributeKey.name: full,
          },
        ),
      );

      if (!mounted) return;

      if (res.isSignUpComplete) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Sign in now')),
        );
        Navigator.pushReplacementNamed(context, '/login');
      } else {
        Navigator.pushReplacementNamed(context, '/verify', arguments: email);
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Sign up failed: $e')),
      );
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }
}

// Simple input card wrapper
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
