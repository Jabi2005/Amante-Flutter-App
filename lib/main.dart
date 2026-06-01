import 'dart:io' show Platform;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'firebase_options.dart';
import 'screens/screens.dart';
import 'services/services.dart';
import 'app_theme.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  if (!kIsWeb && (Platform.isWindows || Platform.isLinux)) {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  }
  
  // 1. Initialize Default App
  await Firebase.initializeApp(
    options: FirebaseConfigs.personal,
  );

  runApp(const AmanteApp());
}

class AmanteApp extends StatefulWidget {
  const AmanteApp({super.key});

  @override
  State<AmanteApp> createState() => _AmanteAppState();
}

class _AmanteAppState extends State<AmanteApp> {
  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: AppTheme.themeNotifier,
      builder: (context, currentMode, child) {
        return MaterialApp(
          title: 'Amante',
          debugShowCheckedModeBanner: false,
          themeMode: currentMode,
          theme: ThemeData(
            colorScheme: ColorScheme.fromSeed(
              seedColor: AppTheme.accent,
              brightness: Brightness.light,
            ),
            useMaterial3: true,
            scaffoldBackgroundColor: AppTheme.backgroundLight,
            fontFamily: 'Inter',
          ),
          darkTheme: ThemeData(
            colorScheme: ColorScheme.fromSeed(
              seedColor: AppTheme.accent,
              brightness: Brightness.dark,
            ),
            useMaterial3: true,
            scaffoldBackgroundColor: AppTheme.backgroundDark,
            fontFamily: 'Inter',
          ),
          home: StreamBuilder<bool>(
            stream: AuthService().authStateChanges,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Scaffold(
                  body: Center(
                    child: CircularProgressIndicator(color: AppTheme.accent),
                  ),
                );
              }
              
              if (snapshot.data == true) {
                return const HomeScreen();
              }
              
              return const LoginScreen();
            },
          ),
        );
      },
    );
  }
}
