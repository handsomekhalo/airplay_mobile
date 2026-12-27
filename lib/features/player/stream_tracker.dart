import 'dart:async';
import 'dart:math';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart';

import '../../core/api_client.dart';

/// Reports plays to Django, counting only time the audio was actually playing.
class StreamTracker {
  StreamTracker(this._player) {
    _timer = Timer.periodic(const Duration(seconds: 1), (_) => _tick());
  }

  static const _reportEvery = 30; // Matches STREAM_MIN_LISTEN_SECONDS.

  final AudioPlayer _player;
  late final Timer _timer;
  _StreamSession? _session;

  /// Call when a new play begins.
  void start({required int trackId, required String authToken}) {
    finish();
    final session = _StreamSession(_newUuid());
    session.created = _create(session.id, trackId, authToken);
    _session = session;
  }

  /// Sends the final listen time and ends the current play.
  void finish() {
    final session = _session;
    _session = null;
    if (session != null) unawaited(_report(session));
  }

  void dispose() {
    _timer.cancel();
    finish();
  }

  void _tick() {
    final session = _session;
    if (session == null ||
        !_player.playing ||
        _player.processingState != ProcessingState.ready) {
      return;
    }

    session.seconds++;
    if (session.seconds % _reportEvery == 0) unawaited(_report(session));
  }

  Future<bool> _create(String sessionId, int trackId, String token) async {
    try {
      await ApiClient.dio.post(
        '/media_streaming_management_api/record_stream_api/',
        data: {'track': trackId, 'session_id': sessionId, 'listen_time': 0},
        options: Options(headers: {'Authorization': 'Token $token'}),
      );
      return true;
    } catch (e) {
      debugPrint('Stream not recorded: $e');
      return false;
    }
  }

  Future<void> _report(_StreamSession session) async {
    final seconds = session.seconds;
    if (seconds == 0 || !await session.created) return;

    try {
      await ApiClient.dio.patch(
        '/media_streaming_management_api/update_stream_api/${session.id}/',
        data: {'listen_time': seconds},
      );
    } catch (e) {
      debugPrint('Listen time not updated: $e');
    }
  }

  static String _newUuid() {
    final random = Random.secure();
    final bytes = List<int>.generate(16, (_) => random.nextInt(256));
    bytes[6] = (bytes[6] & 0x0f) | 0x40; // Version 4
    bytes[8] = (bytes[8] & 0x3f) | 0x80;
    final hex = bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
    return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-'
        '${hex.substring(12, 16)}-${hex.substring(16, 20)}-${hex.substring(20)}';
  }
}

class _StreamSession {
  _StreamSession(this.id);

  final String id;
  late final Future<bool> created;
  int seconds = 0;
}
