import 'dart:io' show Platform;
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

import 'services/local_db.dart';
import 'config.dart';
import 'providers/auth_provider.dart';
import 'providers/practice_provider.dart';
import 'providers/store_provider.dart';
import 'providers/chat_provider.dart';
import 'providers/events_provider.dart';
import 'providers/admin_provider.dart';
import 'providers/jobs_provider.dart';
import 'screens/auth/login_screen.dart';
import 'screens/auth/splash_screen.dart';
import 'screens/candidate/candidate_dashboard.dart';
import 'screens/recruiter/recruiter_dashboard.dart';
import 'screens/admin/admin_dashboard.dart';

final bool isTest = !kIsWeb && Platform.environment.containsKey('FLUTTER_TEST');

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    await dotenv.load(fileName: ".env");
  } catch (e) {
    print("Could not load .env file: $e");
  }
  await LocalDatabase().init();
  runApp(const AptitudeGoApp());
}

class AptitudeGoApp extends StatelessWidget {
  const AptitudeGoApp({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthProvider()),
        ChangeNotifierProvider(create: (_) => PracticeProvider()),
        ChangeNotifierProvider(create: (_) => StoreProvider()),
        ChangeNotifierProvider(create: (_) => ChatProvider()),
        ChangeNotifierProvider(create: (_) => EventsProvider()),
        ChangeNotifierProvider(create: (_) => AdminProvider()),
        ChangeNotifierProvider(create: (_) => JobsProvider()),
      ],
      child: MaterialApp(
      title: 'Aptitude GO',
      debugShowCheckedModeBanner: false,
      themeMode: ThemeMode.system, // Support light/dark mode automatically
      
      // Premium Light Theme
      theme: ThemeData(
        brightness: Brightness.light,
        scaffoldBackgroundColor: AppConfig.bgLight,
        colorScheme: const ColorScheme.light(
          primary: AppConfig.primaryColor,
          secondary: AppConfig.primaryLightColor,
          error: AppConfig.dangerColor,
        ),
        textTheme: isTest
            ? ThemeData.light().textTheme
            : GoogleFonts.plusJakartaSansTextTheme(ThemeData.light().textTheme),
        appBarTheme: AppBarTheme(
          color: Colors.transparent,
          centerTitle: false,
          iconTheme: const IconThemeData(color: AppConfig.textDark),
          titleTextStyle: isTest
              ? const TextStyle(
                  color: AppConfig.textDark,
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                )
              : GoogleFonts.plusJakartaSans(
                  color: AppConfig.textDark,
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
          elevation: 0,
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: false,
          fillColor: Colors.transparent,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(9999),
            borderSide: const BorderSide(color: Colors.black12),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(9999),
            borderSide: const BorderSide(color: Colors.black12),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(9999),
            borderSide: const BorderSide(color: AppConfig.primaryColor, width: 1.5),
          ),
          errorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(9999),
            borderSide: const BorderSide(color: AppConfig.dangerColor, width: 1.5),
          ),
          focusedErrorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(9999),
            borderSide: const BorderSide(color: AppConfig.dangerColor, width: 2.0),
          ),
          contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        ),
      ),
      
      // Premium Dark Theme
      darkTheme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: AppConfig.bgDark,
        colorScheme: const ColorScheme.dark(
          primary: AppConfig.primaryColor,
          secondary: AppConfig.primaryLightColor,
          surface: AppConfig.cardDark,
          error: AppConfig.dangerColor,
        ),
        textTheme: isTest
            ? ThemeData.dark().textTheme
            : GoogleFonts.plusJakartaSansTextTheme(ThemeData.dark().textTheme),
        appBarTheme: AppBarTheme(
          color: Colors.transparent,
          centerTitle: false,
          iconTheme: const IconThemeData(color: AppConfig.textLight),
          titleTextStyle: isTest
              ? const TextStyle(
                  color: AppConfig.textLight,
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                )
              : GoogleFonts.plusJakartaSans(
                  color: AppConfig.textLight,
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
          elevation: 0,
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: false,
          fillColor: Colors.transparent,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(9999),
            borderSide: const BorderSide(color: Colors.white12),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(9999),
            borderSide: const BorderSide(color: Colors.white12),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(9999),
            borderSide: const BorderSide(color: AppConfig.primaryColor, width: 1.5),
          ),
          errorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(9999),
            borderSide: const BorderSide(color: AppConfig.dangerColor, width: 1.5),
          ),
          focusedErrorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(9999),
            borderSide: const BorderSide(color: AppConfig.dangerColor, width: 2.0),
          ),
          contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        ),
      ),
      
      home: const SplashScreen(),
    ),
  );
}
}

class AuthGate extends StatelessWidget {
  const AuthGate({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<AuthProvider>(context);
    final user = auth.currentUser;

    if (!auth.isAuthenticated || user == null) {
      return const LoginScreen();
    }

    if (user.isSuperuser) {
      return const AdminDashboard();
    }

    if (user.isCompany) {
      return const RecruiterDashboard();
    }

    return const CandidateDashboard();
  }
}
