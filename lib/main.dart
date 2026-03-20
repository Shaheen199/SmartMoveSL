import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'screens/auth_screen.dart';
import 'screens/home_screen.dart';
import 'services/auth_service.dart';
import 'theme/app_theme.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(
    options: const FirebaseOptions(
      apiKey: "AIzaSyAqkPtpYd4oLFoTxejo42wiuWaOn51H6CQ",
      authDomain: "smartmovesl.firebaseapp.com",
      projectId: "smartmovesl",
      storageBucket: "smartmovesl.firebasestorage.app",
      messagingSenderId: "755062575828",
      appId: "1:755062575828:web:1fc0bb85d2780e34ff2141",
    ),
  );

  runApp(const SmartMoveSLApp());
}

class SmartMoveSLApp extends StatelessWidget {
  const SmartMoveSLApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'SmartMoveSL',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,

      home: StreamBuilder(
        stream: AuthService().authStateChanges,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.active) {
            if (snapshot.hasData) {
              return const HomeScreen();
            } else {
              return const AuthScreen();
            }
          }

          return const Scaffold(
            body: Center(
              child: CircularProgressIndicator(),
            ),
          );
        },
      ),
    );
  }
}
