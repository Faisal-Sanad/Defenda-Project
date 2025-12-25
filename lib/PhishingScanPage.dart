import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'vt_scan_service.dart';
import 'phishing_history_page.dart';

/// One offline scan record stored in SharedPreferences
class OfflineScanItem {
  final String url;
  final String risk;
  final String reason;
  final DateTime time;

  OfflineScanItem({
    required this.url,
    required this.risk,
    required this.reason,
    required this.time,
  });

  /// Convert to JSON friendly map
  Map<String, dynamic> toJson() => {
    'url': url,
    'risk': risk,
    'reason': reason,
    'time': time.toIso8601String(),
  };

  /// Build from stored JSON map
  factory OfflineScanItem.fromJson(Map<String, dynamic> j) {
    return OfflineScanItem(
      url: (j['url'] ?? '').toString(),
      risk: (j['risk'] ?? 'Low').toString(),
      reason: (j['reason'] ?? '').toString(),
      time: DateTime.tryParse((j['time'] ?? '').toString()) ?? DateTime.now(),
    );
  }
}

/// One online scan record stored in SharedPreferences
class OnlineScanItem {
  final String url;
  final String verdict;
  final Map<String, String> stats;
  final DateTime time;

  OnlineScanItem({
    required this.url,
    required this.verdict,
    required this.stats,
    required this.time,
  });

  /// Convert to JSON friendly map
  Map<String, dynamic> toJson() => {
    'url': url,
    'verdict': verdict,
    'stats': stats,
    'time': time.toIso8601String(),
  };

  /// Build from stored JSON map
  factory OnlineScanItem.fromJson(Map<String, dynamic> j) {
    return OnlineScanItem(
      url: (j['url'] ?? '').toString(),
      verdict: (j['verdict'] ?? 'Low').toString(),
      stats: Map<String, String>.from(
        (j['stats'] ?? {}).map(
              (k, v) => MapEntry(k.toString(), v.toString()),
        ),
      ),
      time: DateTime.tryParse((j['time'] ?? '').toString()) ?? DateTime.now(),
    );
  }
}

class PhishingScanPage extends StatefulWidget {
  const PhishingScanPage({super.key});

  @override
  State<PhishingScanPage> createState() => _PhishingScanPageState();
}

class _PhishingScanPageState extends State<PhishingScanPage> {
  // URL input
  final _urlCtrl = TextEditingController();
  final _focus = FocusNode();

  // Loading flags for buttons
  bool _offlineLoading = false;
  bool _onlineLoading = false;

  // Latest results to show on screen
  OfflineScanItem? _lastOffline;
  OnlineScanItem? _lastOnline;

  // Full history lists for both modes
  final List<OfflineScanItem> _offlineHistory = [];
  final List<OnlineScanItem> _onlineHistory = [];

  @override
  void initState() {
    super.initState();
    _loadHistory();
    _focus.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _urlCtrl.dispose();
    _focus.dispose();
    super.dispose();
  }

  /// Read saved history from SharedPreferences
  Future<void> _loadHistory() async {
    final pref = await SharedPreferences.getInstance();

    final offRaw = pref.getString('offline_history') ?? '[]';
    final onRaw = pref.getString('online_history') ?? '[]';

    final offList = (jsonDecode(offRaw) as List)
        .map((e) => OfflineScanItem.fromJson(Map<String, dynamic>.from(e)))
        .toList();

    final onList = (jsonDecode(onRaw) as List)
        .map((e) => OnlineScanItem.fromJson(Map<String, dynamic>.from(e)))
        .toList();

    setState(() {
      // Reverse so newest record appears first
      _offlineHistory
        ..clear()
        ..addAll(offList.reversed);
      _onlineHistory
        ..clear()
        ..addAll(onList.reversed);

      _lastOffline =
      _offlineHistory.isNotEmpty ? _offlineHistory.first : null;
      _lastOnline = _onlineHistory.isNotEmpty ? _onlineHistory.first : null;
    });
  }

  /// Save history lists to SharedPreferences
  Future<void> _saveHistory() async {
    final pref = await SharedPreferences.getInstance();

    await pref.setString(
      'offline_history',
      jsonEncode(_offlineHistory.map((e) => e.toJson()).toList()),
    );

    await pref.setString(
      'online_history',
      jsonEncode(_onlineHistory.map((e) => e.toJson()).toList()),
    );
  }

