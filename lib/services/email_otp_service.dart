import 'dart:convert';
import 'package:http/http.dart' as http;

class EmailOtpService {
  static const String serviceId = "your_service_id";
  static const String templateId = "your_template_id";
  static const String publicKey = "your_public_key";

  static String? _generatedOtp;

  /// SEND OTP (STATIC)
  static Future<int> sendOtp(String email) async {
    _generatedOtp = _generateOtp();

    final url = Uri.parse("https://api.emailjs.com/api/v1.0/email/send");

    final response = await http.post(
      url,
      headers: {
        "origin": "http://localhost",
        "Content-Type": "application/json",
      },
      body: jsonEncode({
        "service_id": serviceId,
        "template_id": templateId,
        "user_id": publicKey,
        "template_params": {
          "to_email": email,
          "otp_code": _generatedOtp,
        }
      }),
    );

    return response.statusCode; // 200 = success, else fail
  }

  /// VERIFY OTP (STATIC)
  static Future<bool> verifyOtp(String email, String enteredOtp) async {
    return enteredOtp == _generatedOtp;
  }

  /// MAKE OTP
  static String _generateOtp() {
    final random = DateTime.now().millisecondsSinceEpoch.remainder(1000000);
    return random.toString().padLeft(6, '0');
  }
}
