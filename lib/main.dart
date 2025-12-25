import 'package:flutter/material.dart';

// --- AMPLIFY IMPORTS ---
import 'package:amplify_flutter/amplify_flutter.dart';
import 'package:amplify_auth_cognito/amplify_auth_cognito.dart';
import 'amplifyconfiguration.dart';

// --- PAGE IMPORTS ---
import 'home_screen.dart'; // ✅ Imports the Grid Layout from the separate file
import 'Login_screen.dart';
import 'register_screen.dart';       // Ensure this file exists
import 'reset_password_screen.dart'; // Ensure this file exists
import 'verify_screen.dart';         // Ensure this file exists

import 'Password_Strength_Page.dart';
import 'PhishingScanPage.dart' as ps;
import 'BreachCheckPage.dart';
import 'SecurityScorePage.dart' as ss;
import 'SecurityTipsPage.dart';
import 'account_page.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  try {
    if (!Amplify.isConfigured) {
      final auth = AmplifyAuthCognito();
      await Amplify.addPlugin(auth);
      await Amplify.configure(amplifyconfig);
      safePrint('Successfully configured Amplify');
    }
  } on Exception catch (e) {
    safePrint('Error configuring Amplify: $e');
  }

  runApp(const DefendaApp());
}

class DefendaApp extends StatelessWidget {
  const DefendaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Defenda',
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFFA44A3F),
          background: const Color(0xFFFFF1EB),
        ),
        scaffoldBackgroundColor: const Color(0xFFFFF1EB),
      ),

      // ✅ Set the home to the checker to decide the initial route
      home: const AuthCheckScreen(),

      // --- ROUTES (All necessary routes included) ---
      routes: {
        '/home': (context) => const HomeScreen(),
        '/login': (context) => const LoginScreen(), // ✅ FIX: Logout now works
        '/signup': (context) => const RegisterScreen(),
        '/reset-password': (context) => const ResetPasswordScreen(),
        '/verify': (context) => const VerifyScreen(),

        '/score': (context) => const ss.SecurityScorePage(),
        '/phishing': (context) => const ps.PhishingScanPage(),
        '/breach': (context) => const BreachCheckPage(),
        '/tips': (context) => const SecurityTipsPage(),
      },
    );
  }
}

// ✅ AUTH CHECK SCREEN: Handles app startup state
class AuthCheckScreen extends StatefulWidget {
  const AuthCheckScreen({super.key});

  @override
  State<AuthCheckScreen> createState() => _AuthCheckScreenState();
}

class _AuthCheckScreenState extends State<AuthCheckScreen> {
  @override
  void initState() {
    super.initState();
    _checkAuth();
  }

  Future<void> _checkAuth() async {
    try {
      final session = await Amplify.Auth.fetchAuthSession();
      if (!mounted) return;

      if (session.isSignedIn) {
        // User is signed in -> Go to Home
        Navigator.pushReplacementNamed(context, '/home');
      } else {
        // User is signed out -> Go to Login
        Navigator.pushReplacementNamed(context, '/login');
      }
    } catch (e) {
      // If any error occurs, default to Login
      if (mounted) Navigator.pushReplacementNamed(context, '/login');
    }
  }

  @override
  Widget build(BuildContext context) {
    // Show a blank screen with a spinner while checking auth status
    return const Scaffold(
      backgroundColor: Color(0xFFFFF1EB),
      body: Center(
        child: CircularProgressIndicator(color: Color(0xFFA44A3F)),
      ),
    );
  }
}