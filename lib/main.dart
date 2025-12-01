import 'package:flutter/material.dart';
import 'package:power_remote/pages/home_page.dart';

void main() {
  runApp(const PowerRemoteApp());
}

class PowerRemoteApp extends StatelessWidget {
  const PowerRemoteApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Power Remote',
      theme: ThemeData(
        primaryColor: const Color(0xFFF5F7FA),
        colorScheme: const ColorScheme.light(
          primary: Color(0xFFFFD740),
          secondary: Color(0xFFFFC107),
          surface: Color(0xFFF5F7FA),
        ),
        fontFamily: 'Inter',
      ),
      home: const HomePage(),
      debugShowCheckedModeBanner: false,
    );
  }
}
