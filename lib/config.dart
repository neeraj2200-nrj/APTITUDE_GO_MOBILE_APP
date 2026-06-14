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
  static const Color primaryColor = Color(0xFF4B53BB);
  static const Color primaryLightColor = Color(0xFF8B93FF);
  static const Color secondaryColor = Color(0xFF006A63);
  static const Color secondaryLightColor = Color(0xFF6EF5E7);
  static const Color tertiaryColor = Color(0xFF6351A2);
  static const Color accentColor = Color(0xFF6351A2); // Maps to tertiary
  static const Color dangerColor = Color(0xFFBA1A1A);
  static const Color successColor = Color(0xFF006A63);
  
  static const Color bgDark = Color(0xFF111422); // Elegant dark base
  static const Color cardDark = Color(0x731B1E30); // Glassmorphic dark card
  static const Color textLight = Color(0xFFF7F9FF);
  static const Color textMuted = Color(0xFF767684);

  static const Color bgLight = Color(0xFFF0F2F8); // Ethereal cool-toned grey base canvas
  static const Color cardLight = Color(0x66FFFFFF); // Glassmorphic light card (40% white)
  static const Color textDark = Color(0xFF181C20);
  
  static const Color outlineColor = Color(0xFF767684);
  static const Color outlineVariantColor = Color(0xFFC6C5D5);

  static const Color surfaceLowest = Color(0xFFFFFFFF);
  static const Color surfaceLow = Color(0xFFF1F3F9);
  static const Color surfaceDefault = Color(0xFFECEEF4);
  static const Color surfaceContainer = Color(0xFFECEEF4); // Backwards compatibility for dialog surfaces
  static const Color surfaceHigh = Color(0xFFE6E8EE);
  static const Color surfaceHighest = Color(0xFFE0E2E8);

  static const LinearGradient primaryGradient = LinearGradient(
    colors: [primaryColor, Color(0xFF6351A2)], // Primary to Tertiary
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient accentGradient = LinearGradient(
    colors: [secondaryColor, secondaryLightColor],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient goldGradient = LinearGradient(
    colors: [
      Color(0xFFBF953F),
      Color(0xFFFCF6BA),
      Color(0xFFB38728),
      Color(0xFFFBF5B7),
      Color(0xFFAA771C),
    ],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  // Raised Neumorphic Shadow
  static List<BoxShadow> neumorphicRaisedShadows({bool isDark = false}) {
    return [
      BoxShadow(
        color: isDark ? const Color(0x33000000) : const Color(0xFFD1D9E6),
        offset: const Offset(6, 6),
        blurRadius: 12,
        spreadRadius: 1,
      ),
      BoxShadow(
        color: isDark ? const Color(0x1AFFFFFF) : const Color(0xFFFFFFFF),
        offset: const Offset(-6, -6),
        blurRadius: 12,
        spreadRadius: 1,
      ),
    ];
  }

  // Recessed/Hollowed Neumorphic Inset approximation
  static BoxDecoration neumorphicRecessedDecoration({bool isDark = false, double radius = 12}) {
    return BoxDecoration(
      color: isDark ? const Color(0xFF171926) : const Color(0xFFECEEF4),
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(
        color: isDark ? const Color(0xFF282B3E) : const Color(0xFFD1D9E6),
        width: 1.5,
      ),
    );
  }

  static BoxDecoration glassmorphicBox({bool isDark = false, double radius = 32}) {
    return BoxDecoration(
      color: isDark ? const Color(0xFF1B1E30) : const Color(0xFFF0F2F8), // Matches base surfaces
      borderRadius: BorderRadius.circular(radius),
      boxShadow: neumorphicRaisedShadows(isDark: isDark), // Double-shadow raised neumorphic style
    );
  }
}

