import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart';

import '../../models/track.dart';
import '../auth/auth_storage.dart';
import 'playback_api.dart';
import 'stream_tracker.dart';

/// Owns the only AudioPlayer in the app. Screens listen to it and call it.
class PlayerController extends ChangeNotifier {
  PlayerController() {
    _subscriptions = [
      _player.playingStream.listen((_) => _notify()),
      _player.processingStateStream.listen(_onProcessingState),
      _player.errorStream.listen((error) => unawaited(_recover(error))),
      _player.positionStream.listen((position) {
        if (!_isLoading && _isHealthy) _lastPosition = position;
      }),
    ];
  }

  final AudioPlayer _player = AudioPlayer();
  late final StreamTracker _tracker = StreamTracker(_player);
  late final List<StreamSubscription<dynamic>> _subscriptions;

  List<Track> _queue = [];
  Track? _currentTrack;
  bool _isLoading = false;
  bool _isDisposed = false;
  String? _errorMessage;
  bool _sessionExpired = false;

  // Used to restore playback after the signed URL expires.
  Duration _lastPosition = Duration.zero;
  bool _wantsPlay = false;
  DateTime? _lastRecovery;

  // Goes up on every new selection, so a slow older request can't win.
  int _requestId = 0;

  Track? get currentTrack => _currentTrack;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  bool get wantsPlay => _wantsPlay;
  bool get isBuffering =>
      _player.processingState == ProcessingState.buffering;
  bool get sessionExpired => _sessionExpired;
  bool get isPlaying =>
      _player.playing && _player.processingState != ProcessingState.completed;

  bool get hasNext =>
      _currentIndex != -1 && _currentIndex + 1 < _queue.length;

  Stream<Duration> get positionStream => _player.positionStream;
  Duration get position => _player.position;
  Duration get duration =>
      _player.duration ?? Duration(seconds: _currentTrack?.duration ?? 0);

  bool get _isHealthy =>
      _player.processingState == ProcessingState.ready ||
      _player.processingState == ProcessingState.buffering;

  Future<void> seek(Duration target) async {
    if (_currentTrack == null || _isLoading) return;
    _lastPosition = target;
    await _player.seek(target);
    _notify();
  }

  /// Stops playback and forgets everything. Used on logout.
  Future<void> reset() async {
    _requestId++; // Cancels any load still in flight.
    _tracker.finish();
    _queue = [];
    _currentTrack = null;
    _isLoading = false;
    _errorMessage = null;
    _sessionExpired = false;
    _wantsPlay = false;
    _lastPosition = Duration.zero;
    _lastRecovery = null;
    _notify();
    await _player.stop();
  }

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
      _wantsPlay = false;
      await _player.pause();
    } else {
      _wantsPlay = true;
      if (_player.processingState == ProcessingState.completed) {
        // A replay counts as a new play.
        final token = await AuthStorage.getToken();
        if (token != null) {
          _tracker.start(trackId: track.id, authToken: token);
        }
        await _player.seek(Duration.zero);
      }
      unawaited(_player.play());
    }
  }

  Future<void> play() async {
    final track = _currentTrack;
    if (track == null) return;

    if (_isLoading) {
      _wantsPlay = true;
      _notify();
    } else if (!isPlaying || _errorMessage != null) {
      await toggle(track);
    }
  }

  Future<void> pause() async {
    // Also covers a pause pressed while the track is still loading.
    _wantsPlay = false;
    await _player.pause();
    _notify();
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

  /// A playback error mid-track usually means the signed URL expired,
  /// so get a fresh one and carry on from the same position.
  Future<void> _recover(PlayerException error) async {
    final track = _currentTrack;
    if (track == null || _isLoading || _errorMessage != null) return;

    debugPrint('Player error: ${error.code} ${error.message}');

    // A second failure straight after a retry is not an expired URL.
    final now = DateTime.now();
    final last = _lastRecovery;
    if (last != null && now.difference(last) < const Duration(seconds: 10)) {
      _errorMessage = 'Unable to play this track.';
      _notify();
      return;
    }
    _lastRecovery = now;

    await _load(
      track,
      startAt: _lastPosition,
      autoPlay: _wantsPlay,
      isRecovery: true,
    );
  }

  Future<void> _load(
    Track track, {
    Duration startAt = Duration.zero,
    bool autoPlay = true,
    bool isRecovery = false,
  }) async {
    final requestId = ++_requestId;
    // Recovering from an expired URL is the same play, not a new one.
    if (!isRecovery) _tracker.finish();

    _currentTrack = track;
    _lastPosition = startAt;
    _wantsPlay = autoPlay;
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

      await _player.setUrl(url, initialPosition: startAt);
      if (requestId != _requestId || _isDisposed) return;

      _isLoading = false;
      if (!isRecovery) _tracker.start(trackId: track.id, authToken: token);
      // Not awaited: play() only completes when playback stops.
      if (_wantsPlay) unawaited(_player.play());
      _notify();
    } catch (e) {
      if (requestId != _requestId || _isDisposed) return;

      debugPrint('Playback failed: $e');
      _isLoading = false;
      // 401 means the server no longer accepts our token.
      if (e is DioException && e.response?.statusCode == 401) {
        _sessionExpired = true;
      }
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
      _tracker.finish();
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
    _tracker.dispose();
    _player.dispose();
    super.dispose();
  }
}
