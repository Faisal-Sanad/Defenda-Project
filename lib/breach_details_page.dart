import 'package:flutter/material.dart';
import 'breach_details_service.dart';

class BreachDetailsPage extends StatefulWidget {
  final String email;
  const BreachDetailsPage({super.key, required this.email});

  @override
  State<BreachDetailsPage> createState() => _BreachDetailsPageState();
}

class _BreachDetailsPageState extends State<BreachDetailsPage> {
  bool _loading = true;
  BreachDetailsResult? _result;

  @override
  void initState() {
    super.initState();
    _loadDetails();
  }

  Future<void> _loadDetails() async {
    try {
      final res = await BreachDetailsService.fetchDetails(widget.email);
      if (!mounted) return;
      setState(() {
        _result = res;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Error: $e")),
      );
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
        iconTheme: const IconThemeData(color: brand),
        title: const Text(
          "Breach details",
          style: TextStyle(color: brand, fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: brand))
          : _result == null
          ? const Center(child: Text("No data"))
          : SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _summaryHeader(_result!, card, brand, accent),
              const SizedBox(height: 12),
              _tableHeader(card, brand),
              const SizedBox(height: 8),
              if (_result!.breaches.isEmpty)
                const Padding(
                  padding: EdgeInsets.only(top: 8),
                  child: Text(
                    "No breaches listed.",
                    style: TextStyle(color: Colors.black54),
                  ),
                )
              else
                ..._result!.breaches.map(
                      (b) => _breachRow(b, card, brand),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _summaryHeader(
      BreachDetailsResult r,
      Color card,
      Color brand,
      Color accent,
      ) {
    final riskBg = r.riskLabel.toLowerCase().contains('high')
        ? Colors.redAccent.withOpacity(0.15)
        : r.riskLabel.toLowerCase().contains('medium')
        ? Colors.orange.withOpacity(0.18)
        : Colors.green.withOpacity(0.15);

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: card,
        borderRadius: BorderRadius.circular(14),
      ),
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            r.email,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.bold,
              color: Colors.brown,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: riskBg,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  "Risk: ${r.riskLabel}",
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: Colors.brown,
                  ),
                ),
              ),
              _miniChip("Score: ${r.riskScore}", card, brand),
              _miniChip("Breaches: ${r.breaches.length}", card, brand),
              _miniChip("Pastes: ${r.pastesCount}", card, brand),
            ],
          ),
          if (r.pastesLastSeen.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              "Last paste seen: ${r.pastesLastSeen}",
              style: const TextStyle(fontSize: 12),
            ),
          ],
        ],
      ),
    );
  }

  Widget _miniChip(String text, Color bg, Color brand) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: bg.withOpacity(0.6),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: brand.withOpacity(0.2)),
      ),
      child: Text(
        text,
        style: const TextStyle(fontSize: 12, color: Colors.brown),
      ),
    );
  }

  Widget _tableHeader(Color card, Color brand) {
    return Container(
      decoration: BoxDecoration(
        color: card,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: brand.withOpacity(0.15)),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      child: const Row(
        children: [
          Expanded(
            flex: 2,
            child: Text(
              "Breach name",
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
            ),
          ),
          Expanded(
            flex: 4,
            child: Text(
              "Breach details",
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
            ),
          ),
          Expanded(
            flex: 2,
            child: Text(
              "Exposed records",
              textAlign: TextAlign.end,
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }

  Widget _breachRow(BreachInfo b, Color card, Color brand) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: card,
        borderRadius: BorderRadius.circular(12),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      child: ExpansionTile(
        tilePadding: EdgeInsets.zero,
        childrenPadding: const EdgeInsets.only(top: 6, bottom: 8),
        collapsedIconColor: brand,
        iconColor: brand,
        title: Row(
          children: [
            Expanded(
              flex: 2,
              child: Text(
                b.name,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                  color: Colors.brown,
                ),
              ),
            ),
            Expanded(
              flex: 4,
              child: Text(
                _shortDetails(b),
                style: const TextStyle(fontSize: 12),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            Expanded(
              flex: 2,
              child: Text(
                b.records.toString(),
                textAlign: TextAlign.end,
                style: const TextStyle(fontSize: 12),
              ),
            ),
          ],
        ),
        children: [
          if (b.domain.isNotEmpty) _kv("Domain", b.domain),
          if (b.industry.isNotEmpty) _kv("Industry", b.industry),
          if (b.breachDate.isNotEmpty) _kv("Breach date", b.breachDate),
          if (b.risk.isNotEmpty) _kv("Risk", b.risk),
          const SizedBox(height: 6),
          const Text(
            "Exposed data",
            style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 4),
          if (b.exposedData.isEmpty)
            const Text(
              "No exposed data listed.",
              style: TextStyle(fontSize: 12, color: Colors.black54),
            )
          else
            ...b.exposedData.map(
                  (d) => Padding(
                padding: const EdgeInsets.only(bottom: 2),
                child: Row(
                  children: [
                    const Icon(Icons.arrow_right, size: 16, color: Colors.brown),
                    const SizedBox(width: 4),
                    Expanded(child: Text(d, style: const TextStyle(fontSize: 12))),
                  ],
                ),
              ),
            ),
          const SizedBox(height: 8),
          const Text(
            "Description",
            style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 4),
          Text(
            b.description.isEmpty ? "No description" : b.description,
            style: const TextStyle(fontSize: 12),
          ),
        ],
      ),
    );
  }

  String _shortDetails(BreachInfo b) {
    final parts = <String>[];
    if (b.breachDate.isNotEmpty) parts.add(b.breachDate);
    if (b.exposedData.isNotEmpty) parts.add(b.exposedData.take(3).join(", "));
    return parts.isEmpty ? "Tap to view full report" : parts.join(" • ");
  }

  Widget _kv(String k, String v) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 2),
      child: Row(
        children: [
          SizedBox(
            width: 90,
            child: Text(
              "$k:",
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
            ),
          ),
          Expanded(child: Text(v, style: const TextStyle(fontSize: 12))),
        ],
      ),
    );
  }
}
