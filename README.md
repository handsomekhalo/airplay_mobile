# airplay_mobile
# AIRPLAY AFRICA — FLUTTER ANDROID MVP
## Development Handover & Technical Context
**Last development context:** 3 November 2026  
**Project:** AirPlay Africa  
**Objective:** Build a native Android listener application using Flutter, reusing the existing Django REST Framework backend.

---

# 1. PROJECT OVERVIEW

AirPlay Africa is an African independent music streaming platform.

The existing web platform is built with:
- Backend: Django and Django REST Framework
- Database: PostgreSQL
- Frontend: Next.js
- File storage: Backblaze B2
- Payments: Paystack
- Authentication: Django REST Framework Token Authentication

The new Android application is being developed using:
- Flutter
- Dart
- Dio for HTTP requests
- just_audio for audio playback
- flutter_secure_storage for authentication token storage

The strategy is to reuse the existing Django backend rather than build a separate mobile backend.

The initial mobile MVP is listener-first. We are not trying to replicate the entire web platform immediately.

# 2. DEVELOPMENT ENVIRONMENT

Operating system: Windows

IDE: VS Code

Android development:
- Android Studio SDK installed.
- Android SDK Platform 35 installed.
- CMake 3.22.1 installed.
- Android phone: ART L29.
- ADB device ID: `D8PNW20728002847`.

Flutter project location:

`C:\Users\User\Desktop\airplay_mobile`

Django backend runs locally and is exposed through ngrok.

Example command:

```powershell
ngrok http 8000
```

Flutter launch command:

```powershell
flutter run -d D8PNW20728002847 --dart-define=API_BASE_URL=https://YOUR-CURRENT-NGROK-DOMAIN
```

IMPORTANT:
- The ngrok URL changes when a new tunnel is created.
- Replace the example domain with the current ngrok URL.
- Do not hardcode temporary ngrok URLs in the source code.

# 3. DJANGO URL STRUCTURE

The main Django `urlpatterns` are:

```python
urlpatterns = [
    path('admin/', admin.site.urls),
    path('', views.login_view),

    path('system_management/', include('system_management.urls')),
    path('system_management_api/', include('system_management.api.urls')),

    path('media_streaming_management/', include('media_streaming_management.urls')),
    path('media_streaming_management_api/', include('media_streaming_management.api.urls')),

    path('dj_mix_management/', include('dj_mix_management.urls')),
    path('dj_mix_management_api/', include('dj_mix_management.api.urls')),
]
```

For Flutter, the mobile application generally uses the direct `_api/` routes.

Confirmed login route:

```text
/system_management_api/login_api/
```

Confirmed track retrieval route:

```text
/media_streaming_management/retrieve_all_tracks/
```

This existing web proxy reaches the Django API:

```text
/media_streaming_management_api/retrieve_all_tracks_api/
```

Playback token route:

```text
/media_streaming_management_api/get_play_token_api/<track_id>/
```

The signed playback endpoint is:

```text
/media_streaming_management_api/play_with_token_api/<token>/
```

# 4. AUTHENTICATION

The existing Django login view is:

```python
@api_view(["POST"])
@permission_classes([AllowAny])
def login_api(request):
    body = json.loads(request.body)

    email = body.get("email")
    password = body.get("password")

    if not email or not password:
        return Response(
            {"status": "error", "message": "Please provide both email and password"},
            status=400
        )

    user = authenticate(email=email, password=password)

    if not user:
        return Response(
            {"status": "error", "message": "Invalid credentials"},
            status=400
        )

    if not user.is_active:
        return Response(
            {"status": "error", "message": "User is inactive, please contact admin"},
            status=403
        )

    token, _ = Token.objects.get_or_create(user=user)

    user.last_login = datetime.now()
    user.save(update_fields=["last_login"])

    response_data = {
        "status": "success",
        "token": token.key,
        "user": UserModelSerializer(user).data
    }

    if user.is_artist:
        artist = Artist.objects.filter(user=user).first()

        response_data["artist"] = {
            "is_onboarded": artist.is_onboarded if artist else False,
            "onboarding_step": artist.onboarding_step if artist else 1
        }

    return Response(response_data, status=200)
```

