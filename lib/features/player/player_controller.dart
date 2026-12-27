import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart';

import '../../models/track.dart';
import '../auth/auth_storage.dart';
import 'playback_api.dart';

/// Owns the only AudioPlayer in the app. Screens listen to it and call it.
class PlayerController extends ChangeNotifier {
  PlayerController() {
    _subscriptions = [
      _player.playingStream.listen((_) => _notify()),
      _player.processingStateStream.listen(_onProcessingState),
    ];
  }

  final AudioPlayer _player = AudioPlayer();
  late final List<StreamSubscription<dynamic>> _subscriptions;

  List<Track> _queue = [];
  Track? _currentTrack;
  bool _isLoading = false;
  bool _isDisposed = false;
  String? _errorMessage;

  // Goes up on every new selection, so a slow older request can't win.
  int _requestId = 0;

  Track? get currentTrack => _currentTrack;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  bool get isPlaying =>
      _player.playing && _player.processingState != ProcessingState.completed;

  void setQueue(List<Track> tracks) {
    _queue = List.of(tracks);
  }

  /// Play button on a track: pause, resume or switch to it.
  Future<void> toggle(Track track) async {
    if (_currentTrack?.id != track.id || _errorMessage != null) {
      await _load(track);
      return;
    }

    if (_isLoading) return;

    if (isPlaying) {
      await _player.pause();
    } else {
      if (_player.processingState == ProcessingState.completed) {
        await _player.seek(Duration.zero);
      }
      unawaited(_player.play());
    }
  }

  Future<void> next() async {
    final index = _currentIndex;
    if (index == -1 || index + 1 >= _queue.length) return;
    await _load(_queue[index + 1]);
  }

  Future<void> previous() async {
    final index = _currentIndex;
    if (index <= 0 || _player.position.inSeconds > 3) {
      await _player.seek(Duration.zero);
      return;
    }
    await _load(_queue[index - 1]);
  }

  int get _currentIndex =>
      _queue.indexWhere((track) => track.id == _currentTrack?.id);

  Future<void> _load(Track track) async {
    final requestId = ++_requestId;

    _currentTrack = track;
    _isLoading = true;
    _errorMessage = null;
    _notify();

    try {
      await _player.pause();

      final token = await AuthStorage.getToken();
      if (token == null) throw Exception('Not logged in');

      final url = await PlaybackApi.getPlayUrl(
        trackId: track.id,
        authToken: token,
      );
      if (requestId != _requestId || _isDisposed) return;

      await _player.setUrl(url);
      if (requestId != _requestId || _isDisposed) return;

      _isLoading = false;
      // Not awaited: play() only completes when playback stops.
      unawaited(_player.play());
      _notify();
    } catch (e) {
      if (requestId != _requestId || _isDisposed) return;

      debugPrint('Playback failed: $e');
      _isLoading = false;
      _errorMessage = 'Unable to play this track.';
      _notify();
    }
  }

  void _onProcessingState(ProcessingState state) {
    if (state == ProcessingState.completed && !_isLoading) {
      final index = _currentIndex;
      if (index != -1 && index + 1 < _queue.length) {
        unawaited(next());
        return;
      }
    }
    _notify();
  }

  void _notify() {
    if (!_isDisposed) notifyListeners();
  }

  @override
  void dispose() {
    _isDisposed = true;
    for (final subscription in _subscriptions) {
      subscription.cancel();
    }
    _player.dispose();
    super.dispose();
  }
}
