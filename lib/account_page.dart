// FILE: lib/account_page.dart
import 'package:flutter/material.dart';
import 'package:amplify_flutter/amplify_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AccountPage extends StatefulWidget {
  const AccountPage({super.key});

  @override
  State<AccountPage> createState() => _AccountPageState();
}

class _AccountPageState extends State<AccountPage> {
  String? userName;
  String? userEmail;

  bool _loadingUser = true;
  bool _signingOut = false;
  bool _clearingData = false;

  @override
  void initState() {
    super.initState();
    _loadUser();
  }

  void _showMessage(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(text)),
    );
  }

  Future<void> _loadUser() async {
    try {
      final user = await Amplify.Auth.getCurrentUser();
      final attrs = await Amplify.Auth.fetchUserAttributes();

      String? email;
      String? givenName;
      String? familyName;
      String? fullName;

      for (final a in attrs) {
        if (a.userAttributeKey == AuthUserAttributeKey.email) {
          email = a.value;
        } else if (a.userAttributeKey == AuthUserAttributeKey.givenName) {
          givenName = a.value;
        } else if (a.userAttributeKey == AuthUserAttributeKey.familyName) {
          familyName = a.value;
        } else if (a.userAttributeKey == AuthUserAttributeKey.name) {
          fullName = a.value;
        }
      }

      final resolvedEmail = email ?? user.username;
      String resolvedName;

      if (fullName != null && fullName.trim().isNotEmpty) {
        resolvedName = fullName.trim();
      } else {
        final parts = <String>[];
        if (givenName != null && givenName.trim().isNotEmpty) {
          parts.add(givenName.trim());
        }
        if (familyName != null && familyName.trim().isNotEmpty) {
          parts.add(familyName.trim());
        }
        resolvedName =
        parts.isNotEmpty ? parts.join(' ') : resolvedEmail.split('@').first;
      }

      if (!mounted) return;
      setState(() {
        userEmail = resolvedEmail;
        userName = resolvedName;
        _loadingUser = false;
      });
    } on AuthException catch (e) {
      safePrint('load user error: $e');
      if (!mounted) return;
      _showMessage('Session problem, log in again');
      Navigator.pushNamedAndRemoveUntil(context, '/login', (r) => false);
    } catch (e) {
      safePrint('load user error: $e');
      if (!mounted) return;
      setState(() => _loadingUser = false);
    }
  }

  String _initials(String displayName, String email) {
    final trimmed = displayName.trim();
    if (trimmed.isNotEmpty) {
      final parts = trimmed.split(RegExp(r'\s+'));
      if (parts.length == 1) {
        return parts.first[0].toUpperCase();
      } else {
        final first = parts[0].isNotEmpty ? parts[0][0].toUpperCase() : '';
        final second = parts[1].isNotEmpty ? parts[1][0].toUpperCase() : '';
        final both = '$first$second'.trim();
        if (both.isNotEmpty) return both;
      }
    }
    if (email.isNotEmpty) return email[0].toUpperCase();
    return '?';
  }

  Future<void> _logout() async {
    if (_signingOut) return;

    setState(() => _signingOut = true);
    try {
      await Amplify.Auth.signOut();
      if (!mounted) return;
      Navigator.pushNamedAndRemoveUntil(context, '/login', (r) => false);
    } on AuthException catch (e) {
      if (!mounted) return;
      _showMessage(e.message);
    } catch (e) {
      if (!mounted) return;
      _showMessage('Logout failed');
    } finally {
      if (mounted) setState(() => _signingOut = false);
    }
  }

  Future<void> _clearLocalData() async {
    if (_clearingData) return;
    setState(() => _clearingData = true);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.clear();
      if (!mounted) return;
      _showMessage('Local Defenda data cleared');
    } catch (e) {
      if (!mounted) return;
      _showMessage('Could not clear data');
    } finally {
      if (mounted) setState(() => _clearingData = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    const bg = Color(0xFFFFF1EB);
    const card = Color(0xFFF5E9E2);
    const brand = Color(0xFFA44A3F);

    final displayName = userName ?? 'User';
    final displayEmail = userEmail ?? 'Email unavailable';
    final avatarInitials = _initials(displayName, displayEmail);

    return Scaffold(
      backgroundColor: bg,
      appBar: AppBar(
        title: const Text('My account'),
        centerTitle: true,
        backgroundColor: bg,
        foregroundColor: brand,
        elevation: 0,
      ),
      body: _loadingUser
          ? const Center(child: CircularProgressIndicator(color: brand))
          : SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            // USER INFO CARD
            Card(
              elevation: 2,
              color: card,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 32,
                      backgroundColor: brand.withOpacity(0.12),
                      child: Text(
                        avatarInitials,
                        style: const TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                          color: brand,
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            displayName,
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            displayEmail,
                            style: TextStyle(
                              fontSize: 14,
                              color: Colors.grey.shade700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 16),

            // CLEAR DATA
            Card(
              elevation: 2,
              color: card,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              child: ListTile(
                leading: const Icon(Icons.delete_outline, color: brand),
                title: const Text('Clear local data'),
                subtitle:
                const Text('Remove saved passwords & scans'),
                onTap: _clearingData ? null : _clearLocalData,
                trailing: _clearingData
                    ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: brand,
                  ),
                )
                    : null,
              ),
            ),

            const SizedBox(height: 16),

            // MANAGE SUBSCRIPTION PLACEHOLDER
            Card(
              elevation: 2,
              color: card,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              child: ListTile(
                leading: const Icon(Icons.workspace_premium, color: brand),
                title: const Text('Manage subscription'),
                subtitle: const Text(
                    'Upgrade to premium in future versions'),
                onTap: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text(
                          'Subscriptions will be added in a future update.'),
                    ),
                  );
                },
              ),
            ),

            const SizedBox(height: 16),

            // ABOUT DEFENDA
            Card(
              elevation: 2,
              color: card,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'About Defenda',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: brand,
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Defenda helps users stay safe online with phishing scans, '
                          'password testing, breach checks, and safety tips.',
                      style: TextStyle(fontSize: 14),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'The app follows Bahrain PDPL and aligns with TRA, ISO 27001, '
                          'and NIST security principles.',
                      style: TextStyle(fontSize: 14),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 16),

            // APP INFO
            Card(
              elevation: 2,
              color: card,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              child: const ListTile(
                leading: Icon(Icons.info_outline, color: brand),
                title: Text('App information'),
                subtitle: Text('Version 1.0.0  |  Free plan'),
              ),
            ),

            const SizedBox(height: 26),

            // LOG OUT BUTTON
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: brand,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(
                  vertical: 14,
                  horizontal: 30,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              onPressed: _signingOut ? null : _logout,
              icon: _signingOut
                  ? const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Colors.white,
                ),
              )
                  : const Icon(Icons.logout),
              label: Text(
                _signingOut ? 'Logging out...' : 'Log out',
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
            ),

            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }
}
