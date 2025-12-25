// FILE: lib/SecurityScorePage.dart
// Shows total security score from:
//  - saved passwords
//  - phishing scan history (online only)
//  - breach results for the logged-in email

import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:amplify_flutter/amplify_flutter.dart';

// Feature pages
import 'PhishingScanPage.dart';
import 'BreachCheckPage.dart';
import 'SecurityTipsPage.dart';
import 'Password_Strength_Page.dart';

class SecurityScorePage extends StatefulWidget {
  const SecurityScorePage({super.key});

  @override
  State<SecurityScorePage> createState() => _SecurityScorePageState();
}

class _SecurityScorePageState extends State<SecurityScorePage> {
  // Scores
  int passwordScore = 0; // out of 30
  int phishingScore = 0; // out of 30
  int breachScore = 0;   // out of 40
  int totalScore = 0;    // 0–100

  // User email + recent activity states
  String accountEmail = "Loading...";
  String lastPhishingRisk = "none"; // "none" / "low" / "high"
  bool lastBreachSafe = false;

  @override
  void initState() {
    super.initState();
    _loadAllData();
  }

  // Main loader: pulls all data from SharedPreferences and Cognito
  Future<void> _loadAllData() async {
    final prefs = await SharedPreferences.getInstance();

    // 1) Get logged-in email from Cognito
    try {
      final attrs = await Amplify.Auth.fetchUserAttributes();
      for (final a in attrs) {
        if (a.userAttributeKey == AuthUserAttributeKey.email) {
          accountEmail = a.value.trim();
        }
      }
    } catch (_) {
      accountEmail = "Not Logged In";
    }

    // 2) PASSWORD SCORE (ratio of weak vs good saved passwords)
    final saved = prefs.getStringList('saved_passwords') ?? [];
    _calculatePasswordScore(saved);

    // 3) PHISHING SCORE (online history only)
    //    offline_history is ignored for the main score
    final offRaw = prefs.getString('offline_history') ?? '[]';
    final onRaw = prefs.getString('online_history') ?? '[]';
    _calculatePhishingScore(offRaw, onRaw);

    // 4) BREACH SCORE (only for the logged-in email)
    final breachRaw = prefs.getString('breach_history_quick') ?? '[]';
    _calculateBreachScore(breachRaw, accountEmail);

    // 5) Total score (cap to 100)
    totalScore = passwordScore + phishingScore + breachScore;
    if (totalScore > 100) totalScore = 100;

    if (!mounted) return;
    setState(() {});
  }

  // ---------- PASSWORD SCORE ----------

  // Estimate password level 0–4 based on content
  int _estimatePasswordLevel(String p) {
    if (p.isEmpty) return 0;

    int t = 0;
    if (RegExp(r'[A-Z]').hasMatch(p)) t++;
    if (RegExp(r'[a-z]').hasMatch(p)) t++;
    if (RegExp(r'\d').hasMatch(p)) t++;
    if (RegExp(r'[@#$%^&+=!._?]').hasMatch(p)) t++;

    if (p.length >= 12 && t == 4) return 4; // strong
    if (p.length >= 10 && t >= 3) return 3;
    if (p.length >= 8 && t >= 2) return 2;
    return 1; // weak
  }

  // New password score: ratio of weak vs good passwords
  // similar idea to phishing ratio scoring
  void _calculatePasswordScore(List<String> savedRows) {
    if (savedRows.isEmpty) {
      passwordScore = 0;
      return;
    }

    int total = 0;
    int weak = 0;
    int strong = 0;

    for (final row in savedRows) {
      if (!row.contains('|||')) continue;
      final parts = row.split('|||');
      if (parts.length < 2) continue;

      final level = _estimatePasswordLevel(parts[1]);
      if (level == 0) continue;

      total++;
      if (level <= 1) {
        weak++;
      } else if (level >= 3) {
        strong++;
      }
    }

    if (total == 0) {
      passwordScore = 0;
      return;
    }

    final weakRatio = weak / total;

    // All strong / no weak → max score
    if (weak == 0 && strong > 0) {
      passwordScore = 30;
    }
    // Few weak passwords → still good
    else if (weakRatio <= 0.25) {
      passwordScore = 25;
    }
    // Mixed strong and weak
    else if (weakRatio <= 0.5) {
      passwordScore = 20;
    }
    // Many weak passwords → harsh score
    else {
      passwordScore = 10;
    }
  }

