# FALCO PLAYER V2

A clean Flutter rebuild of FALCO PLAYER.

## Current phase
- Fresh Flutter application structure.
- Black-and-gold visual foundation.
- Web build verification through GitHub Actions.
- No audio engine or legacy application code is included yet.

## Visual assets
The three original user-provided images will be added as local assets after they are supplied as downloadable image files:
1. Full player-screen reference.
2. Clean royal falcon artwork.
3. Standalone FALCO PLAYER logo.

No substitute or generated artwork is used.

## Build
```bash
flutter pub get
flutter build web --release
```

The workflow builds the web app and uploads the build artifact. It does not publish to GitHub Pages automatically; deployment follows visual review and approval.
