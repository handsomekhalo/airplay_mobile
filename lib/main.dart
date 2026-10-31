
import 'package:flutter/material.dart';

import 'features/tracks/browse_tracks_screen.dart';
import 'features/auth/login_screen.dart';

void main() {
  runApp(const AirPlayAfricaApp());
}

class AirPlayAfricaApp extends StatelessWidget {
  const AirPlayAfricaApp({super.key});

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
      // home: const BrowseTracksScreen(),
      home: const LoginScreen(),
    );
  }
}


