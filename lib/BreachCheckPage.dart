import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'breach_service.dart';
import 'breach_details_page.dart';

class BreachCheckPage extends StatefulWidget {
  const BreachCheckPage({super.key});

  @override
  State<BreachCheckPage> createState() => _BreachCheckPageState();
}

class _BreachCheckPageState extends State<BreachCheckPage> {
  final _ctrl = TextEditingController();
  final _focus = FocusNode();

  bool _loading = false;
  bool _detailsLoading = false;

  BreachResult? _lastQuick;
  final List<BreachResult> _history = [];

  @override
  void initState() {
    super.initState();
    _focus.addListener(() => setState(() {}));
    _loadHistory();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    _focus.dispose();
    super.dispose();
  }

  Future<void> _loadHistory() async {
    final pref = await SharedPreferences.getInstance();
    final raw = pref.getString('breach_history_quick') ?? '[]';

    try {
      final list = (jsonDecode(raw) as List)
          .map((e) => BreachResult.fromJson(Map<String, dynamic>.from(e)))
          .toList();

      setState(() {
        _history
          ..clear()
          ..addAll(list);
        _lastQuick = _history.isNotEmpty ? _history.first : null;
      });
    } catch (_) {
      setState(() {
        _history.clear();
        _lastQuick = null;
      });
    }
  }

  Future<void> _saveHistory() async {
    final pref = await SharedPreferences.getInstance();

    final raw = jsonEncode(
      _history
          .map((e) => {
        "email": e.email,
        "found": e.found,
        "items": e.items,
        "tips": e.tips,
      })
          .toList(),
    );

    await pref.setString('breach_history_quick', raw);
  }

  Future<void> _scanQuick() async {
    final email = _ctrl.text.trim().toLowerCase();

    if (!_isEmail(email)) {
      _showSnack('Enter a valid email');
      return;
    }

    setState(() {
      _loading = true;
      _lastQuick = null;
    });

    try {
      final res = await BreachService.checkEmail(email);

      setState(() {
        _lastQuick = res;
        _history.insert(0, res);
        if (_history.length > 50) _history.removeLast();
        _loading = false;
      });

      await _saveHistory();

      _showSnack(res.found ? 'Breaches found' : 'No breaches found');
    } catch (e) {
      setState(() => _loading = false);
      _showSnack('Error checking breach');
    }
  }

