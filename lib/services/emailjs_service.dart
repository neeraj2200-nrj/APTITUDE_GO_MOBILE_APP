import 'dart:convert';
import 'package:http/http.dart' as http;
import '../config.dart';

class EmailJsService {
  // REST API Endpoint for EmailJS
  static const String _sendEmailUrl = 'https://api.emailjs.com/api/v1.0/email/send';

  /// Sends a 6-digit verification OTP to the target email.
  /// Returns true if sent successfully, throws an exception or returns false otherwise.
  Future<bool> sendOtpEmail({
    required String email,
    required String otp,
    required String username,
  }) async {
    // Read config settings
    final serviceId = AppConfig.emailJsServiceId;
    final templateId = AppConfig.emailJsTemplateId;
    final publicKey = AppConfig.emailJsPublicKey;

    if (serviceId.contains('xxxxxx') || templateId.contains('xxxxxx') || publicKey.contains('xxxxxx')) {
      print('Warning: EmailJS is configured with dummy/placeholder keys.');
    }

    try {
      final response = await http.post(
        Uri.parse(_sendEmailUrl),
        headers: {
          'Content-Type': 'application/json',
          'Origin': 'http://localhost', // Required by EmailJS in some environments
        },
        body: jsonEncode({
          'service_id': serviceId,
          'template_id': templateId,
          'user_id': publicKey,
          'template_params': {
            'user_name': username,
            'otp': otp,
            'to_email': email,
          },
        }),
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        return true;
      } else {
        throw Exception('Failed to send email: ${response.body} (Status: ${response.statusCode})');
      }
    } catch (e) {
      print('Error sending EmailJS OTP: $e');
      rethrow;
    }
  }
}
