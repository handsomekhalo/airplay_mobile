import 'package:audio_service/audio_service.dart';
import 'package:audio_session/audio_session.dart';
import 'package:flutter/material.dart';

import 'features/auth/auth_gate.dart';
import 'features/player/audio_handler.dart';
import 'features/player/player_controller.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Tells Android this is music, so calls and other apps interrupt it properly.
  final session = await AudioSession.instance;
  await session.configure(const AudioSessionConfiguration.music());

  // Lives as long as the app process, including in the background.
  final player = PlayerController();

  await AudioService.init(
    builder: () => AirPlayAudioHandler(player),
    config: const AudioServiceConfig(
      androidNotificationChannelId: 'africa.airplay.playback',
      androidNotificationChannelName: 'Playback',
      androidStopForegroundOnPause: false,
    ),
  );

  runApp(AirPlayAfricaApp(player: player));
}

class AirPlayAfricaApp extends StatelessWidget {
  const AirPlayAfricaApp({super.key, required this.player});

  final PlayerController player;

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
      home: AuthGate(player: player),
    );
  }
}
