import 'dart:convert';
import 'package:http/http.dart' as http;

/// Quick summary result used on the main phishing scan card.
class VtScanResult {
  final String url;
  final String verdict;
  final Map<String, dynamic> stats;
  final String? error;

  VtScanResult({
    required this.url,
    required this.verdict,
    required this.stats,
    required this.error,
  });

  factory VtScanResult.fromJson(Map<String, dynamic> j) {
    return VtScanResult(
      url: (j['url'] ?? '').toString(),
      verdict: (j['verdict'] ?? 'Unknown').toString(),
      stats: Map<String, dynamic>.from(j['stats'] ?? const {}),
      error: j['error'] == null ? null : j['error'].toString(),
    );
  }
}

/// Per-engine result for the full details page.
class VtEngineResult {
  final String name;
  final String category; // malicious / clean / suspicious / undetected
  final String result;
  final String method;
  final String engineVersion;
  final String engineUpdate;

  VtEngineResult({
    required this.name,
    required this.category,
    required this.result,
    required this.method,
    required this.engineVersion,
    required this.engineUpdate,
  });

  factory VtEngineResult.fromJson(Map<String, dynamic> j) {
    return VtEngineResult(
      name: (j['name'] ?? j['engine_name'] ?? '').toString(),
      category: (j['category'] ?? '').toString(),
      result: (j['result'] ?? '').toString(),
      method: (j['method'] ?? '').toString(),
      engineVersion: (j['engine_version'] ?? '').toString(),
      engineUpdate: (j['engine_update'] ?? '').toString(),
    );
  }
}

/// Full details result used on the "View full online details" page.
class VtScanDetails {
  final String url;
  final String verdict;
  final int harmless;
  final int malicious;
  final int suspicious;
  final int undetected;
  final List<VtEngineResult> engines;
  final String? error;

  VtScanDetails({
    required this.url,
    required this.verdict,
    required this.harmless,
    required this.malicious,
    required this.suspicious,
    required this.undetected,
    required this.engines,
    required this.error,
  });

  factory VtScanDetails.fromJson(Map<String, dynamic> j) {
    // stats might be under "stats" or "last_analysis_stats" or flat on root
    Map<String, dynamic> stats = {};
    if (j['stats'] is Map) {
      stats = Map<String, dynamic>.from(j['stats']);
    } else if (j['last_analysis_stats'] is Map) {
      stats = Map<String, dynamic>.from(j['last_analysis_stats']);
    }

    final harmless =
        int.tryParse('${stats['harmless'] ?? j['harmless'] ?? 0}') ?? 0;
    final malicious =
        int.tryParse('${stats['malicious'] ?? j['malicious'] ?? 0}') ?? 0;
    final suspicious =
        int.tryParse('${stats['suspicious'] ?? j['suspicious'] ?? 0}') ?? 0;
    final undetected =
        int.tryParse('${stats['undetected'] ?? j['undetected'] ?? 0}') ?? 0;

    final enginesJson = (j['engines'] ?? j['engine_results'] ?? []) as List;
    final engines = enginesJson
        .map((e) => VtEngineResult.fromJson(Map<String, dynamic>.from(e)))
        .toList();

    return VtScanDetails(
      url: (j['url'] ?? '').toString(),
      verdict: (j['verdict'] ?? 'Unknown').toString(),
      harmless: harmless,
      malicious: malicious,
      suspicious: suspicious,
      undetected: undetected,
      engines: engines,
      error: j['error'] == null ? null : j['error'].toString(),
    );
  }
}

class VtScanService {
  // Quick scan Lambda URL (working one)
  static const String quickLambdaUrl =
      'https://odawvcf5ztv6cmmeu7vaiurp7u0lgrck.lambda-url.us-east-1.on.aws/';

  // Full details Lambda URL
  // Update this to your latest FullURLDetails function URL if needed
  static const String detailsLambdaUrl =
      'https://tgp3rohtnzk2dlbhoyo7um7ei0voetcq.lambda-url.us-east-1.on.aws/';

  static Future<VtScanResult> scanUrl(String url) async {
    final res = await http.post(
      Uri.parse(quickLambdaUrl),
      headers: const {"Content-Type": "application/json"},
      body: jsonEncode({"url": url}),
    );

    final body = res.body.isEmpty ? '{}' : res.body;
    final decoded = jsonDecode(body);
    return VtScanResult.fromJson(Map<String, dynamic>.from(decoded));
  }

  /// Full report used on the details page.
  static Future<VtScanDetails> fetchDetails(String url) async {
    final res = await http.post(
      Uri.parse(detailsLambdaUrl),
      headers: const {"Content-Type": "application/json"},
      body: jsonEncode({"url": url}),
    );

    final body = res.body.isEmpty ? '{}' : res.body;
    final decoded = jsonDecode(body);
    return VtScanDetails.fromJson(Map<String, dynamic>.from(decoded));
  }
}
