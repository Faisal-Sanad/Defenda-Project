// FILE: lib/phishing_history_page.dart
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class PhishingHistoryPage extends StatefulWidget {
  const PhishingHistoryPage({super.key});

  @override
  State<PhishingHistoryPage> createState() => _PhishingHistoryPageState();
}

enum RiskFilter { all, low, medium, high }

class _ScanHistoryItem {
  final bool online; // true = VirusTotal, false = offline
  final String url;
  final String risk; // Low / Medium / High
  final DateTime time;
  final String info; // short description or stats line

  _ScanHistoryItem({
    required this.online,
    required this.url,
    required this.risk,
    required this.time,
    required this.info,
  });
}

class _PhishingHistoryPageState extends State<PhishingHistoryPage> {
  final List<_ScanHistoryItem> _all = [];
  bool _loading = true;
  RiskFilter _filter = RiskFilter.all;

  @override
  void initState() {
    super.initState();
    _loadHistory();
  }

  Future<void> _loadHistory() async {
    final prefs = await SharedPreferences.getInstance();

    final offRaw = prefs.getString('offline_history') ?? '[]';
    final onRaw = prefs.getString('online_history') ?? '[]';

    final List<dynamic> offList = jsonDecode(offRaw);
    final List<dynamic> onList = jsonDecode(onRaw);

    final items = <_ScanHistoryItem>[];

    // offline items
    for (final e in offList) {
      final m = Map<String, dynamic>.from(e as Map);
      final url = (m['url'] ?? '').toString();
      final risk = (m['risk'] ?? 'Low').toString();
      final reason = (m['reason'] ?? '').toString();
      final tStr = (m['time'] ?? '').toString();

      final parsed = DateTime.tryParse(tStr);
      final time =
      (parsed ?? DateTime.fromMillisecondsSinceEpoch(0)).toLocal();

      items.add(
        _ScanHistoryItem(
          online: false,
          url: url,
          risk: risk,
          time: time,
          info: reason.isEmpty ? 'Offline quick scan' : reason,
        ),
      );
    }

    // online items
    for (final e in onList) {
      final m = Map<String, dynamic>.from(e as Map);
      final url = (m['url'] ?? '').toString();
      final verdict = (m['verdict'] ?? 'Low').toString();
      final tStr = (m['time'] ?? '').toString();

      final parsed = DateTime.tryParse(tStr);
      final time =
      (parsed ?? DateTime.fromMillisecondsSinceEpoch(0)).toLocal();

      final statsMap = Map<String, dynamic>.from(m['stats'] ?? {});
      final stats = statsMap.map((k, v) => MapEntry(k.toString(), v.toString()));
      final info = _statsLine(stats);

      items.add(
        _ScanHistoryItem(
          online: true,
          url: url,
          risk: verdict,
          time: time,
          info: info.isEmpty ? 'VirusTotal scan' : info,
        ),
      );
    }

    // newest first
    items.sort((a, b) => b.time.compareTo(a.time));

    if (!mounted) return;
    setState(() {
      _all
        ..clear()
        ..addAll(items);
      _loading = false;
    });
  }

  List<_ScanHistoryItem> get _filteredItems {
    return _all.where((item) {
      final r = item.risk.toLowerCase();
      switch (_filter) {
        case RiskFilter.all:
          return true;
        case RiskFilter.low:
          return r.contains('low');
        case RiskFilter.medium:
          return r.contains('medium');
        case RiskFilter.high:
          return r.contains('high');
      }
    }).toList();
  }

  void _changeFilter(RiskFilter f) {
    setState(() => _filter = f);
  }

  String _filterLabel(RiskFilter f) {
    switch (f) {
      case RiskFilter.all:
        return 'All risks';
      case RiskFilter.low:
        return 'Low only';
      case RiskFilter.medium:
        return 'Medium only';
      case RiskFilter.high:
        return 'High only';
    }
  }

  @override
  Widget build(BuildContext context) {
    const bg = Color(0xFFFFF1EB);
    const card = Color(0xFFF5E9E2);
    const brand = Color(0xFFA44A3F);
    const accent = Color(0xFFD46A59);

    final items = _filteredItems;

    return Scaffold(
      backgroundColor: bg,
      appBar: AppBar(
        backgroundColor: bg,
        elevation: 0,
        iconTheme: const IconThemeData(color: brand),
        title: const Text(
          'Scan history',
          style: TextStyle(color: brand, fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
        actions: [
          PopupMenuButton<RiskFilter>(
            onSelected: _changeFilter,
            icon: const Icon(Icons.filter_list, color: brand),
            itemBuilder: (context) => const [
              PopupMenuItem(
                value: RiskFilter.all,
                child: Text('All risks'),
              ),
              PopupMenuItem(
                value: RiskFilter.low,
                child: Text('Low only'),
              ),
              PopupMenuItem(
                value: RiskFilter.medium,
                child: Text('Medium only'),
              ),
              PopupMenuItem(
                value: RiskFilter.high,
                child: Text('High only'),
              ),
            ],
          ),
        ],
      ),
      body: _loading
          ? const Center(
        child: CircularProgressIndicator(color: brand),
      )
          : items.isEmpty
          ? const Center(
        child: Text(
          'No scan history yet.',
          style: TextStyle(color: Colors.black54),
        ),
      )
          : ListView.builder(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 20),
        itemCount: items.length + 1,
        itemBuilder: (context, index) {
          if (index == 0) {
            return Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(
                _filterLabel(_filter),
                style: const TextStyle(
                  fontSize: 12,
                  color: Colors.black54,
                ),
              ),
            );
          }
          final item = items[index - 1];
          return _historyCard(
            item: item,
            card: card,
            brand: brand,
            accent: accent,
          );
        },
      ),
    );
  }

  Widget _historyCard({
    required _ScanHistoryItem item,
    required Color card,
    required Color brand,
    required Color accent,
  }) {
    final riskColor = _riskColor(item.risk);

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: card,
        borderRadius: BorderRadius.circular(14),
      ),
      padding: const EdgeInsets.all(12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: riskColor.withOpacity(0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              item.online ? Icons.verified : Icons.shield,
              color: riskColor,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  children: [
                    _chip(
                      label: 'Risk: ${item.risk}',
                      color: riskColor.withOpacity(0.14),
                      textColor: riskColor,
                    ),
                    _chip(
                      label: item.online ? 'Online scan' : 'Offline scan',
                      color: Colors.white.withOpacity(0.6),
                      textColor: Colors.brown,
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  item.url,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    color: Colors.brown,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  item.info,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 12),
                ),
                const SizedBox(height: 4),
                Text(
                  _formatTime(item.time),
                  style: const TextStyle(fontSize: 11, color: Colors.black45),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _chip({
    required String label,
    required Color color,
    required Color textColor,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w500,
          color: textColor,
        ),
      ),
    );
  }

  static Color _riskColor(String risk) {
    final r = risk.toLowerCase();
    if (r.contains('high')) return Colors.redAccent;
    if (r.contains('medium')) return Colors.orange;
    return Colors.green;
  }

  static String _formatTime(DateTime t) {
    final d = t;
    String two(int v) => v.toString().padLeft(2, '0');
    return '${d.year}-${two(d.month)}-${two(d.day)} ${two(d.hour)}:${two(d.minute)}';
  }

  static String _statsLine(Map<String, String> stats) {
    if (stats.isEmpty) return '';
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