  // ---------- PHISHING SCORE (ONLINE ONLY) ----------

  // Helper: classify one online phishing entry into "high" or "low"
  String _riskFromPhishingEntry(Map<String, dynamic> map) {
    final verdict = (map['verdict'] ?? '').toString().toLowerCase();

    Map<String, dynamic> stats = {};
    final rawStats = map['stats'];
    if (rawStats is Map) {
      stats = Map<String, dynamic>.from(rawStats);
    }

    final malicious =
        int.tryParse((stats['malicious'] ?? 0).toString()) ?? 0;
    final suspicious =
        int.tryParse((stats['suspicious'] ?? 0).toString()) ?? 0;

    final isHigh = malicious > 0 ||
        verdict.contains('malicious') ||
        verdict.contains('phishing') ||
        verdict.contains('high');

    final isSusp = suspicious > 0 ||
        verdict.contains('suspicious') ||
        verdict.contains('medium');

    if (isHigh) return 'high';
    if (isSusp) return 'high'; // treat suspicious as risky
    return 'low';
  }

  // Score phishing using online_history only
  void _calculatePhishingScore(String offRaw, String onRaw) {
    try {
      final onList = (jsonDecode(onRaw) as List?) ?? [];

      int risky = 0; // high / suspicious
      int safe = 0;  // low
      String lastRisk = 'none';

      for (final e in onList) {
        final map = Map<String, dynamic>.from(e as Map);
        final risk = _riskFromPhishingEntry(map);

        if (risk == 'high') {
          risky++;
        } else {
          safe++;
        }
        lastRisk = risk;
      }

      final total = risky + safe;
      if (total == 0) {
        phishingScore = 0;
        lastPhishingRisk = 'none';
        return;
      }

      final riskyRatio = risky / total;

      // 0 risky links → 30 / 30
      if (riskyRatio == 0) {
        phishingScore = 30;
      }
      // Few risky links
      else if (riskyRatio <= 0.25) {
        phishingScore = 24;
      }
      // Mixed safe / risky
      else if (riskyRatio <= 0.5) {
        phishingScore = 18;
      }
      // Many risky links
      else {
        phishingScore = 12;
      }

      lastPhishingRisk = lastRisk;
    } catch (_) {
      phishingScore = 0;
      lastPhishingRisk = 'none';
    }
  }

  // ---------- BREACH SCORE (LOGGED-IN EMAIL ONLY, HARSher) ----------

