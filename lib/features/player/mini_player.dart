import 'package:flutter/material.dart';

import 'player_controller.dart';

/// Bar at the bottom of a screen. Reads and drives the shared PlayerController.
class MiniPlayer extends StatefulWidget {
  const MiniPlayer({super.key, required this.player});

  final PlayerController player;

  @override
  State<MiniPlayer> createState() => _MiniPlayerState();
}

class _MiniPlayerState extends State<MiniPlayer> {
  static const _orange = Color(0xFFFF6B35);

  // Set while the user drags, so playback doesn't pull the thumb back.
  double? _dragValue;

  String _format(Duration d) =>
      '${d.inMinutes}:${(d.inSeconds % 60).toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    final player = widget.player;

    return ListenableBuilder(
      listenable: player,
      builder: (context, _) {
        final track = player.currentTrack;
        if (track == null) return const SizedBox.shrink();

        return Material(
          color: const Color(0xFF111111),
          child: SafeArea(
            top: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _buildProgress(),
                ListTile(
                  leading: track.coverImageUrl.isNotEmpty
                      ? Image.network(
                          track.coverImageUrl,
                          width: 44,
                          height: 44,
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stackTrace) =>
                              const Icon(Icons.music_note, color: _orange),
                        )
                      : const Icon(Icons.music_note, color: _orange),
                  title: Text(
                    track.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  subtitle: Text(
                    track.artistName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        onPressed: player.previous,
                        icon: const Icon(Icons.skip_previous),
                      ),
                      if (player.isLoading)
                        const SizedBox.square(
                          dimension: 32,
                          child: CircularProgressIndicator(color: _orange),
                        )
                      else
                        IconButton(
                          onPressed: () => player.toggle(track),
                          icon: Icon(
                            player.isPlaying ? Icons.pause : Icons.play_arrow,
                            color: _orange,
                            size: 32,
                          ),
                        ),
                      IconButton(
                        onPressed: player.hasNext ? player.next : null,
                        icon: const Icon(Icons.skip_next),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildProgress() {
    final player = widget.player;

    return StreamBuilder<Duration>(
      stream: player.positionStream,
      builder: (context, snapshot) {
        final total = player.isLoading
            ? Duration(seconds: player.currentTrack?.duration ?? 0)
            : player.duration;
        final max = total.inMilliseconds.toDouble();
        final current = player.isLoading
            ? 0.0
            : (snapshot.data ?? player.position).inMilliseconds.toDouble();
        final value = (_dragValue ?? current).clamp(0.0, max);

        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Row(
            children: [
              Text(_format(Duration(milliseconds: value.toInt()))),
              Expanded(
                child: Slider(
                  max: max,
                  value: value,
                  activeColor: _orange,
                  onChanged: max == 0 || player.isLoading
                      ? null
                      : (v) => setState(() => _dragValue = v),
                  onChangeEnd: (v) async {
                    await player.seek(Duration(milliseconds: v.toInt()));
                    if (mounted) setState(() => _dragValue = null);
                  },
                ),
              ),
              Text(_format(total)),
            ],
          ),
        );
      },
    );
  }
}
