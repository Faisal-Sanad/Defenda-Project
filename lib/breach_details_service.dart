// FILE: lib/breach_details_service.dart
import 'dart:convert';
import 'package:http/http.dart' as http;

class BreachDetailsResult {
  final String email;
  final String riskLabel;
  final int riskScore;
  final int pastesCount;
  final String pastesLastSeen;
  final List<BreachInfo> breaches;

  BreachDetailsResult({
    required this.email,
    required this.riskLabel,
    required this.riskScore,
    required this.pastesCount,
    required this.pastesLastSeen,
    required this.breaches,
  });

  // Used when API returns "Error: Not found"
  factory BreachDetailsResult.empty(String email) {
    return BreachDetailsResult(
      email: email,
      riskLabel: 'Unknown',
      riskScore: 0,
      pastesCount: 0,
      pastesLastSeen: '',
      breaches: const [],
    );
  }

  // Parse XposedOrNot breach-analytics JSON
  factory BreachDetailsResult.fromJson(Map<String, dynamic> j) {
    // Email
    final summary = j['BreachesSummary'];
    final email = summary is Map && summary['email'] != null
        ? summary['email'].toString()
        : (j['email'] ?? '').toString();

    // Risk label and score from BreachMetrics.risk[0]
    String riskLabel = 'Unknown';
    int riskScore = 0;
    final metrics = j['BreachMetrics'];
    if (metrics is Map) {
      final riskList = metrics['risk'];
      if (riskList is List && riskList.isNotEmpty) {
        final r = riskList.first;
        if (r is Map) {
          riskLabel = (r['risk_label'] ?? riskLabel).toString();
          final rs = r['risk_score'];
          if (rs is num) riskScore = rs.toInt();
        }
      }
    }

    // Pastes summary
    int pastesCount = 0;
    String pastesLastSeen = '';
    final pastesSummary = j['PastesSummary'];
    if (pastesSummary is Map) {
      final cnt = pastesSummary['cnt'];
      if (cnt is num) pastesCount = cnt.toInt();
      pastesLastSeen = (pastesSummary['tmpstmp'] ?? '').toString();
    }

    // Breach rows from ExposedBreaches.breaches_details
    final List<BreachInfo> breaches = [];
    final exposedBreaches = j['ExposedBreaches'];
    if (exposedBreaches is Map) {
      final details = exposedBreaches['breaches_details'];
      if (details is List) {
        for (final item in details) {
          if (item is Map) {
            breaches.add(
              BreachInfo.fromJson(Map<String, dynamic>.from(item)),
            );
          }
        }
      }
    }

    return BreachDetailsResult(
      email: email,
      riskLabel: riskLabel,
      riskScore: riskScore,
      pastesCount: pastesCount,
      pastesLastSeen: pastesLastSeen,
      breaches: breaches,
    );
  }
}

class BreachInfo {
  final String name;
  final String domain;
  final String industry;
  final String breachDate;
  final String risk;
  final int records;
  final List<String> exposedData;
  final String description;

  BreachInfo({
    required this.name,
    required this.domain,
    required this.industry,
    required this.breachDate,
    required this.risk,
    required this.records,
    required this.exposedData,
    required this.description,
  });

  // Parse one row from ExposedBreaches.breaches_details
  factory BreachInfo.fromJson(Map<String, dynamic> j) {
    final name =
    (j['breach'] ?? j['breachID'] ?? 'Unknown breach').toString();

    final domain = (j['domain'] ?? '').toString();
    final industry = (j['industry'] ?? '').toString();

    final breachDate =
    (j['xposed_date'] ?? j['breachedDate'] ?? '').toString();

    final risk =
    (j['password_risk'] ?? j['passwordRisk'] ?? '').toString();

    final recordsRaw = j['xposed_records'] ?? j['exposedRecords'] ?? 0;
    final int records =
    recordsRaw is num ? recordsRaw.toInt() : 0;

    final exposedRaw =
        j['xposed_data'] ?? j['exposedData'] ?? j['Exposed Data'] ?? [];
    List<String> exposedData = [];
    if (exposedRaw is List) {
      exposedData = exposedRaw.map((e) => e.toString()).toList();
    } else if (exposedRaw is String) {
      exposedData = exposedRaw
          .split(RegExp(r'[;,]'))
          .map((e) => e.trim())
          .where((e) => e.isNotEmpty)
          .toList();
    }

    final description =
    (j['details'] ?? j['exposureDescription'] ?? '').toString();

    return BreachInfo(
      name: name,
      domain: domain,
      industry: industry,
      breachDate: breachDate,
      risk: risk,
      records: records,
      exposedData: exposedData,
      description: description,
    );
  }
}

class BreachDetailsService {
  static const String _baseUrl =
      'https://api.xposedornot.com/v1/breach-analytics';

  // Fetch analytics directly from XposedOrNot
  static Future<BreachDetailsResult> fetchDetails(String email) async {
    final uri = Uri.parse('$_baseUrl?email=$email');

    final res = await http
        .get(
      uri,
      headers: {'Accept': 'application/json'},
    )
        .timeout(const Duration(seconds: 20));

    if (res.statusCode != 200) {
      throw Exception(
        'Breach details request failed: ${res.statusCode} ${res.body}',
      );
    }

    final decoded = jsonDecode(res.body);
    if (decoded is! Map<String, dynamic>) {
      throw Exception('Unexpected breach details response format');
    }

    if (decoded['Error'] != null) {
      // Email not found in XON
      return BreachDetailsResult.empty(email);
    }

    return BreachDetailsResult.fromJson(decoded);
  }
}
