# FALCO PLAYER V2

A clean, Android-first Flutter rebuild of FALCO PLAYER.

## Project direction
- Target platform: **Android APK**.
- No website or web deployment is part of this project.
- Fresh Flutter application foundation with the black-and-gold FALCO identity.
- Android release APK is built and uploaded by GitHub Actions.

## Visual assets
The three original user-provided images are the approved assets:
1. Full player-screen reference.
2. Royal falcon artwork.
3. Standalone FALCO PLAYER logo.

They must be added as original local assets; do not substitute generated or searched artwork.

## Android build
```bash
flutter create --platforms=android --org com.falcocenter .
flutter pub get
flutter build apk --release
```

GitHub Actions builds `app-release.apk` with release code/resource shrinking and stores it as a workflow artifact for testing. The workflow creates the required ProGuard rules file during the Android project setup. No web deployment is configured.