The endpoint is publicly accessible through `AllowAny`, as expected for login.

It supports multiple account types, including listeners, artists, DJs and administrators.

Flutter implementation:

- `lib/features/auth/auth_api.dart`
- `lib/features/auth/auth_storage.dart`
- `lib/features/auth/login_screen.dart`

Authentication flow:

1. User enters email and password.
2. Flutter sends a POST request to `/system_management_api/login_api/`.
3. Django authenticates the user.
4. Django returns a DRF token.
5. Flutter stores the token using `flutter_secure_storage`.
6. Flutter navigates to `BrowseTracksScreen`.

Confirmed: Successfully logged into the Android application using an existing listener account.

# 5. FLUTTER PROJECT STRUCTURE

Current relevant structure:

```text
lib/
│
├── main.dart
│
├── core/
│   └── api_client.dart
│
├── models/
│   └── track.dart
│
└── features/
    │
    ├── auth/
    │   ├── auth_api.dart
    │   ├── auth_storage.dart
    │   └── login_screen.dart
    │
    ├── tracks/
    │   ├── tracks_api.dart
    │   └── browse_tracks_screen.dart
    │
    └── player/
        ├── playback_api.dart
        └── player_controller.dart  (NEW REFACTOR IN PROGRESS)
```

# 6. API CLIENT

`lib/core/api_client.dart`

```dart
import 'package:dio/dio.dart';

class ApiClient {
  static const String baseUrl = String.fromEnvironment('API_BASE_URL');

  static final Dio dio = Dio(
    BaseOptions(
      baseUrl: baseUrl,
      connectTimeout: const Duration(seconds: 15),
      receiveTimeout: const Duration(seconds: 30),
    ),
  );
}
```

# 7. TRACK RETRIEVAL

`lib/features/tracks/tracks_api.dart`

```dart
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
```

Confirmed:
- Flutter successfully retrieves real tracks from Django.
- The application filters tracks with `status == 'ready'`.
- Tracks display as cards with cover artwork, title, artist and duration.
- Pull-to-refresh and retry functionality are implemented.

# 8. TRACK MODEL

`lib/models/track.dart`

```dart
class Track {
  final int id;
  final String title;
  final String artistName;
  final String genre;
  final String album;
  final String coverImageUrl;
  final String status;

  final int duration;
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

  factory Track.fromJson(Map<String, dynamic> json) => Track(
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

  String get formattedDuration =>
      '${duration ~/ 60}:${(duration % 60).toString().padLeft(2, '0')}';
}
```

# 9. AUDIO PLAYBACK BACKEND

The Django backend already implements signed playback.

The token-generation endpoint:

- Requires authentication.
- Retrieves the requested track.
- Checks whether the authenticated user owns the track or the track is ready for listening.
- Checks that a stream URL exists.
- Generates a signed token using Django signing.
- Sets an expiry of five minutes.
- Returns a relative `play_url`.

Simplified backend logic:

```python
expires_at = now() + timedelta(minutes=5)

payload = {
    "track_id": track.id,
    "exp": expires_at.timestamp()
}

token = signing.dumps(
    payload,
    salt="airplay-track-stream"
)

return Response({
    "status": "success",
    "play_url": "/media_streaming_management_api/play_with_token_api/" + token + "/",
    "expires_at": expires_at.isoformat()
})
```

The streaming endpoint:

- Allows anonymous access using the signed playback token.
- Verifies the token and expiry.
- Retrieves audio from Backblaze B2.
- Streams using `StreamingHttpResponse`.
- Supports HTTP Range requests.

Flutter must never use the raw `stream_url` from the catalogue response.

It must request a signed playback URL.