  // Harsher breach scoring:
  //  - No breaches → 40
  //  - 1–2 low/medium → 32
  //  - 3–5 or >=2 medium → 25
  //  - any high or many breaches → 15
  void _calculateBreachScore(String rawJson, String targetEmail) {
    if (targetEmail == 'Loading...' || targetEmail == 'Not Logged In') {
      breachScore = 0;
      lastBreachSafe = false;
      return;
    }

    try {
      final list = jsonDecode(rawJson) as List<dynamic>;
      bool foundMatch = false;

      for (final item in list) {
        final map = item as Map<String, dynamic>;
        final historyEmail = (map['email'] ?? '').toString();

        // Only evaluate the logged-in email
        if (historyEmail.toLowerCase().trim() !=
            targetEmail.toLowerCase().trim()) {
          continue;
        }

        foundMatch = true;
        final isBreached = map['found'] == true;

        // Checked and no breaches → best score
        if (!isBreached) {
          breachScore = 40;
          lastBreachSafe = true;
          continue;
        }

        // Breaches found
        final items = (map['items'] as List?) ?? [];
        int high = 0;
        int medium = 0;
        int low = 0;

        for (final b in items) {
          final bm = b as Map<String, dynamic>;
          final risk = (bm['risk'] ?? 'low').toString().toLowerCase();
          if (risk == 'high') {
            high++;
          } else if (risk == 'medium') {
            medium++;
          } else {
            low++;
          }
        }

        final total = high + medium + low;
        if (total == 0) {
          breachScore = 25;
          lastBreachSafe = false;
          continue;
        }

        final breachCount = total;

        final bool severe = high >= 1 || breachCount >= 6;
        final bool highBucket =
            !severe && (breachCount >= 3 || medium >= 2);
        final bool moderate = !severe && !highBucket;

        if (severe) {
          breachScore = 15; // many or high-risk breaches
        } else if (highBucket) {
          breachScore = 25; // several breaches or medium ones
        } else if (moderate) {
          breachScore = 32; // 1–2 mostly low-risk breaches
        } else {
          breachScore = 25;
        }

        lastBreachSafe = false;
      }

      // No scans stored for this email yet
      if (!foundMatch) {
        breachScore = 0;
        lastBreachSafe = false;
      }
    } catch (_) {
      breachScore = 0;
      lastBreachSafe = false;
    }
  }

  // ---------- LABEL + COLOR HELPERS ----------

  String _label(int s) {
    if (s <= 0) return 'No data yet';
    if (s >= 85) return 'Strong';
    if (s >= 60) return 'Fair';
    if (s >= 40) return 'Weak';
    return 'High risk';
  }

  Color _scoreColor(int s) {
    if (s <= 0) return Colors.grey;
    if (s >= 85) return Colors.green;
    if (s >= 60) return Colors.orange;
    return Colors.redAccent;
  }

  // ---------- UI ----------

