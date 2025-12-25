import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class SecurityTipsPage extends StatefulWidget {
  const SecurityTipsPage({super.key});

  @override
  State<SecurityTipsPage> createState() => _SecurityTipsPageState();
}

class _SecurityTipsPageState extends State<SecurityTipsPage> {
  final TextEditingController _search = TextEditingController();

  // Stores ids of favorite tips
  final Set<int> _favorites = {};

  // When true, list shows only favorite tips
  bool _showOnlyFavorites = false;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final q = _search.text.trim().toLowerCase();

    // Base filter: search by title, body, category
    List<_Tip> tips = _allTips.where((t) {
      if (q.isEmpty) return true;
      return t.title.toLowerCase().contains(q) ||
          t.body.toLowerCase().contains(q) ||
          t.category.toLowerCase().contains(q);
    }).toList();

    // Optional filter: favorites only
    if (_showOnlyFavorites && _favorites.isNotEmpty) {
      tips = tips.where((t) => _favorites.contains(t.id)).toList();
    }

    return Scaffold(
      backgroundColor: const Color(0xFFFFF1EB),
      appBar: AppBar(
        backgroundColor: const Color(0xFFFFF1EB),
        elevation: 0,
        centerTitle: true,
        title: const Text(
          'Cyber safety tips',
          style: TextStyle(color: Colors.brown, fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            tooltip: 'Copy all',
            icon: const Icon(Icons.copy, color: Colors.brown),
            onPressed: tips.isEmpty
                ? null
                : () {
              // Copy all visible tips into clipboard
              final all =
              tips.map((t) => '• ${t.title}: ${t.body}').join('\n');
              Clipboard.setData(ClipboardData(text: all));
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Copied tips')),
              );
            },
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            // Search field
            TextField(
              controller: _search,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                filled: true,
                fillColor: const Color(0xFFFFF5F2),
                hintText: 'Search phishing, password, breach, 2FA, Wi-Fi...',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
                contentPadding:
                const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                prefixIcon: const Icon(Icons.search, color: Colors.brown),
                suffixIcon: q.isEmpty
                    ? null
                    : IconButton(
                  icon: const Icon(Icons.clear, color: Colors.brown),
                  onPressed: () {
                    _search.clear();
                    setState(() {});
                  },
                ),
              ),
            ),
            const SizedBox(height: 10),

            // Header row: tip count + favorites toggle
            Row(
              children: [
                Text(
                  'Tips: ${tips.length}',
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    color: Colors.brown,
                  ),
                ),
                const Spacer(),
                FilterChip(
                  label: const Text('Favorites'),
                  selectedColor: Colors.brown.withOpacity(0.15),
                  checkmarkColor: Colors.brown,
                  selected: _showOnlyFavorites,
                  onSelected: (_) {
                    setState(() {
                      _showOnlyFavorites = !_showOnlyFavorites;
                    });
                  },
                ),
              ],
            ),
            const SizedBox(height: 10),

            // Category shortcuts
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                FilterChip(
                  label: const Text('All'),
                  selected: q.isEmpty,
                  selectedColor: Colors.brown.withOpacity(0.15),
                  onSelected: (_) {
                    _search.clear();
                    setState(() {});
                  },
                ),
                for (final cat in _categories)
                  OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.brown,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      side: BorderSide(
                        color: q == cat ? Colors.brown : Colors.brown.shade200,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(18),
                      ),
                    ),
                    onPressed: () {
                      _search.text = cat;
                      setState(() {});
                    },
                    child: Text(cat),
                  ),
              ],
            ),
            const SizedBox(height: 12),

            // List of tips
            Expanded(
              child: tips.isEmpty
                  ? Center(
                child: Text(
                  'No tips found',
                  style: TextStyle(
                    color: Colors.brown.withOpacity(0.6),
                  ),
                ),
              )
                  : ListView.separated(
                itemCount: tips.length,
                separatorBuilder: (_, __) =>
                const SizedBox(height: 10),
                itemBuilder: (_, i) {
                  final t = tips[i];
                  final fav = _favorites.contains(t.id);
                  return Card(
                    color: const Color(0xFFFFF5F2),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: ListTile(
                      leading: Icon(t.icon, color: Colors.brown),
                      title: Text(
                        t.title,
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      // Body text + category pill
                      subtitle: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(t.body),
                          const SizedBox(height: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color:
                              Colors.brown.withOpacity(0.08),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              t.category.toUpperCase(),
                              style: TextStyle(
                                fontSize: 11,
                                color: Colors.brown.shade700,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                      trailing: Wrap(
                        spacing: 6,
                        children: [
                          // Copy single tip
                          IconButton(
                            tooltip: 'Copy',
                            icon: const Icon(
                              Icons.copy_outlined,
                              color: Colors.brown,
                            ),
                            onPressed: () {
                              Clipboard.setData(
                                ClipboardData(
                                  text:
                                  '${t.title}: ${t.body}',
                                ),
                              );
                              ScaffoldMessenger.of(context)
                                  .showSnackBar(
                                const SnackBar(
                                  content: Text('Copied'),
                                ),
                              );
                            },
                          ),
                          // Favorite toggle
                          IconButton(
                            tooltip:
                            fav ? 'Unfavorite' : 'Favorite',
                            icon: Icon(
                              fav
                                  ? Icons.bookmark
                                  : Icons.bookmark_add_outlined,
                              color: fav
                                  ? Colors.redAccent
                                  : Colors.brown,
                            ),
                            onPressed: () {
                              setState(() {
                                if (fav) {
                                  _favorites.remove(t.id);
                                } else {
                                  _favorites.add(t.id);
                                }
                              });
                            },
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ---------- Data model ----------

class _Tip {
  final int id;
  final String title;
  final String body;
  final String category;
  final IconData icon;
  const _Tip(this.id, this.title, this.body, this.category, this.icon);
}

// Categories used in filters
const _categories = <String>[
  'phishing',
  'password',
  'breach',
  '2fa',
  'privacy',
  'wifi',
  'updates',
  'backup',
  'mobile',
  'social',
  'banking',
];

// Tip list
// Short and direct so users read quickly
final List<_Tip> _allTips = <_Tip>[
  // phishing
  _Tip(
    1,
    'Check the URL',
    'Look for typos, extra words, numbers, or odd subdomains.',
    'phishing',
    Icons.phishing,
  ),
  _Tip(
    2,
    'Avoid email links',
    'Open a new tab and type the address yourself.',
    'phishing',
    Icons.mail_outline,
  ),
  _Tip(
    3,
    'Report suspicious messages',
    'Use in-app report or your provider abuse address.',
    'phishing',
    Icons.report_gmailerrorred,
  ),
  _Tip(
    4,
    'Slow down before you tap',
    'If a message feels aggressive or urgent, verify through another channel.',
    'phishing',
    Icons.report_problem_outlined,
  ),

  // password
  _Tip(
    10,
    'Use 12+ characters',
    'Use a unique password for each important account.',
    'password',
    Icons.password,
  ),
  _Tip(
    11,
    'Add symbols and digits',
    'Mix upper, lower, digits, and symbols for stronger passwords.',
    'password',
    Icons.key,
  ),
  _Tip(
    12,
    'Use a manager',
    'Let a password manager store and create complex passwords.',
    'password',
    Icons.vpn_key_outlined,
  ),
  _Tip(
    13,
    'Avoid reuse',
    'Do not reuse bank or email passwords on other sites.',
    'password',
    Icons.lock_outline,
  ),

  // breach
  _Tip(
    15,
    'Check breaches often',
    'Run a breach scan for your main email every few weeks.',
    'breach',
    Icons.warning_amber_rounded,
  ),
  _Tip(
    16,
    'React to breach alerts',
    'If a breach appears, change the password and enable 2FA.',
    'breach',
    Icons.shield_moon_outlined,
  ),
  _Tip(
    17,
    'Separate emails',
    'Use one email for banking and another for public sign-ups.',
    'breach',
    Icons.alternate_email,
  ),

  // 2FA
  _Tip(
    20,
    'Turn on 2FA',
    'Use an authenticator app when possible instead of SMS.',
    '2fa',
    Icons.security,
  ),
  _Tip(
    21,
    'Store backup codes',
    'Keep backup codes offline in a safe place.',
    '2fa',
    Icons.note_alt_outlined,
  ),

  // privacy
  _Tip(
    30,
    'Review app permissions',
    'Limit camera, mic, contacts, and location access.',
    'privacy',
    Icons.privacy_tip,
  ),
  _Tip(
    31,
    'Hide personal info',
    'Remove phone and email from public profiles when not needed.',
    'privacy',
    Icons.person_off,
  ),
  _Tip(
    32,
    'Limit quiz links',
    'Avoid “fun” quizzes that ask for access to social accounts.',
    'privacy',
    Icons.quiz_outlined,
  ),

  // Wi-Fi
  _Tip(
    40,
    'Avoid public Wi-Fi for logins',
    'Use mobile data or a trusted network for banking or email.',
    'wifi',
    Icons.wifi_tethering_off,
  ),
  _Tip(
    41,
    'Change router password',
    'Change default router password and update firmware.',
    'wifi',
    Icons.router,
  ),

  // updates
  _Tip(
    50,
    'Update devices weekly',
    'Install system and app updates once a week.',
    'updates',
    Icons.system_update,
  ),
  _Tip(
    51,
    'Auto-update browsers',
    'Keep your browser and extensions up to date.',
    'updates',
    Icons.update,
  ),

  // backup
  _Tip(
    60,
    'Back up important data',
    'Keep at least one offline backup for key files.',
    'backup',
    Icons.backup_table,
  ),
  _Tip(
    61,
    'Test recovery once',
    'Restore a file from backup to confirm it works.',
    'backup',
    Icons.restore,
  ),

  // mobile
  _Tip(
    70,
    'Lock your phone',
    'Use PIN, fingerprint, or face lock with short timeout.',
    'mobile',
    Icons.smartphone,
  ),
  _Tip(
    71,
    'Install apps from trusted stores',
    'Avoid APKs from unknown links.',
    'mobile',
    Icons.app_shortcut,
  ),

  // social
  _Tip(
    80,
    'Review friend requests',
    'Accept requests only from people you know.',
    'social',
    Icons.people_alt_outlined,
  ),
  _Tip(
    81,
    'Limit oversharing',
    'Avoid posting ID photos, travel dates, or full address.',
    'social',
    Icons.share_outlined,
  ),

  // banking
  _Tip(
    90,
    'Use official banking apps',
    'Open your bank app directly instead of tapping links.',
    'banking',
    Icons.account_balance,
  ),
  _Tip(
    91,
    'Turn on alerts',
    'Enable SMS or app alerts for card payments and transfers.',
    'banking',
    Icons.notifications_active_outlined,
  ),
];
