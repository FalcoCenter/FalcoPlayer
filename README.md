# FALCO PLAYER

**Your Music. Your Control.**

A premium offline music player for Android and iOS, built with Flutter and the Falco Center black-and-gold identity.

## Implemented in the starter build

- Pick multiple audio files from the device.
- Build an in-memory playback queue.
- Play, pause, seek, next, and previous.
- Shuffle and repeat modes.
- Background audio service integration and media notification controls.
- Premium dark interface with gold accents.

## Planned next

- Read and display embedded tags and album artwork.
- Persistent playlists and recently played history.
- Equalizer and sleep timer.
- Arabic and English localization.
- Device-level library scanning and folder browsing.
- Real-device compatibility testing for common audio formats.

## Platform project setup

This repository currently contains the shared Flutter application source. Generate the native Android and iOS project folders with the Flutter SDK:

```bash
flutter create --platforms=android,ios --org com.falcocenter .
flutter pub get
flutter run
```

The GitHub Actions workflow performs platform generation, dependency installation, static analysis, and Android/iOS simulator builds.

## Important

Audio format support depends on the operating system's available decoders and the underlying audio plugins. The supported formats and background behavior must be verified on physical Android and iOS devices before release. DRM-protected content is not part of this offline local-file player.

## Main source files

- `lib/main.dart` — app interface, file selection, and player controls.
- `lib/audio_handler.dart` — audio playback service and media-session integration.
- `pubspec.yaml` — Flutter dependencies.
