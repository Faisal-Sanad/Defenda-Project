import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'password_remote_service.dart';

class PasswordStrengthPage extends StatefulWidget {
  const PasswordStrengthPage({super.key});

  @override
  State<PasswordStrengthPage> createState() => _PasswordStrengthPageState();
}

class _PasswordStrengthPageState extends State<PasswordStrengthPage> {
  // Controllers for current password + label
  final _ctrl = TextEditingController();
  final _labelCtrl = TextEditingController();

  // Show / hide current password field
  bool _show = false;

  // Saved passwords stored locally
  List<_SavedItem> _saved = [];
  bool _loadingSaved = true;

  // Indexes of saved rows that show plain text
  final Set<int> _visibleSaved = {};

  @override
  void initState() {
    super.initState();
    _loadSaved();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    _labelCtrl.dispose();
    super.dispose();
  }

  // Load saved passwords from SharedPreferences
  Future<void> _loadSaved() async {
    final prefs = await SharedPreferences.getInstance();
    final list = prefs.getStringList('saved_passwords') ?? <String>[];

    final parsed = <_SavedItem>[];
    for (final raw in list) {
      parsed.add(_SavedItem.decode(raw));
    }

    if (!mounted) return;
    setState(() {
      _saved = parsed;
      _loadingSaved = false;
    });
  }

