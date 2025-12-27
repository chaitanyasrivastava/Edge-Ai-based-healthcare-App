import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'heart_rate_page.dart'; // Ensures HeartRatePage is linked

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Medical ECG App',
      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: const Color(0xFFF7F7F7),
        primaryColor: const Color(0xFFFF7A29),
        fontFamily: 'Roboto',
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFFFF7A29),
          primary: const Color(0xFFFF7A29),
        ),
      ),
      // DIRECTLY load the main page
      home: const HeartRatePage(),
    );
  }
}