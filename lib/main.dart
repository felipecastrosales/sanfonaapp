import 'package:flutter/material.dart';

import 'sanfona_home.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const SanfonaApp());
}

class SanfonaApp extends StatelessWidget {
  const SanfonaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Sanfona',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepOrange),
        useMaterial3: true,
      ),
      home: const SanfonaHome(),
    );
  }
}
