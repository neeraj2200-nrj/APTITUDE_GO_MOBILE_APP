import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

class AppConfig {
  // EmailJS Configuration
  static String get emailJsServiceId => dotenv.env['EMAILJS_SERVICE_ID'] ?? 'service_2js9u4i';
  static String get emailJsTemplateId => dotenv.env['EMAILJS_TEMPLATE_ID'] ?? 'template_r4cypyl';
  static String get emailJsPublicKey => dotenv.env['EMAILJS_PUBLIC_KEY'] ?? 'y7apuJA-95V4w0aUQ';

  // Can be updated dynamically from the login screen (e.g. for real devices)
  static String baseUrl = 'http://192.168.1.7:8000';

  // API Endpoints
  static String get loginUrl => '$baseUrl/api/login/';
  static String get logoutUrl => '$baseUrl/api/logout/';
  static String get registerUrl => '$baseUrl/api/register/';
  
  static String get profileUrl => '$baseUrl/api/profile/';
  static String get editProfileUrl => '$baseUrl/api/profile/edit/';
  static String get uploadCertUrl => '$baseUrl/api/profile/upload-certificate/';
  static String deleteCertUrl(int id) => '$baseUrl/api/profile/delete-certificate/$id/';
  
  static String get inboxUrl => '$baseUrl/api/inbox/';
  static String chatDetailUrl(int id) => '$baseUrl/api/chat/$id/';
  static String sendMessageUrl(int id) => '$baseUrl/api/chat/$id/send/';
  static String startChatUrl(String username) => '$baseUrl/api/chat/start/$username/';
  
  static String get aptixUrl => '$baseUrl/api/aptix/';
  
  static String get practiceDashboardUrl => '$baseUrl/api/practice/dashboard/';
  static String startTestUrl(String slug) => '$baseUrl/api/practice/start/$slug/';
  static String get submitTestUrl => '$baseUrl/api/practice/submit/';
  static String get practicePdfsUrl => '$baseUrl/api/practice/pdfs/';
  
  static String get storeUrl => '$baseUrl/api/store/';
  static String buyItemUrl(int id) => '$baseUrl/api/store/buy/$id/';
  static String get spinStatusUrl => '$baseUrl/api/spin/status/';
  static String get processSpinUrl => '$baseUrl/api/spin/process/';
  
  static String get eventsUrl => '$baseUrl/api/events/';
  static String eventDetailUrl(int id) => '$baseUrl/api/events/$id/';
  static String registerEventUrl(int id) => '$baseUrl/api/events/$id/register/';
  static String startEventUrl(int id) => '$baseUrl/api/events/$id/start/';
  static String submitEventUrl(int id) => '$baseUrl/api/events/$id/submit/';
  
  static String get recruiterEventsUrl => '$baseUrl/api/recruiter/events/';
  static String get createEventUrl => '$baseUrl/api/recruiter/events/create/';
  static String addEventQuestionsUrl(int id) => '$baseUrl/api/recruiter/events/$id/questions/';
  static String cancelEventUrl(int id) => '$baseUrl/api/recruiter/events/$id/cancel/';
  static String eventResultsUrl(int id) => '$baseUrl/api/recruiter/events/$id/results/';
  static String get recruiterCandidatesUrl => '$baseUrl/api/recruiter/candidates/';
  
  static String get adminDashboardUrl => '$baseUrl/api/admin/dashboard/';
  static String get adminToggleMalpracticeUrl => '$baseUrl/api/admin/toggle-malpractice/';
  static String adminDeleteUserUrl(int id) => '$baseUrl/api/admin/delete-user/$id/';

  // Aesthetics & Design Tokens
  static const Color primaryColor = Color(0xFF4F46E5);
  static const Color primaryLightColor = Color(0xFF7C3AED);
  static const Color accentColor = Color(0xFFF59E0B);
  static const Color dangerColor = Color(0xFFEF4444);
  static const Color successColor = Color(0xFF10B981);
  
  static const Color bgDark = Color(0xFF0F172A);
  static const Color cardDark = Color(0xFF1E293B);
  static const Color textLight = Color(0xFFF1F5F9);
  static const Color textMuted = Color(0xFF94A3B8);

  static const Color bgLight = Color(0xFFF8FAFC);
  static const Color cardLight = Colors.white;
  static const Color textDark = Color(0xFF1E293B);
  
  static const LinearGradient primaryGradient = LinearGradient(
    colors: [primaryColor, primaryLightColor],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient accentGradient = LinearGradient(
    colors: [Color(0xFFFBBF24), Color(0xFFF59E0B)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static BoxDecoration glassmorphicBox({bool isDark = true, double radius = 16}) {
    return BoxDecoration(
      color: isDark ? const Color(0xDE1E293B) : const Color(0xE6FFFFFF),
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(
        color: isDark ? const Color(0x1AFFFFFF) : const Color(0x13000000),
        width: 1,
      ),
      boxShadow: [
        BoxShadow(
          color: Colors.black.withOpacity(isDark ? 0.3 : 0.05),
          blurRadius: 15,
          offset: const Offset(0, 10),
        ),
      ],
    );
  }
}
