import 'dart:convert';

import 'package:amplify_flutter/amplify_flutter.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

class PasswordRemoteService {
  // Your Lambda function URL.
  static const String endpoint =
      'https://3imsadjppjumxmgbrvj52wztsa0czupd.lambda-url.us-east-1.on.aws/';

  /// Get Cognito user ID (sub). If anything fails, return a fixed id so
  /// the Lambda still gets called.
  static Future<String> getUserId() async {
    try {
      final user = await Amplify.Auth.getCurrentUser();
      // This is the Cognito sub / unique id.
      return user.userId;
    } catch (e) {
      debugPrint('getUserId error: $e');
      // Fallback for now so we always hit Lambda.
      return 'test-user-1';
    }
  }

  /// Save password to DynamoDB through your Lambda function.
  static Future<bool> savePasswordRemote({
    required String label,
    required String password,
    required int strengthScore,
  }) async {
    try {
      final userId = await getUserId();

      final body = jsonEncode({
        'label': label,
        'passwordPlain': password,
        'strengthScore': strengthScore,
      });

      final response = await http.post(
        Uri.parse(endpoint),
        headers: {
          'Content-Type': 'application/json',
          'X-User-Id': userId,
        },
        body: body,
      );

      debugPrint('Lambda status: ${response.statusCode}');
      debugPrint('Lambda body: ${response.body}');

      if (response.statusCode == 200 || response.statusCode == 201) {
        return true;
      }
      return false;
    } catch (e) {
      debugPrint('savePasswordRemote error: $e');
      return false;
    }
  }
}
