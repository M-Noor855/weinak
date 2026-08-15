import 'package:flutter/material.dart';
import 'screens/describe_location_screen.dart';

void main() {
  runApp(const WeinakApp());
}

class WeinakApp extends StatelessWidget {
  const WeinakApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'وين؟',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF2E7D32)),
        fontFamily: 'Roboto',
      ),
      home: const DescribeLocationScreen(),
    );
  }
}