# 10. FLUTTER PLAYBACK API

`lib/features/player/playback_api.dart`

The intended implementation:

```dart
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
```

# 11. CONFIRMED PLAYBACK FUNCTIONALITY

The application uses:

```powershell
flutter pub add just_audio
```

There was an earlier package confusion between `audioplayers` and `just_audio`.

The project should consistently use:

```dart
import 'package:just_audio/just_audio.dart';
```

Do not mix APIs from the two packages.

Confirmed working on the physical Android phone:

- AudioPlayer initialization.
- Retrieving a signed play URL.
- Streaming real music through Django and Backblaze.
- Playing songs.
- Pausing and resuming.
- Selecting another song while one is playing.
- Switching between three tested songs.

Automatic next-track playback was being implemented and tested.

The previous implementation used:

```dart
_player.playerStateStream.listen((state) {
  if (state.processingState == ProcessingState.completed) {
    playNextTrack();
  }
});
```

There were code-placement and brace errors during the implementation. These were corrected in a later version of `browse_tracks_screen.dart`.

The user subsequently confirmed that songs automatically switched, but the exact final implementation should be reverified before assuming the completion handling is production-ready.

# 12. CURRENT ARCHITECTURAL REFACTOR

We identified that `BrowseTracksScreen` currently owns:

- `AudioPlayer`
- Playback state
- Current track ID
- Player state subscription
- Track switching logic
- Next/previous logic

This is not ideal because playback should continue when the user navigates away from the catalogue.

The decision was to extract these responsibilities into:

`lib/features/player/player_controller.dart`

The controller is intended to extend:

```dart
class PlayerController extends ChangeNotifier
```

It should own:
- One `AudioPlayer`.
- Current track.
- Queue.
- Playback state.
- Play/pause.
- Next/previous.
- Automatic completion handling.
- AudioPlayer subscription and disposal.

The intended application architecture:

```text
AirPlayAfricaApp
       |
       | owns one PlayerController
       |
       +----------------------+
       |                      |
 LoginScreen             BrowseTracksScreen
                              |
                              |
                         MiniPlayer
                              |
                              |
                       PlayerController
                              |
                         AudioPlayer
                              |
                       Django API
                              |
                         Backblaze B2
```

The controller should be created once at the application level and shared across screens.

# 13. LATEST CODE PROVIDED FOR THE REFACTOR

The user shared their actual `login_screen.dart`.

Important existing implementation:

```dart
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}
```

On successful login, it currently navigates to:

```dart
Navigator.of(context).pushReplacement(
  MaterialPageRoute(
    builder: (_) => const BrowseTracksScreen(),
  ),
);
```

The user also shared `main.dart`:

```dart
import 'package:flutter/material.dart';

import 'features/tracks/browse_tracks_screen.dart';
import 'features/auth/login_screen.dart';

void main() {
  runApp(const AirPlayAfricaApp());
}

class AirPlayAfricaApp extends StatelessWidget {
  const AirPlayAfricaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'AirPlay Africa',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFFFF6B35),
          brightness: Brightness.dark,
        ),
      ),
      home: const LoginScreen(),
    );
  }
}
```

The proposed refactor changes:

1. `AirPlayAfricaApp` from StatelessWidget to StatefulWidget.
2. Create one `PlayerController` in its State.
3. Pass it into `LoginScreen`.
4. Pass the same controller to `BrowseTracksScreen` after login.
5. Remove the local AudioPlayer and playback methods from BrowseTracksScreen.
6. Use `ListenableBuilder` to update play/pause UI.
7. Set the controller queue after loading tracks.

IMPORTANT:
The previous assistant provided a proposed `player_controller.dart` implementation and detailed modifications, but the user has NOT yet confirmed that the refactor has been applied successfully.

Do not assume the code compiles. First establish the actual state of the files, ideally using MCP/available file tools if the user has connected their project or uploaded source files.

# 14. OUTSTANDING WORK

