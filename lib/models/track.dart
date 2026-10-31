
class Track {
  final int id;
  final String title;
  final String artistName;
  final String genre;
  final String album;
  final String coverImageUrl;
  final int duration;
  final String status;
  final int playCount;
  final int likeCount;

  Track({
    required this.id,
    required this.title,
    required this.artistName,
    required this.genre,
    required this.album,
    required this.coverImageUrl,
    required this.duration,
    required this.status,
    required this.playCount,
    required this.likeCount,
  });

  factory Track.fromJson(Map<String, dynamic> json) {
    return Track(
      id: json['id'] as int,
      title: json['title']?.toString() ?? '',
      artistName: json['artist_name']?.toString() ?? '',
      genre: json['genre']?.toString() ?? '',
      album: json['album']?.toString() ?? '',
      coverImageUrl: json['cover_image_url']?.toString() ?? '',
      duration: (json['duration'] as num?)?.toInt() ?? 0,
      status: json['status']?.toString() ?? '',
      playCount: (json['play_count'] as num?)?.toInt() ?? 0,
      likeCount: (json['like_count'] as num?)?.toInt() ?? 0,
    );
  }

  String get formattedDuration {
    final minutes = duration ~/ 60;
    final seconds = duration % 60;

    return '$minutes:${seconds.toString().padLeft(2, '0')}';
  }
}
