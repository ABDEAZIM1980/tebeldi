import 'package:flutter/material.dart';

void main() => runApp(const TebeldiApp());

class TebeldiApp extends StatelessWidget {
  const TebeldiApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'تبلدي',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(colorSchemeSeed: const Color(0xFF1F4D3A)),
      builder: (context, child) =>
          Directionality(textDirection: TextDirection.rtl, child: child!),
      home: Scaffold(
        appBar: AppBar(title: const Text('تبلدي 🌳')),
        body: const Center(
          child: Text('مرحب بيك في تبلدي', style: TextStyle(fontSize: 24)),
        ),
      ),
    );
  }
}