  // Store saved passwords back to SharedPreferences
  Future<void> _persistSaved() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(
      'saved_passwords',
      _saved.map((e) => e.encode()).toList(),
    );
  }

  // Save current password to local storage and remote service
  Future<void> _onSaveCurrent() async {
    final p = _ctrl.text;
    final label = _labelCtrl.text.trim();

    if (p.isEmpty || label.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter a password and label')),
      );
      return;
    }

    final exists = _saved.any(
          (s) =>
      s.password == p && s.label.toLowerCase() == label.toLowerCase(),
    );
    if (exists) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Password already saved for this label')),
      );
      return;
    }

    setState(() {
      _saved.insert(0, _SavedItem(label: label, password: p));
    });
    await _persistSaved();

    final analysis = _analyze(p);

    // Local save feedback
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Saved locally')),
    );

    // Remote save for DynamoDB or other backend
    final ok = await PasswordRemoteService.savePasswordRemote(
      label: label,
      password: p,
      strengthScore: analysis.level * 25, // 0–100 from level 0–4
    );

    if (ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Cloud save OK')),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Saved locally. Cloud save failed')),
      );
    }
  }

  // Remove one saved entry
  void _removeSavedAt(int index) {
    setState(() {
      _saved.removeAt(index);
      _visibleSaved.remove(index);
    });
    _persistSaved();
  }

  // Remove all saved entries
  void _clearSaved() {
    setState(() {
      _saved.clear();
      _visibleSaved.clear();
    });
    _persistSaved();
  }

  @override
  Widget build(BuildContext context) {
    // Fresh analysis for current password field
    final analysis = _analyze(_ctrl.text);

    return Scaffold(
      backgroundColor: const Color(0xFFFFF1EB),
      appBar: AppBar(
        backgroundColor: const Color(0xFFFFF1EB),
        elevation: 0,
        centerTitle: true,
        title: const Text(
          'Password strength',
          style: TextStyle(color: Colors.brown, fontWeight: FontWeight.bold),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            // Label input (Instagram, Email, Bank)
            TextField(
              controller: _labelCtrl,
              decoration: InputDecoration(
                filled: true,
                fillColor: const Color(0xFFFFF5F2),
                hintText: 'Label (Instagram, Email, Bank)',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
                contentPadding:
                const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                prefixIcon:
                const Icon(Icons.label_outline, color: Colors.brown),
              ),
            ),
            const SizedBox(height: 10),

            // Password input
            TextField(
              controller: _ctrl,
              obscureText: !_show,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                filled: true,
                fillColor: const Color(0xFFFFF5F2),
                hintText: 'Enter or generate a password',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
                contentPadding:
                const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                prefixIcon:
                const Icon(Icons.lock_outline, color: Colors.brown),
                suffixIcon: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (_ctrl.text.isNotEmpty)
                      IconButton(
                        icon: const Icon(Icons.close, color: Colors.brown),
                        onPressed: () {
                          _ctrl.clear();
                          setState(() {});
                        },
                      ),
                    IconButton(
                      icon: Icon(
                        _show ? Icons.visibility_off : Icons.visibility,
                        color: Colors.brown,
                      ),
                      onPressed: () => setState(() => _show = !_show),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),

            // Copy, generate, save buttons
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: _ctrl.text.isEmpty
                        ? null
                        : () {
                      Clipboard.setData(
                        ClipboardData(text: _ctrl.text),
                      );
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Copied')),
                      );
                    },
                    icon: const Icon(Icons.copy, size: 18),
                    label: const Text('Copy'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFE08574),
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () {
                      final p = generateStrong12();
                      _ctrl.text = p;
                      setState(() {});
                    },
                    icon: const Icon(Icons.auto_awesome, size: 18),
                    label: const Text('Generate'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.brown,
                      side: BorderSide(color: Colors.brown.withOpacity(0.3)),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _onSaveCurrent,
                    icon: const Icon(Icons.save_outlined, size: 18),
                    label: const Text('Save'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.brown,
                      side: BorderSide(color: Colors.brown.withOpacity(0.3)),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Strength meter
            _RegisterStyleMeter(level: analysis.level, label: analysis.label),
            const SizedBox(height: 8),
            Text(
              'Rule: 12+ chars (Uppercase, Lowercase, Number, Symbol)',
              style: TextStyle(
                fontSize: 11,
                color: Colors.brown.withOpacity(0.6),
              ),
            ),
            const SizedBox(height: 12),

            // Checklist rows (green / red)
            _Checklist(analysis: analysis),

            // Suggestions when tips list has content
            if (analysis.tips.isNotEmpty) ...[
              const SizedBox(height: 10),
              _Suggestions(analysis: analysis),
            ],
            const SizedBox(height: 14),

            // Saved passwords card
            Card(
              color: const Color(0xFFFFF5F2),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  children: [
                    Row(
                      children: [
                        const Text(
                          'Saved passwords',
                          style: TextStyle(
                            color: Colors.brown,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const Spacer(),
                        TextButton(
                          onPressed: _saved.isEmpty ? null : _clearSaved,
                          child: const Text('Clear all'),
                        ),
                      ],
                    ),
                    if (_loadingSaved)
                      const Padding(
                        padding: EdgeInsets.all(10),
                        child: CircularProgressIndicator(),
                      )
                    else if (_saved.isEmpty)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        child: Text(
                          'No saved passwords yet',
                          style: TextStyle(
                            color: Colors.brown.withOpacity(0.6),
                            fontSize: 12,
                          ),
                        ),
                      )
                    else
                      Column(
                        children: List.generate(_saved.length, (i) {
                          final item = _saved[i];
                          final visible = _visibleSaved.contains(i);
                          final display =
                          visible ? item.password : _mask(item.password);

                          return Column(
                            children: [
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                      CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          item.label,
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w600,
                                            color: Colors.brown,
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          display,
                                          style: const TextStyle(
                                            letterSpacing: 1.2,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  IconButton(
                                    icon: Icon(
                                      visible
                                          ? Icons.visibility_off
                                          : Icons.visibility,
                                      size: 18,
                                    ),
                                    onPressed: () {
                                      setState(() {
                                        if (visible) {
                                          _visibleSaved.remove(i);
                                        } else {
                                          _visibleSaved.add(i);
                                        }
                                      });
                                    },
                                  ),
                                  IconButton(
                                    icon: const Icon(Icons.copy, size: 18),
                                    onPressed: () {
                                      Clipboard.setData(
                                        ClipboardData(text: item.password),
                                      );
                                      ScaffoldMessenger.of(context)
                                          .showSnackBar(
                                        const SnackBar(
                                          content: Text('Copied'),
                                        ),
                                      );
                                    },
                                  ),
                                  IconButton(
                                    icon: const Icon(
                                      Icons.delete_outline,
                                      size: 18,
                                    ),
                                    onPressed: () => _removeSavedAt(i),
                                  ),
                                ],
                              ),
                              if (i != _saved.length - 1)
                                Divider(
                                  color: Colors.brown.withOpacity(0.15),
                                ),
                            ],
                          );
                        }),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Mask password for saved list (show last 4 chars only)
  String _mask(String p) {
    if (p.length <= 4) return '••••';
    final tail = p.substring(p.length - 4);
    return '${'•' * (p.length - 4)}$tail';
  }

  // Detect repeated pattern like "abababab" or "123123123"
  bool _isRepeatedPattern(String p) {
    if (p.length < 4) return false;

    for (int size = 1; size <= p.length ~/ 2; size++) {
      if (p.length % size != 0) continue;
      final unit = p.substring(0, size);
      final built = unit * (p.length ~/ size);
      if (built == p) return true;
    }
    return false;
  }

  // Main password analysis
  // Returns strength level 0–4, label, checklist rows, and suggestions
  _Analysis _analyze(String p) {
    if (p.isEmpty) return _Analysis.empty();

    final len = p.length;
    final hasUpper = RegExp(r'[A-Z]').hasMatch(p);
    final hasLower = RegExp(r'[a-z]').hasMatch(p);
    final hasDigit = RegExp(r'\d').hasMatch(p);
    final hasSymbol = RegExp(r'[@#$%^&+=!._?]').hasMatch(p);

    final typeCount = [
      hasUpper,
      hasLower,
      hasDigit,
      hasSymbol,
    ].where((b) => b).length;

    // Basic dictionary / pattern checks
    final common = [
      'password',
      '123456',
      'qwerty',
      'letmein',
      'welcome',
      'admin',
    ].any((w) => p.toLowerCase().contains(w));

    final keyboardSeq =
    RegExp(r'1234|2345|3456|abcd|qwer|asdf|zxcv').hasMatch(p.toLowerCase());

    final repeatedChars = RegExp(r'(.)\1{2,}').hasMatch(p);
    final repeatedPattern = _isRepeatedPattern(p.toLowerCase());

    // Long number run (for tips only, no downgrade)
    final longDigitRun = RegExp(r'\d{6,}').hasMatch(p);

    final mostlySingleType = typeCount == 1;
    final badCommonOrSeq = common || keyboardSeq || repeatedPattern;

    int level;

    // Level 1: Weak
    if (len < 8 || typeCount < 2 || badCommonOrSeq) {
      level = 1;
    }
    // Level 2: Fair
    else if (len < 10 || typeCount < 3 || mostlySingleType) {
      level = 2;
    }
    // Level 3: Good
    else if (len < 12 || typeCount < 4) {
      level = 3;
    }
    // Level 4: Strong
    else {
      level = 4;
    }

    String label;
    switch (level) {
      case 1:
        label = 'Weak';
        break;
      case 2:
        label = 'Fair';
        break;
      case 3:
        label = 'Good';
        break;
      default:
        label = 'Strong';
    }

    // Checklist rows for UI
    final checks = <_Check>[
      _Check('At least 12 characters', len >= 12),
      _Check('Lowercase letters', hasLower),
      _Check('Uppercase letters', hasUpper),
      _Check('Digits', hasDigit),
      _Check('Symbols', hasSymbol),
      _Check('No common words or sequences', !badCommonOrSeq),
      _Check('No repeated characters', !repeatedChars && !repeatedPattern),
    ];

    // Suggestions
    final tips = <String>[];
    if (len < 12) tips.add('Use at least 12 characters');
    if (typeCount < 4) {
      tips.add('Use uppercase, lowercase, digits, symbols');
    }
    if (badCommonOrSeq) tips.add('Avoid repeated words or simple sequences');
    if (repeatedChars) tips.add('Avoid repeated characters');
    if (mostlySingleType) tips.add('Mix multiple character types');
    if (longDigitRun) tips.add('Avoid long number-only runs');

    return _Analysis(
      level: level,
      label: label,
      checks: checks,
      tips: tips,
    );
  }

  // Random strong password generator (12+ chars, mixed types)
  String generateStrong12() {
    const lower = 'abcdefghijklmnopqrstuvwxyz';
    const upper = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ';
    const digits = '0123456789';
    const symbols = r'!@#$%^&*()-=+[]{}:,.?';
    const all = lower + upper + digits + symbols;

    final rand = math.Random.secure();
    String pick(String pool) => pool[rand.nextInt(pool.length)];

    // Make sure we cover all four types
    final buf = <String>[
      pick(lower),
      pick(upper),
      pick(digits),
      pick(symbols),
    ];

    // Fill remaining slots up to length 12
    while (buf.length < 12) {
      buf.add(pick(all));
    }

    buf.shuffle(rand);
    return buf.join();
  }
}

// Strength meter widget (4 segments + label)
class _RegisterStyleMeter extends StatelessWidget {
  final int level;
  final String label;
  const _RegisterStyleMeter({required this.level, required this.label});

  Color _segmentColor(int index) {
    if (level == 0) return Colors.grey.shade300;
    if (index >= level) return Colors.grey.shade300;
    if (level == 1) return Colors.redAccent;
    if (level == 2) return Colors.orange;
    if (level == 3) return Colors.amber;
    return Colors.green;
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      color: const Color(0xFFFFF5F2),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          children: [
            Row(
              children: List.generate(4, (index) {
                return Expanded(
                  child: Container(
                    height: 6,
                    margin: EdgeInsets.only(right: index < 3 ? 4 : 0),
                    decoration: BoxDecoration(
                      color: _segmentColor(index),
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                );
              }),
            ),
            const SizedBox(height: 8),
            Text(
              'Strength: $label',
              style: const TextStyle(
                color: Colors.brown,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// Checklist card that shows green/red rows
class _Checklist extends StatelessWidget {
  final _Analysis analysis;
  const _Checklist({required this.analysis});

  @override
  Widget build(BuildContext context) {
    return Card(
      color: const Color(0xFFFFF5F2),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          children: analysis.checks
              .map(
                (c) => Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                children: [
                  Icon(
                    c.ok ? Icons.check_circle : Icons.cancel,
                    color: c.ok ? Colors.green : Colors.redAccent,
                    size: 20,
                  ),
                  const SizedBox(width: 8),
                  Expanded(child: Text(c.label)),
                ],
              ),
            ),
          )
              .toList(),
        ),
      ),
    );
  }
}

// Suggestions card that lists short tips
class _Suggestions extends StatelessWidget {
  final _Analysis analysis;
  const _Suggestions({required this.analysis});

  @override
  Widget build(BuildContext context) {
    final bad = analysis.level <= 2;

    return Card(
      color: const Color(0xFFFFF1EB),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(
          color: bad ? Colors.redAccent.withOpacity(0.7) : Colors.transparent,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: analysis.tips
              .map(
                (t) => Padding(
              padding: const EdgeInsets.symmetric(vertical: 2),
              child: Row(
                children: [
                  const Icon(
                    Icons.warning_amber_rounded,
                    size: 18,
                    color: Colors.amber,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      t,
                      style: const TextStyle(color: Colors.black87),
                    ),
                  ),
                ],
              ),
            ),
          )
              .toList(),
        ),
      ),
    );
  }
}

// Data class for analysis result
class _Analysis {
  final int level;
  final String label;
  final List<_Check> checks;
  final List<String> tips;

  _Analysis({
    required this.level,
    required this.label,
    required this.checks,
    required this.tips,
  });

  factory _Analysis.empty() => _Analysis(
    level: 0,
    label: '—',
    checks: const [],
    tips: const [],
  );
}

// One checklist row
class _Check {
  final String label;
  final bool ok;
  _Check(this.label, this.ok);
}

// Local saved password entry
class _SavedItem {
  final String label;
  final String password;

  _SavedItem({
    required this.label,
    required this.password,
  });

  // Encode to single string for SharedPreferences
  String encode() => '$label|||$password';

  // Decode from older format (plain password) or new format with label
  factory _SavedItem.decode(String raw) {
    final parts = raw.split('|||');
    if (parts.length == 2) {
      return _SavedItem(label: parts[0], password: parts[1]);
    }
    // Old data, no label stored
    return _SavedItem(label: '', password: raw);
  }
}
