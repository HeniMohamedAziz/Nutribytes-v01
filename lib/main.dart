import 'package:flutter/material.dart';
import 'package:nutribytev01/supabase/supabase_init.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'features/intro/introduction.dart';
import 'features/auth/login.dart';
import 'features/home/landing.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize Supabase
  await SupabaseManager().initialize();

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'NutriBytes',
      theme: ThemeData(
        primarySwatch: Colors.orange,
      ),
      home: FutureBuilder(
        future: _getInitialScreen(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Scaffold(
              body: Center(child: CircularProgressIndicator()),
            );
          }

          // Show appropriate screen based on state
          final screen = snapshot.data;
          if (screen == 'intro') {
            return const IntroductionScreen();
          } else if (screen == 'landing') {
            return const LandingPage();
          } else {
            return const LoginScreen();
          }
        },
      ),
      onGenerateRoute: (settings) {
        if (settings.name?.contains('login-callback') ?? false) {
          final uri = Uri.parse(settings.name!);
          SupabaseManager().handleDeepLink(uri);
        }
        return MaterialPageRoute(builder: (_) => const LoginScreen());
      },
    );
  }

  Future<String> _getInitialScreen() async {
    // Check if user has seen intro
    final prefs = await SharedPreferences.getInstance();
    final hasSeenIntro = prefs.getBool('hasSeenIntro') ?? false;

    if (!hasSeenIntro) {
      // Mark intro as seen
      await prefs.setBool('hasSeenIntro', true);
      return 'intro';
    }

    // Check if user is logged in
    final session = SupabaseManager().client.auth.currentSession;
    return session != null ? 'landing' : 'login';
  }
}