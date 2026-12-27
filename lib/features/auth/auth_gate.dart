import 'package:flutter/material.dart';

import '../player/player_controller.dart';
import '../tracks/browse_tracks_screen.dart';
import 'auth_storage.dart';
import 'login_screen.dart';

/// First screen: skips login when a token is already saved.
class AuthGate extends StatefulWidget {
  const AuthGate({super.key, required this.player});

  final PlayerController player;

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  // Created once, so a rebuild doesn't read storage again.
  late final Future<String?> _token = AuthStorage.getToken();

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<String?>(
      future: _token,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        // A storage read error leaves data null, which shows the login screen.
        return snapshot.data == null
            ? LoginScreen(player: widget.player)
            : BrowseTracksScreen(player: widget.player);
      },
    );
  }
}
