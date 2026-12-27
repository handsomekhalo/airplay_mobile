import 'package:flutter/material.dart';

import '../player/player_controller.dart';
import 'auth_storage.dart';
import 'login_screen.dart';

/// Clears the saved token on this phone and returns to login.
/// The server token is kept: the web app shares it.
Future<void> logout(
  BuildContext context,
  PlayerController player, {
  bool sessionExpired = false,
}) async {
  final navigator = Navigator.of(context);
  final messenger = ScaffoldMessenger.of(context);

  await player.reset();
  await AuthStorage.clearToken();

  navigator.pushAndRemoveUntil(
    MaterialPageRoute(builder: (_) => LoginScreen(player: player)),
    (route) => false,
  );

  if (sessionExpired) {
    messenger.showSnackBar(
      const SnackBar(content: Text('Session expired. Please log in again.')),
    );
  }
}
