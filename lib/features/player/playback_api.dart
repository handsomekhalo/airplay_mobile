
import 'package:dio/dio.dart';

import '../../core/api_client.dart';

class PlaybackApi {
  static Future<String> getPlayUrl({
    required int trackId,
    required String authToken,
  }) async {
    final response = await ApiClient.dio.get(
      '/media_streaming_management_api/get_play_token_api/$trackId/',
      options: Options(
        headers: {
          'Authorization': 'Token $authToken',
        },
      ),
    );

    final playUrl = response.data['play_url'] as String;

    return Uri.parse(ApiClient.baseUrl)
        .resolve(playUrl)
        .toString();
  }
}


// import '../../core/api_client.dart';
// import 'package:dio/dio.dart';

// class PlaybackApi {
//   static Future<String> getPlayUrl({
//     required int trackId,
//     required String authToken,
//   }) async {
//     final response = await ApiClient.dio.get(
//       '/media_streaming_management_api/get_play_token_api/$trackId/',
//       options: Options(
//         headers: {
//           'Authorization': 'Token $authToken',
//         },
//       ),
//     );

//     final playUrl = response.data['play_url'] as String;

//     return Uri.parse(ApiClient.baseUrl)
//         .resolve(playUrl)
//         .toString();
//   }
// }
