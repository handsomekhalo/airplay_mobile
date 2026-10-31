
import '../../core/api_client.dart';

class TracksApi {
  static Future<dynamic> getAllTracks({
    String? genre,
    String? mood,
    String? artist,
  }) async {
    final params = <String, dynamic>{};

    if (genre != null && genre.isNotEmpty) {
      params['genre'] = genre;
    }

    if (mood != null && mood.isNotEmpty) {
      params['mood'] = mood;
    }

    if (artist != null && artist.isNotEmpty) {
      params['artist'] = artist;
    }

    final response = await ApiClient.dio.get(
      '/media_streaming_management/retrieve_all_tracks/',
      queryParameters: params,
    );

    return response.data;
  }
}
