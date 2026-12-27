import 'package:audio_service/audio_service.dart';

import 'player_controller.dart';

/// Bridges Android's notification, lock screen and headset buttons
/// to the PlayerController. It holds no playback state of its own.
class AirPlayAudioHandler extends BaseAudioHandler with SeekHandler {
  AirPlayAudioHandler(this._player) {
    _player.addListener(_publish);
  }

  final PlayerController _player;

  void _publish() {
    final track = _player.currentTrack;

    if (track == null) {
      mediaItem.add(null);
      playbackState.add(PlaybackState());
      return;
    }

    mediaItem.add(
      MediaItem(
        id: '${track.id}',
        title: track.title,
        artist: track.artistName,
        album: track.album,
        duration: _player.isLoading
            ? Duration(seconds: track.duration)
            : _player.duration,
        artUri: track.coverImageUrl.isEmpty
            ? null
            : Uri.tryParse(track.coverImageUrl),
      ),
    );

    // Stay "playing" while the next track loads, so Android doesn't
    // stop the service between songs.
    final playing = _player.isLoading ? _player.wantsPlay : _player.isPlaying;

    playbackState.add(
      PlaybackState(
        controls: [
          MediaControl.skipToPrevious,
          playing ? MediaControl.pause : MediaControl.play,
          MediaControl.skipToNext,
        ],
        androidCompactActionIndices: const [0, 1, 2],
        systemActions: const {MediaAction.seek},
        processingState: _player.errorMessage != null
            ? AudioProcessingState.error
            : _player.isLoading || _player.isBuffering
                ? AudioProcessingState.buffering
                : AudioProcessingState.ready,
        playing: playing,
        updatePosition: _player.isLoading ? Duration.zero : _player.position,
      ),
    );
  }

  @override
  Future<void> play() => _player.play();

  @override
  Future<void> pause() => _player.pause();

  @override
  Future<void> seek(Duration position) => _player.seek(position);

  @override
  Future<void> skipToNext() => _player.next();

  @override
  Future<void> skipToPrevious() => _player.previous();

  @override
  Future<void> stop() async {
    await _player.reset();
    await super.stop();
  }

  /// App swiped away: keep playing music, but don't linger if paused.
  @override
  Future<void> onTaskRemoved() async {
    if (!_player.isPlaying) await stop();
  }
}