  /// Add https scheme if user entered bare domain
  String _cleanUrl(String raw) {
    final s = raw.trim();
    if (s.isEmpty) return s;
    if (s.startsWith('http://') || s.startsWith('https://')) return s;
    return 'https://$s';
  }

  /// Simple URL validation
  bool _validUrl(String raw) {
    try {
      final u = Uri.parse(_cleanUrl(raw));
      return u.host.isNotEmpty;
    } catch (_) {
      return false;
    }
  }

  /// Offline scan button handler
  Future<void> _runOffline() async {
    final raw = _urlCtrl.text.trim();
    if (!_validUrl(raw)) {
      _showSnack('Enter a valid URL');
      return;
    }

    setState(() => _offlineLoading = true);

    try {
      final url = _cleanUrl(raw);

      // Simple placeholder logic for offline engine
      final resRisk = url.startsWith('https://') ? 'Low' : 'High';
      final resReason = url.startsWith('https://')
          ? 'No phishing markers found'
          : 'Not using HTTPS';

      final item = OfflineScanItem(
        url: url,
        risk: resRisk,
        reason: resReason,
        time: DateTime.now(),
      );

      setState(() {
        _lastOffline = item;
        _offlineHistory.insert(0, item);
        // Keep list at 50 entries
        if (_offlineHistory.length > 50) _offlineHistory.removeLast();
      });

      await _saveHistory();
    } catch (e) {
      _showSnack('Offline scan failed: $e');
    } finally {
      if (mounted) setState(() => _offlineLoading = false);
    }
  }

  /// Online scan button handler, uses VirusTotal Lambda
  Future<void> _runOnline() async {
    final raw = _urlCtrl.text.trim();
    if (!_validUrl(raw)) {
      _showSnack('Enter a valid URL');
      return;
    }

    setState(() => _onlineLoading = true);

    try {
      final url = _cleanUrl(raw);

      // Call vt_scan_service.dart
      final vt = await VtScanService.scanUrl(url);

      final item = OnlineScanItem(
        url: vt.url.isEmpty ? url : vt.url,
        verdict: vt.verdict.isEmpty ? 'Unknown' : vt.verdict,
        stats: vt.stats.map((k, v) => MapEntry(k, v.toString())),
        time: DateTime.now(),
      );

      setState(() {
        _lastOnline = item;
        _onlineHistory.insert(0, item);
        // Keep list at 50 entries
        if (_onlineHistory.length > 50) _onlineHistory.removeLast();
      });

      await _saveHistory();
    } catch (e) {
      _showSnack('Online scan failed: $e');
    } finally {
      if (mounted) setState(() => _onlineLoading = false);
    }
  }