  Future<void> _openDetails() async {
    final quick = _lastQuick;
    if (quick == null || quick.found == false) return;

    setState(() => _detailsLoading = true);

    try {
      if (!mounted) return;
      setState(() => _detailsLoading = false);

      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => BreachDetailsPage(email: quick.email),
        ),
      );
    } catch (_) {
      if (!mounted) return;
      setState(() => _detailsLoading = false);
      _showSnack('Failed to open details');
    }
  }

  bool _isEmail(String v) {
    return RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(v);
  }

  Future<void> _clearAll() async {
    setState(() {
      _history.clear();
      _lastQuick = null;
    });

    final pref = await SharedPreferences.getInstance();
    await pref.remove('breach_history_quick');
  }

  void _showSnack(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg)),
    );
  }

  Color _riskColor(bool found) {
    return found ? Colors.redAccent : Colors.green;
  }

  @override
  Widget build(BuildContext context) {
    const bg = Color(0xFFFFF1EB);
    const card = Color(0xFFF5E9E2);
    const brand = Color(0xFFA44A3F);
    const accent = Color(0xFFD46A59);
    const softYellow = Color(0xFFFFF3C4);

    final focused = _focus.hasFocus;
    final quick = _lastQuick;

    return Scaffold(
      backgroundColor: bg,
      appBar: AppBar(
        backgroundColor: bg,
        elevation: 0,
        iconTheme: const IconThemeData(color: brand),
        title: const Text(
          'Breach check',
          style: TextStyle(color: brand, fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                decoration: BoxDecoration(
                  color: card,
                  borderRadius: BorderRadius.circular(14),
                ),
                padding:
                const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                child: Row(
                  children: [
                    const Icon(Icons.email_outlined, color: brand),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        controller: _ctrl,
                        focusNode: _focus,
                        keyboardType: TextInputType.emailAddress,
                        decoration: InputDecoration(
                          border: InputBorder.none,
                          hintText: 'email@example.com',
                          filled: focused,
                          fillColor:
                          focused ? softYellow.withOpacity(0.6) : null,
                        ),
                        onSubmitted: (_) => _scanQuick(),
                      ),
                    ),
                    IconButton(
                      onPressed: () {
                        _ctrl.clear();
                        setState(() => _lastQuick = null);
                      },
                      icon: const Icon(Icons.close, color: brand),
                    ),
                    const SizedBox(width: 4),
                    SizedBox(
                      height: 42,
                      child: ElevatedButton(
                        onPressed: _loading ? null : _scanQuick,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: accent,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        child: _loading
                            ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                            : const Text(
                          'Check',
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 8),

              if (focused)
                Container(
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: softYellow,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.amber),
                  ),
                  padding: const EdgeInsets.all(10),
                  child: const Text(
                    'Tip. Enter the email you want to verify.',
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.black87,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),

              const SizedBox(height: 14),

              if (quick != null) _QuickResultCard(result: quick),

              if (quick != null && quick.found)
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton.icon(
                    onPressed: _detailsLoading ? null : _openDetails,
                    icon: _detailsLoading
                        ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                        : Icon(Icons.info_outline, color: brand, size: 18),
                    label: Text(
                      'View details',
                      style: TextStyle(
                        color: brand,
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                    ),
                  ),
                ),

              const SizedBox(height: 16),

              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Recent checks',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: brand,
                    ),
                  ),
                  TextButton(
                    onPressed: _history.isEmpty ? null : _clearAll,
                    child: const Text(
                      'Clear',
                      style: TextStyle(
                        color: Colors.redAccent,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),

              if (_history.isEmpty)
                const Padding(
                  padding: EdgeInsets.only(top: 8),
                  child: Text(
                    'No checks yet',
                    style: TextStyle(color: Colors.black45),
                  ),
                ),

              if (_history.isNotEmpty)
                ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: _history.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 8),
                  itemBuilder: (context, i) {
                    final h = _history[i];
                    final hit = h.found;
                    final color = _riskColor(hit);

                    return InkWell(
                      onTap: () => setState(() => _lastQuick = h),
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        decoration: BoxDecoration(
                          color: card,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        padding: const EdgeInsets.all(10),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    h.email,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  const SizedBox(height: 3),
                                  Text(
                                    hit
                                        ? '${h.items.length} breaches'
                                        : 'No breaches found',
                                    style: const TextStyle(fontSize: 12),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ],
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: color.withOpacity(0.12),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Text(
                                hit ? 'Found' : 'Safe',
                                style: TextStyle(
                                  color: color,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _QuickResultCard extends StatelessWidget {
  final BreachResult result;
  const _QuickResultCard({required this.result});

  Color _riskColor(bool found) {
    return found ? Colors.redAccent : Colors.green;
  }

  String _itemName(dynamic b) {
    if (b is String) return b;
    if (b is Map) return (b['name'] ?? b['BreachID'] ?? b['Name'] ?? '').toString();
    return b.toString();
  }

  @override
  Widget build(BuildContext context) {
    const card = Color(0xFFF5E9E2);
    const brand = Color(0xFFA44A3F);

    final found = result.found;
    final color = _riskColor(found);

    return Container(
      decoration: BoxDecoration(
        color: card,
        borderRadius: BorderRadius.circular(14),
      ),
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: color.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  found ? Icons.warning_amber_rounded : Icons.verified,
                  color: color,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  found ? 'Breaches found' : 'No breaches found',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                    color: brand,
                  ),
                ),
              ),
              IconButton(
                icon: const Icon(Icons.copy_outlined, color: brand),
                onPressed: () {
                  Clipboard.setData(ClipboardData(text: result.email));
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Copied email')),
                  );
                },
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (found)
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: result.items.map((b) {
                final name = _itemName(b);
                if (name.isEmpty) return const SizedBox.shrink();
                return Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(
                        Icons.dataset_outlined,
                        size: 18,
                        color: brand,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          name,
                          style: const TextStyle(fontSize: 12),
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(),
            )
          else
            const Text(
              'No known exposures for this email in our quick check.',
              style: TextStyle(fontSize: 12),
            ),
          const SizedBox(height: 8),
          const Text(
            'Next steps',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: brand,
            ),
          ),
          const SizedBox(height: 6),
          ...result.tips.map((t) {
            return Padding(
              padding: const EdgeInsets.symmetric(vertical: 2),
              child: Row(
                children: [
                  const Icon(
                    Icons.check_circle,
                    size: 18,
                    color: Colors.green,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      t,
                      style: const TextStyle(fontSize: 12),
                    ),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }
}
