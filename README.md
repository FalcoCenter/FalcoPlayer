# FALCO PLAYER

**Your Music. Your Control.**

A premium offline music player for **Android and iOS**, built with Flutter and the Falco Center black-and-gold identity.

FALCO PLAYER is designed around a simple idea: your local music should be easy to find, organize, and play — without requiring an internet connection or an account.

## Project status

This repository is an actively developed starter application. Some player features are implemented in the shared Flutter source, while device-specific behavior still requires platform setup and testing on real devices.

### Available in the current source

- Select multiple local audio files manually.
- Create an in-memory playback queue.
- Play, pause, seek, skip forward, and return to the previous track.
- Shuffle and repeat playback modes.
- Audio service integration for background playback and media-session controls.
- Dark interface with the Falco Center gold accent.

### Library scanning and folder browsing

The app source now includes an initial device-library scanning flow:

- Request permission to access audio media.
- Scan the device audio index and build a unified song list.
- Switch between **Songs** and **Folders** views.
- Browse folders and subfolders containing audio files.
- Show the number of audio tracks contained in a folder.
- Refresh the library with a rescan action.
- Keep manual file selection available as an alternative.

**Platform note:** Android and iOS expose local media differently. Android scanning depends on the media index and the permissions granted by the user. iOS does not allow unrestricted scanning of the device file system; access is limited to the media and files the user or operating system makes available to the app. The scanning flow and folder paths must therefore be verified and adapted separately for each platform. Do not assume that every folder or every audio file will be visible on both systems.

## Planned features

- Read embedded audio tags and display album artwork.
- Save playlists and recently played history between sessions.
- Equalizer and sleep timer.
- Arabic and English localization.
- Improved library organization, search, and sorting.
- Compatibility testing for common audio formats on physical Android and iOS devices.

## Technology

- **Flutter / Dart** — shared application UI and logic.
- **just_audio** — audio playback.
- **audio_service** — background playback and media-session integration.
- **file_picker** — manual selection of local audio files.
- **media_manager** — initial device audio-library scanning integration.

Actual codec support depends on the operating system, device decoders, and plugin implementation. DRM-protected content is outside the scope of this local-file player.

## Repository structure

```text
lib/
  main.dart          # App interface, library views, file selection, player controls
  audio_handler.dart # Playback service and media-session integration
pubspec.yaml         # Flutter dependencies and project configuration
.github/
  workflows/
    flutter.yml      # Manually triggered validation/build workflow
```

## Set up the Flutter project

The repository currently focuses on the shared Flutter application source. If the native platform folders are not present in your checkout, generate them with the Flutter SDK:

```bash
flutter create --platforms=android,ios --org com.falcocenter .
flutter pub get
flutter run
```

Run the commands from the repository root using a compatible Flutter SDK. Native Android and iOS configuration may still be needed for media permissions, background audio, and platform-specific library access.

## Validation and release

The GitHub Actions workflow is configured for **manual execution**. It is not intended to build APKs or iOS artifacts on every source update. Final Android and iOS builds are deliberately deferred until the shared features are complete and the test version has been reviewed.

Before release, verify at minimum:

1. Permission prompts and denied-permission behavior.
2. Library scan results and folder navigation on Android.
3. The permitted media/file access experience on iOS.
4. Playback, seeking, queue behavior, and background controls.
5. Common audio formats on physical devices.
6. Behavior with large libraries, removable storage where supported, and inaccessible files.

## Main source files

- `lib/main.dart` — application interface, library scanning and browsing, manual file selection, and player controls.
- `lib/audio_handler.dart` — audio playback service, queue, and media-session integration.
- `pubspec.yaml` — Flutter dependencies and project configuration.
- `.github/workflows/flutter.yml` — manually triggered CI workflow.

---

**FALCO PLAYER**  
*Your Music. Your Control.*  
Built with the Falco Center identity.