  /// Open full history screen
  void _openHistory() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const PhishingHistoryPage(),
      ),
    );
  }

  /// Show small snackbar message
  void _showSnack(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg)),
    );
  }

  /// Color helper for risk labels
  Color _riskColor(String risk) {
    final r = risk.toLowerCase();
    if (r.contains('high')) return Colors.redAccent;
    if (r.contains('medium')) return Colors.orange;
    return Colors.green;
  }

  @override
  Widget build(BuildContext context) {
    const bg = Color(0xFFFFF1EB);
    const card = Color(0xFFF5E9E2);
    const brand = Color(0xFFA44A3F);
    const accent = Color(0xFFD46A59);
    const softYellow = Color(0xFFFFF3C4);

    final urlFocused = _focus.hasFocus;

    return Scaffold(
      backgroundColor: bg,
      appBar: AppBar(
        backgroundColor: bg,
        elevation: 0,
        iconTheme: const IconThemeData(color: brand),
        title: const Text(
          'Phishing scan',
          style: TextStyle(color: brand, fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
        actions: [
          TextButton.icon(
            onPressed: _openHistory,
            icon: const Icon(Icons.history, color: brand),
            label: const Text(
              'History',
              style: TextStyle(color: brand, fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // URL input card
              Container(
                decoration: BoxDecoration(
                  color: card,
                  borderRadius: BorderRadius.circular(14),
                ),
                padding: const EdgeInsets.symmetric(horizontal: 10),
                child: Row(
                  children: [
                    const Icon(Icons.link, color: brand),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        controller: _urlCtrl,
                        focusNode: _focus,
                        decoration: const InputDecoration(
                          border: InputBorder.none,
                          hintText: 'Paste a link here',
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: () {
                        _urlCtrl.clear();
                        setState(() {
                          _lastOffline = null;
                          _lastOnline = null;
                        });
                      },
                      icon: const Icon(Icons.close, color: brand),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),

              // Small tip when field focused
              if (urlFocused)
                Container(
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: softYellow,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.amber),
                  ),
                  padding: const EdgeInsets.all(10),
                  child: const Text(
                    'Tip. Paste full link. Example: https://site.com/page',
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.black87,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),

              const SizedBox(height: 14),

              // Offline section
              const Text(
                'Offline scan',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: brand,
                ),
              ),
              const SizedBox(height: 2),
              const Text(
                'Quick local checks for common risks',
                style: TextStyle(fontSize: 12, color: Colors.black54),
              ),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                height: 46,
                child: ElevatedButton(
                  onPressed: _offlineLoading ? null : _runOffline,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: accent,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: _offlineLoading
                      ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                      : const Text(
                    'Scan offline',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
              ),
              const SizedBox(height: 10),

              // Offline last result card
              if (_lastOffline != null)
                _ResultCard(
                  icon: Icons.shield,
                  iconBg: _riskColor(_lastOffline!.risk).withOpacity(0.12),
                  iconColor: _riskColor(_lastOffline!.risk),
                  title: 'Risk: ${_lastOffline!.risk}',
                  subtitle: _lastOffline!.reason,
                ),

              const SizedBox(height: 16),

              // Online section
              const Text(
                'Online scan',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: brand,
                ),
              ),
              const SizedBox(height: 2),
              const Text(
                'Uses VirusTotal analysis',
                style: TextStyle(fontSize: 12, color: Colors.black54),
              ),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                height: 46,
                child: OutlinedButton(
                  onPressed: _onlineLoading ? null : _runOnline,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: brand,
                    side: const BorderSide(color: accent),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    backgroundColor: bg,
                  ),
                  child: _onlineLoading
                      ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                    ),
                  )
                      : const Text(
                    'Scan online',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
              ),
              const SizedBox(height: 10),

              // Online last result card
              if (_lastOnline != null)
                _ResultCard(
                  icon: Icons.verified,
                  iconBg:
                  _riskColor(_lastOnline!.verdict).withOpacity(0.12),
                  iconColor: _riskColor(_lastOnline!.verdict),
                  title: 'Risk: ${_lastOnline!.verdict}',
                  subtitle: _statsLine(_lastOnline!.stats),
                ),
            ],
          ),
        ),
      ),
    );
  }

  /// Build a short line from VirusTotal stats map
  static String _statsLine(Map<String, String> stats) {
    if (stats.isEmpty) return 'VirusTotal scan complete';
    final harmless = stats['harmless'] ?? stats['Harmless'];
    final malicious = stats['malicious'] ?? stats['Malicious'];
    final suspicious = stats['suspicious'] ?? stats['Suspicious'];
    final undetected = stats['undetected'] ?? stats['Undetected'];

    final parts = <String>[];
    if (harmless != null) parts.add('Harmless: $harmless');
    if (malicious != null) parts.add('Malicious: $malicious');
    if (suspicious != null) parts.add('Suspicious: $suspicious');
    if (undetected != null) parts.add('Undetected: $undetected');

    return parts.join(', ');
  }
}

/// Simple card widget for last result display
class _ResultCard extends StatelessWidget {
  final IconData icon;
  final Color iconBg;
  final Color iconColor;
  final String title;
  final String subtitle;

  const _ResultCard({
    required this.icon,
    required this.iconBg,
    required this.iconColor,
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFFF5E9E2),
        borderRadius: BorderRadius.circular(14),
      ),
      padding: const EdgeInsets.all(12),
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: iconBg,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: iconColor),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                    color: Color(0xFFA44A3F),
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  subtitle,
                  style: const TextStyle(fontSize: 12),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
