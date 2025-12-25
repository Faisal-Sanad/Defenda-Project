import 'package:flutter/material.dart';

import 'PhishingScanPage.dart';
import 'password_strength_page.dart';
import 'BreachCheckPage.dart';
import 'SecurityTipsPage.dart';
import 'SecurityScorePage.dart';
import 'account_page.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  @override
  Widget build(BuildContext context) {
    const brandColor = Color(0xFFA44A3F); // Your brand Dark Red/Brown

    return Scaffold(
      backgroundColor: const Color(0xFFFFF1EB),

      appBar: AppBar(
        backgroundColor: const Color(0xFFFFF1EB),
        elevation: 0,
        centerTitle: true,




      ),

      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // plan + upgrade
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Current plan: Free',
                  style: TextStyle(
                    color: Colors.brown,
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                GestureDetector(
                  onTap: () => _openUpgradePopup(context),
                  child: const Text(
                    'Upgrade',
                    style: TextStyle(
                      color: Colors.brown,
                      fontSize: 14,
                      fontWeight: FontWeight.bold,

                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 24),

            // feature cards
            Expanded(
              child: Center(
                child: Wrap(
                  spacing: 20,
                  runSpacing: 20,
                  alignment: WrapAlignment.center,
                  children: [
                    _buildCard(
                      Icons.phishing,
                      'Phishing Scan',
                          () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const PhishingScanPage(),
                          ),
                        );
                      },
                    ),
                    _buildCard(
                      Icons.password,
                      'Password Strength',
                          () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const PasswordStrengthPage(),
                          ),
                        );
                      },
                    ),
                    _buildCard(
                      Icons.shield,
                      'Breach Check',
                          () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const BreachCheckPage(),
                          ),
                        );
                      },
                    ),
                    _buildCard(
                      Icons.lightbulb,
                      'Cyber Tips',
                          () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const SecurityTipsPage(),
                          ),
                        );
                      },
                    ),
                    _buildCard(
                      Icons.score,
                      'Security Score',
                          () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const SecurityScorePage(),
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),

      // --- MODERN FLOATING TASKBAR ---
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
      floatingActionButton: SizedBox(
        height: 75,
        width: 75,
        child: FloatingActionButton(
          onPressed: () {
            // Logic for clicking the logo (e.g., Refresh or Security Score)
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const SecurityScorePage()),
            );
          },
          backgroundColor: Colors.white,
          elevation: 4,
          shape: const CircleBorder(),
          child: Padding(
            padding: const EdgeInsets.all(12.0),
            child: Image.asset(
              'assets/Images/Defenda_LOGO2.png',
              fit: BoxFit.contain,
            ),
          ),
        ),
      ),

      bottomNavigationBar: BottomAppBar(
        color: brandColor,
        shape: const CircularNotchedRectangle(), // Creates the curve
        notchMargin: 10,
        height: 70,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            // Left Side (Home)
            IconButton(
              icon: const Icon(Icons.home_rounded, size: 32, color: Colors.white),
              onPressed: () {
                // Already on home
              },
            ),

            const SizedBox(width: 40), // Spacer for the Logo

            // Right Side (Profile)
            IconButton(
              icon: const Icon(Icons.person_rounded, size: 32, color: Colors.white),
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const AccountPage(),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCard(IconData icon, String title, VoidCallback onTap) {
    return Card(
      color: const Color(0xFFFFF5F2),
      elevation: 3,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: SizedBox(
          width: 160,
          height: 160,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: Colors.brown, size: 40),
              const SizedBox(height: 10),
              Text(
                title,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Colors.brown,
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// upgrade popup trigger
void _openUpgradePopup(BuildContext context) {
  showDialog(
    context: context,
    barrierDismissible: true,
    builder: (_) => const UpgradePopup(),
  );
}

// popup widget
class UpgradePopup extends StatefulWidget {
  const UpgradePopup({super.key});

  @override
  State<UpgradePopup> createState() => _UpgradePopupState();
}

class _UpgradePopupState extends State<UpgradePopup> {
  String selected = 'free';

  @override
  Widget build(BuildContext context) {
    final planTitle = _titleFor(selected);
    final features = _featuresFor(selected);

    return AlertDialog(
      backgroundColor: const Color(0xFFFFF1EB),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
      ),
      contentPadding: const EdgeInsets.all(20),
      content: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            const Text(
              'UPGRADE YOUR PLAN',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Colors.black87,
              ),
              textAlign: TextAlign.center,
            ),

            const SizedBox(height: 10),

            const Text(
              'GAIN FULL ACCESS TO ESSENTIAL\nCYBERSECURITY TOOLS IN ONE USER FRIENDLY APP',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 12,
                color: Colors.black54,
              ),
            ),

            const SizedBox(height: 20),

            _buildPlan('Free Plan', '0 BHD/month', 'free'),
            const SizedBox(height: 8),
            _buildPlan('Standard Plan', '2.5 BHD/month', 'standard'),
            const SizedBox(height: 8),
            _buildPlan('Premium Plan', '5 BHD/month', 'premium'),

            const SizedBox(height: 20),

            Align(
              alignment: Alignment.centerLeft,
              child: Text(
                planTitle,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: Colors.brown,
                ),
              ),
            ),

            const SizedBox(height: 8),

            Column(
              children: features
                  .map(
                    (text) => Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(
                        Icons.check_circle,
                        size: 18,
                        color: Colors.green,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          text,
                          style: const TextStyle(
                            fontSize: 12,
                            color: Colors.black87,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              )
                  .toList(),
            ),

            const SizedBox(height: 20),

            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFE08574),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                onPressed: () {
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Subscribed to: $selected plan')),
                  );
                },
                child: const Text(
                  'SUBSCRIBE NOW',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPlan(String title, String price, String value) {
    final isSelected = selected == value;

    return GestureDetector(
      onTap: () => setState(() => selected = value),
      child: Container(
        decoration: BoxDecoration(
          color: isSelected ? Colors.brown.withOpacity(0.15) : Colors.white,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: isSelected
                ? Colors.brown
                : Colors.brown.withOpacity(0.4),
            width: 1.5,
          ),
        ),
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 12),
        child: Row(
          children: [
            Icon(
              isSelected
                  ? Icons.radio_button_checked
                  : Icons.radio_button_unchecked,
              color: Colors.brown,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                '$title\n$price',
                style: const TextStyle(
                  color: Colors.brown,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _titleFor(String plan) {
    if (plan == 'free') return 'Free plan includes';
    if (plan == 'standard') return 'Standard plan unlocks';
    return 'Premium plan unlocks';
  }

  List<String> _featuresFor(String plan) {
    if (plan == 'free') {
      return [
        'Basic phishing URL scan with manual checks.',
        'Simple password strength checks.',
        'Manual data breach lookups.',
        'Access to core security tips library.',
      ];
    } else if (plan == 'standard') {
      return [
        'Everything in Free.',
        'Unlimited phishing scans per day.',
        'Detailed password strength feedback with hints.',
        'Automatic re-checks for saved email breaches.',
        'Ad-free app experience.',
      ];
    } else {
      return [
        'Everything in Standard.',
        'Real-time data breach alerts for saved emails.',
        'Advanced insights linked to your security score.',
        'Priority in-app support response.',
        'Early access to new security tools and features.',
      ];
    }
  }
}