  @override
  Widget build(BuildContext context) {
    const cardColor = Color(0xFFFFF5F2);

    return Scaffold(
      backgroundColor: const Color(0xFFFFF1EB),
      appBar: AppBar(
        backgroundColor: const Color(0xFFFFF1EB),
        elevation: 0,
        centerTitle: true,
        title: const Text(
          'Security score',
          style: TextStyle(color: Colors.brown, fontWeight: FontWeight.bold),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.brown),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: RefreshIndicator(
        onRefresh: _loadAllData,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              _scoreCard(cardColor),
              const SizedBox(height: 16),
              _breakdownCard(cardColor),
              const SizedBox(height: 16),
              _recommendationsCard(cardColor),
              const SizedBox(height: 16),
              _recentActivityCard(cardColor),
              const SizedBox(height: 16),
              _tipsCard(cardColor),
            ],
          ),
        ),
      ),
    );
  }

  // Top total score card
  Widget _scoreCard(Color card) {
    final color = _scoreColor(totalScore);
    return Card(
      color: card,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            const Text('Your score'),
            const SizedBox(height: 8),
            LinearProgressIndicator(
              value: totalScore / 100,
              minHeight: 12,
              color: color,
              backgroundColor: color.withOpacity(0.2),
            ),
            const SizedBox(height: 8),
            Text(
              '$totalScore',
              style: TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
            Text(_label(totalScore)),
            const SizedBox(height: 6),
            Text(
              accountEmail == 'Not Logged In'
                  ? 'Not logged in'
                  : 'Account: $accountEmail',
              style: TextStyle(fontSize: 12, color: Colors.grey.shade700),
            ),
          ],
        ),
      ),
    );
  }

  // Middle card: three bars (password, phishing, breach)
  Widget _breakdownCard(Color card) {
    return Card(
      color: card,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            // Password bar with navigation to password page
            InkWell(
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const PasswordStrengthPage(),
                  ),
                ).then((_) => _loadAllData());
              },
              child: _barItem(
                'Password strength',
                Icons.password,
                passwordScore / 30,
                '$passwordScore / 30',
              ),
            ),
            const SizedBox(height: 14),

            // Phishing bar
            InkWell(
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const PhishingScanPage(),
                  ),
                ).then((_) => _loadAllData());
              },
              child: _barItem(
                'Phishing safety',
                Icons.shield_outlined,
                phishingScore / 30,
                '$phishingScore / 30',
              ),
            ),
            const SizedBox(height: 14),

            // Breach bar
            InkWell(
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const BreachCheckPage(),
                  ),
                ).then((_) => _loadAllData());
              },
              child: _barItem(
                'Breach safety',
                Icons.mail_outline,
                breachScore / 40,
                '$breachScore / 40',
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _barItem(
      String title,
      IconData icon,
      double val,
      String label,
      ) {
    final safeVal = val.clamp(0.0, 1.0);
    return Column(
      children: [
        Row(
          children: [
            Icon(icon, color: Colors.brown),
            const SizedBox(width: 8),
            Expanded(child: Text(title)),
            Text(label),
          ],
        ),
        const SizedBox(height: 6),
        LinearProgressIndicator(
          value: safeVal,
          minHeight: 10,
          color: Colors.brown,
          backgroundColor: Colors.brown.withOpacity(0.2),
        ),
      ],
    );
  }

  // Recommendation card based on weakest area
  Widget _recommendationsCard(Color card) {
    String rec;
    if (totalScore == 0) {
      rec = 'No checks yet. Run a phishing scan and breach check.';
    } else if (breachScore > 0 && breachScore < 40) {
      rec = 'Your accounts may be exposed. Update old passwords.';
    } else if (passwordScore > 0 && passwordScore < 25) {
      rec = 'Improve password strength. Use longer and unique ones.';
    } else {
      rec = 'Good progress. Scan regularly.';
    }

    return Card(
      color: card,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Recommendations',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text('• $rec'),
          ],
        ),
      ),
    );
  }

  // Recent activity section (last phishing + last breach text)
  Widget _recentActivityCard(Color card) {
    String breachText = 'No data available for $accountEmail';
    if (breachScore == 40) {
      breachText = 'No breaches found';
    } else if (breachScore > 0 && breachScore < 40) {
      breachText = 'Breaches found';
    }

    return Card(
      color: card,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            const Text(
              'Recent activity',
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 14),

            // Last phishing scan row
            InkWell(
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const PhishingScanPage(),
                ),
              ).then((_) => _loadAllData()),
              child: const Row(
                children: [
                  Icon(Icons.search, color: Colors.brown),
                  SizedBox(width: 10),
                  Text('Last phishing scan'),
                  Spacer(),
                  Icon(Icons.chevron_right, size: 16, color: Colors.grey),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(left: 34),
              child: Text(
                'Risk: $lastPhishingRisk',
                style:
                TextStyle(fontSize: 12, color: Colors.grey.shade700),
              ),
            ),

            const Divider(height: 28),

            // Last breach check row
            InkWell(
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const BreachCheckPage(),
                ),
              ).then((_) => _loadAllData()),
              child: const Row(
                children: [
                  Icon(Icons.mail_outline, color: Colors.brown),
                  SizedBox(width: 10),
                  Text('Last breach check'),
                  Spacer(),
                  Icon(Icons.chevron_right, size: 16, color: Colors.grey),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(left: 34),
              child: Text(
                breachText,
                style:
                TextStyle(fontSize: 12, color: Colors.grey.shade700),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Bottom card: link to Cyber safety tips
  Widget _tipsCard(Color card) {
    return Card(
      color: card,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: InkWell(
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => const SecurityTipsPage(),
          ),
        ),
        child: const Padding(
          padding: EdgeInsets.all(20),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.tips_and_updates, color: Colors.brown),
              SizedBox(width: 10),
              Text('Cyber safety tips'),
            ],
          ),
        ),
      ),
    );
  }
}
