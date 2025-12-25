class VtScanResult {
  final String url;
  final String analysisId;
  final String status;
  final Map<String, int> stats;
  final String permalink;

  VtScanResult({
    required this.url,
    required this.analysisId,
    required this.status,
    required this.stats,
    required this.permalink,
  });

  factory VtScanResult.fromJson(Map<String, dynamic> json) {
    final rawStats = json['stats'] ?? {};

    return VtScanResult(
      url: (json['url'] ?? '').toString(),
      analysisId: (json['analysisId'] ?? '').toString(),
      status: (json['status'] ?? 'queued').toString(),
      permalink: (json['permalink'] ?? '').toString(),
      stats: rawStats.map<String, int>(
            (key, value) => MapEntry(key.toString(), int.tryParse(value.toString()) ?? 0),
      ),
    );
  }

  String get verdict {
    final malicious = stats['malicious'] ?? 0;
    final suspicious = stats['suspicious'] ?? 0;

    if (malicious > 0 || suspicious > 0) return 'High';
    return 'Low';
  }
}
