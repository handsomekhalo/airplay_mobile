
import 'package:flutter/material.dart';

import 'features/auth/login_screen.dart';
import 'features/player/player_controller.dart';

void main() {
  runApp(const AirPlayAfricaApp());
}

class AirPlayAfricaApp extends StatefulWidget {
  const AirPlayAfricaApp({super.key});

  @override
  State<AirPlayAfricaApp> createState() => _AirPlayAfricaAppState();
}

class _AirPlayAfricaAppState extends State<AirPlayAfricaApp> {
  final PlayerController _player = PlayerController();

  @override
  void dispose() {
    _player.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'AirPlay Africa',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFFFF6B35),
          brightness: Brightness.dark,
        ),
      ),
      home: LoginScreen(player: _player),
    );
  }
}