## Immediate priority: Finish and verify shared PlayerController

- Confirm `player_controller.dart` exists.
- Confirm imports and constructors are correct.
- Wire the controller through `main.dart` → `LoginScreen` → `BrowseTracksScreen`.
- Remove duplicate AudioPlayer ownership.
- Ensure the controller is disposed exactly once.
- Ensure navigation does not dispose the controller.
- Run `flutter analyze`.
- Test authentication and playback after refactoring.

## Next: Persistent mini-player

Create:

`lib/features/player/mini_player.dart`

Expected features:

- Current track artwork.
- Track title.
- Artist name.
- Play/pause.
- Previous/next.
- Playback progress.
- Expandable player screen eventually.

The mini-player should listen to the shared `PlayerController`, not create its own AudioPlayer.

## Playback improvements

- Playback progress.
- Seeking.
- Queue management.
- Previous/next navigation.
- Robust automatic next-track handling.
- Handle failed tracks and expired signed URLs.
- Avoid duplicate completion events.
- Handle buffering and network interruption.

## Background playback

- Android background audio.
- Lock-screen controls.
- Notification controls.
- Audio session management.
- Investigate `just_audio_background` or the appropriate current package integration.

## Authentication improvements

- Persistent login session on app restart.
- Logout.
- Handle expired or invalid authentication tokens.
- Role-based access: listener-first mobile interface.
- Do not assume every account returned by the shared login endpoint is a listener.

## Listener features

After playback infrastructure is stable:

- Stream tracking.
- Listener credits.
- Tipping artists.
- Likes/favourites.
- Search.
- Genre and mood filters.
- DJ mixes, potentially after the core music experience.

## Testing and release

- Test on physical Android devices.
- Test different network conditions.
- Test expired signed URLs.
- Test app backgrounding.
- Test playback interruption.
- Verify no duplicate stream events.
- Prepare an Android APK for a small listener testing group.

# 15. DEVELOPMENT PRINCIPLES

The user wants to understand Flutter rather than blindly copy code.

When helping:

1. Explain Flutter concepts by comparing them with React where useful.
2. Make targeted changes rather than rewriting working files unnecessarily.
3. Preserve the existing Django architecture.
4. Do not invent new backend endpoints when existing ones are sufficient.
5. Do not duplicate AudioPlayer instances.
6. Do not mix `audioplayers` and `just_audio`.
7. Explain which file owns each responsibility.
8. Request actual source files before proposing large refactors.
9. Run `flutter analyze` after structural changes.
10. Test each milestone before proceeding to the next.

The user prefers concise, practical, technically grounded explanations.

# 16. CURRENT MVP GOAL

The target is a listener-first Android MVP for a small group of testers.

The critical path is:

1. Stable login.
2. Browse real tracks.
3. Reliable signed audio streaming.
4. Persistent player.
5. Mini-player.
6. Playback progress and queue controls.
7. Background playback.
8. Stream tracking.
9. Basic listener experience and error handling.
10. APK testing.

Do not expand scope into artist dashboards, DJ management, or payment functionality before the listener experience is stable.

# 17. INSTRUCTIONS FOR THE NEXT CHAT

Continue from this exact project state.

First, establish whether the proposed shared `PlayerController` refactor has actually been applied. The user has requested to use MCP for testing, so investigate available connected tools and project access rather than assuming the local Windows folder is accessible.

If the project is available through MCP:
- Inspect the actual files.
- Read `main.dart`, `login_screen.dart`, `browse_tracks_screen.dart`, `player_controller.dart`, and `playback_api.dart`.
- Identify compile errors and inconsistent constructors/imports.
- Make minimal corrections.
- Run available analysis/tests.
- Report precisely what was inspected, changed and verified.

If the project is not accessible through MCP, explain that and request the relevant files or repository connection. Do not pretend to have run tests.

**Immediate next milestone: Finish the shared PlayerController refactor and then build the persistent mini-player.**