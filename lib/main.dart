//➡️ start ---------------------------------------------------------------------------------------------
// Importing required packages for Firebase, Flutter, Provider for state management, and your custom screens/themes.
import 'firebase_options.dart';
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:provider/provider.dart';

import 'screens/verify_email_screen.dart';
import 'screens/login_screen.dart';
import 'screens/home_screen.dart';
import 'theme/theme_provider.dart';
//⬅️ end ------------------------------------------------------------------------------------------

//start ---------------------------------------------------------------------------------------------
// Main function: Initializes Flutter bindings and Firebase, then starts the app with ThemeProvider.
// The ThemeProvider allows switching between light and dark themes throughout the app.
void main() async {
  WidgetsFlutterBinding.ensureInitialized(); // Ensures Flutter is ready before Firebase is initialized.
  await Firebase.initializeApp( // Initializes Firebase with options specific to the current platform (Android, iOS, etc.)
    options: DefaultFirebaseOptions.currentPlatform,
  );

  runApp(
    ChangeNotifierProvider( // Provides ThemeProvider to the widget tree for global theme switching.
      create: (_) => ThemeProvider(),
      child: const MyApp(), // Launches the app.
    ),
  );
}
// --- end ------------------------------------------------------------------------------------------

//start ---------------------------------------------------------------------------------------------
// MyApp widget: Root of the app, builds MaterialApp with theme settings and route definitions.
class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    final themeProvider = Provider.of<ThemeProvider>(context); // Accessing the current theme mode.

    return MaterialApp(
      title: 'Notes App',
      debugShowCheckedModeBanner: false, // Removes the debug banner.
      
      // Defining light theme with custom font.
      theme: ThemeData.light().copyWith(
        textTheme: ThemeData.light().textTheme.apply(fontFamily: 'OpenSans'),
      ),

      // Defining dark theme with the same font.
      darkTheme: ThemeData.dark().copyWith(
        textTheme: ThemeData.dark().textTheme.apply(fontFamily: 'OpenSans'),
      ),

      themeMode: themeProvider.materialThemeMode, // Switches between light/dark based on provider.

      // App routes for navigation.
      initialRoute: '/',
      routes: {
        '/': (context) => const AuthGate(), // Auth check gate.
        '/login': (context) => const LoginScreen(),
        '/verify': (context) => const VerifyEmailScreen(),
        '/home': (context) => const HomeScreen(),
      },
    );
  }
}
// --- end ------------------------------------------------------------------------------------------

//start ---------------------------------------------------------------------------------------------
// AuthGate: This widget checks the Firebase user's authentication state and email verification status.
// Depending on the state, it navigates to the appropriate screen:
// - Circular progress while waiting.
// - If user is signed in and email verified → HomeScreen
// - If signed in but not verified → VerifyEmailScreen
// - If not signed in → LoginScreen
class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>( // Listens to Firebase auth state changes.
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (ctx, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          // Shows loading indicator while checking auth state.
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        if (snapshot.hasData) {
          final user = snapshot.data!;
          if (user.emailVerified) {
            // User is logged in and email is verified.
            return const HomeScreen();
          } else {
            // User is logged in but email is not verified.
            return const VerifyEmailScreen();
          }
        } else {
          // User is not logged in.
          return const LoginScreen();
        }
      },
    );
  }
}
// --- end ------------------------------------------------------------------------------------------
