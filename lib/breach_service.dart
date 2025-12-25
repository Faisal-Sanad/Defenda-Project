import 'dart:convert';
import 'package:http/http.dart' as http;

class BreachResult {
  final String email;
  final bool found;
  final List<Map<String, dynamic>> items;
  final List<String> tips;

  BreachResult({
    required this.email,
    required this.found,
    required this.items,
    required this.tips,
  });

  factory BreachResult.fromJson(Map<String, dynamic> j) {
    return BreachResult(
      email: (j['email'] ?? '').toString(),
      found: j['found'] == true,
      items: List<Map<String, dynamic>>.from(j['items'] ?? const []),
      tips: List<String>.from(j['tips'] ?? const []),
    );
  }
}

class BreachService {
  // QUICK CHECK LAMBDA URL
  static const String lambdaUrl =
      "https://ytdeeapjzmy5qymc7avskpe7640ksftd.lambda-url.us-east-1.on.aws/";

  static Future<BreachResult> checkEmail(String email) async {
    final res = await http.post(
      Uri.parse(lambdaUrl),
      headers: {"Content-Type": "application/json"},
      body: jsonEncode({"email": email}),
    );

    if (res.statusCode != 200) {
      throw Exception("Quick breach check failed: ${res.body}");
    }

    final data = jsonDecode(res.body);
    return BreachResult.fromJson(Map<String, dynamic>.from(data));
  }
}
