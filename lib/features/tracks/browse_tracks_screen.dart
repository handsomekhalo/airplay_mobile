
import 'package:flutter/material.dart';

import '../../models/track.dart';
import '../auth/logout.dart';
import 'tracks_api.dart';
import '../player/mini_player.dart';
import '../player/player_controller.dart';

class BrowseTracksScreen extends StatefulWidget {
  const BrowseTracksScreen({super.key, required this.player});

  final PlayerController player;

  @override
  State<BrowseTracksScreen> createState() =>
      _BrowseTracksScreenState();
}


class _BrowseTracksScreenState extends State<BrowseTracksScreen> {
  
  List<Track> tracks = [];
  bool isLoading = true;
  String? error;

  @override
  void initState() {
    super.initState();
    widget.player.addListener(showPlayerError);
    loadTracks();
  }

  @override
  void dispose() {
    // Remove the listener only. The app owns and disposes the player.
    widget.player.removeListener(showPlayerError);
    super.dispose();
  }

  String? shownError;
  bool isLoggingOut = false;

  Future<void> signOut() async {
    isLoggingOut = true;
    final expired = widget.player.sessionExpired;
    await logout(context, widget.player, sessionExpired: expired);
  }

  void showPlayerError() {
    if (widget.player.sessionExpired) {
      if (mounted && !isLoggingOut) signOut();
      return;
    }

    final message = widget.player.errorMessage;
    if (message != null && message != shownError && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message)),
      );
    }
    shownError = message;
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

      widget.player.setQueue(loadedTracks);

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
      bottomNavigationBar: MiniPlayer(player: widget.player),
      appBar: AppBar(
        backgroundColor: const Color(0xFF111111),
        title: const Text(
          'AirPlay Africa',
          style: TextStyle(
            color: Color(0xFFFF6B35),
            fontWeight: FontWeight.bold,
          ),
        ),
        actions: [
          IconButton(
            tooltip: 'Log out',
            icon: const Icon(Icons.logout),
            onPressed: signOut,
          ),
        ],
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
                              trailing: ListenableBuilder(
                                listenable: widget.player,
                                builder: (context, _) {
                                  final isCurrent =
                                      widget.player.currentTrack?.id == track.id;

                                  if (isCurrent && widget.player.isLoading) {
                                    return const SizedBox.square(
                                      dimension: 32,
                                      child: CircularProgressIndicator(
                                        color: Color(0xFFFF6B35),
                                      ),
                                    );
                                  }

                                  return IconButton(
                                    onPressed: () => widget.player.toggle(track),
                                    icon: Icon(
                                      isCurrent && widget.player.isPlaying
                                          ? Icons.pause_circle_filled
                                          : Icons.play_circle_fill,
                                      color: const Color(0xFFFF6B35),
                                      size: 32,
                                    ),
                                  );
                                },
                              ),
                             
                            ),
                          );
                        },
                      ),
                    ),
    );
  }
}
