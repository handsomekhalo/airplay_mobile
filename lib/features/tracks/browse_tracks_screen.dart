
import 'package:flutter/material.dart';

import '../../models/track.dart';
import 'tracks_api.dart';
import '../auth/auth_storage.dart';
import '../player/playback_api.dart';
import 'package:just_audio/just_audio.dart';

class BrowseTracksScreen extends StatefulWidget {
  const BrowseTracksScreen({super.key});

  @override
  State<BrowseTracksScreen> createState() =>
      _BrowseTracksScreenState();
}


class _BrowseTracksScreenState extends State<BrowseTracksScreen> {
  
  List<Track> tracks = [];
  bool isLoading = true;
  String? error;
  int? playingTrackId;
  final AudioPlayer _player = AudioPlayer();



  
  

  @override
  void initState() {
    super.initState();
    loadTracks();
  }

Future<void> playTrack(Track track) async {
  try {
    final token = await AuthStorage.getToken();

    if (token == null) {
      throw Exception('Please log in to play music.');
    }

    if (playingTrackId == track.id && _player.playing) {
      await _player.pause();
      setState(() {});
      return;
    }

    if (playingTrackId == track.id && !_player.playing) {
      await _player.play();
      setState(() {});
      return;
    }

    final playUrl = await PlaybackApi.getPlayUrl(
      trackId: track.id,
      authToken: token,
    );

    await _player.setUrl(playUrl);

    setState(() {
      playingTrackId = track.id;
    });

    // Don't await: playback can continue until paused or completed.
    _player.play();
  } catch (e) {
    debugPrint('Playback failed: $e');

    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Unable to play this track.'),
      ),
    );
  }
}
  Future<void> loadTracks() async {
    setState(() {
      isLoading = true;
      error = null;
    });

    try {
      final response = await TracksApi.getAllTracks();

      final rawTracks = response['data'] as List<dynamic>;

      final loadedTracks = rawTracks
          .map(
            (item) => Track.fromJson(
              Map<String, dynamic>.from(item as Map),
            ),
          )
          .where((track) => track.status == 'ready')
          .toList();

      if (!mounted) return;

      setState(() {
        tracks = loadedTracks;
        isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        error = e.toString();
        isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0A0A0A),
      appBar: AppBar(
        backgroundColor: const Color(0xFF111111),
        title: const Text(
          'AirPlay Africa',
          style: TextStyle(
            color: Color(0xFFFF6B35),
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      body: isLoading
          ? const Center(
              child: CircularProgressIndicator(
                color: Color(0xFFFF6B35),
              ),
            )
          : error != null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'Failed to load tracks:\n$error',
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 16),
                        ElevatedButton(
                          onPressed: loadTracks,
                          child: const Text('Retry'),
                        ),
                      ],
                    ),
                  ),
                )
              : tracks.isEmpty
                  ? const Center(
                      child: Text('No tracks available yet.'),
                    )
                  : RefreshIndicator(
                      onRefresh: loadTracks,
                      child: ListView.builder(
                        padding: const EdgeInsets.all(12),
                        itemCount: tracks.length,
                        itemBuilder: (context, index) {
                          final track = tracks[index];

                          return Card(
                            color: const Color(0xFF1A1A1A),
                            margin: const EdgeInsets.only(bottom: 10),
                            child: ListTile(
                              leading: track.coverImageUrl.isNotEmpty
                                  ? ClipRRect(
                                      borderRadius:
                                          BorderRadius.circular(8),
                                      child: Image.network(
                                        track.coverImageUrl,
                                        width: 52,
                                        height: 52,
                                        fit: BoxFit.cover,
                                        errorBuilder:
                                            (context, error, stackTrace) =>
                                                const Icon(
                                          Icons.music_note,
                                          color: Color(0xFFFF6B35),
                                        ),
                                      ),
                                    )
                                  : const Icon(
                                      Icons.music_note,
                                      color: Color(0xFFFF6B35),
                                      size: 36,
                                    ),
                              title: Text(
                                track.title,
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              subtitle: Text(
                                '${track.artistName} • ${track.formattedDuration}',
                                style: const TextStyle(
                                  color: Colors.grey,
                                ),
                              ),
                              trailing: IconButton(
  onPressed: () => playTrack(track),
  icon: Icon(
    playingTrackId == track.id && _player.playing
        ? Icons.pause_circle_filled
        : Icons.play_circle_fill,
    color: const Color(0xFFFF6B35),
    size: 32,
  ),
),
                             
                            ),
                          );
                        },
                      ),
                    ),
    );
  }
}
