# TahtX

A Flutter tablet app that lets students with low vision watch a classroom whiteboard live from their seat via an IP camera. The video stream can be cropped to the board area, zoomed, color-filtered, and sharpened with a GPU shader for maximum readability.

Targets **Android tablets** and **iPads** in landscape only.

---

## Features

- **ONVIF auto-discovery** — connects to most ONVIF-compatible IP cameras with IP, port, username, and password.
- **Manual RTSP fallback** — paste any `rtsp://` URL when ONVIF is unavailable.
- **Low-latency playback** — `media_kit` (libmpv) tuned for live RTSP with TCP transport, no buffering, hardware acceleration.
- **Pinch-to-zoom & pan** — focal-point preserving zoom up to 10×, double-tap to toggle 1× ↔ 3×.
- **Perspective crop** — drag four corners to mark the whiteboard region; cropped via mpv `vf` filter.
- **Image filters** — contrast, brightness, sharpness, hue, inversion.
- **Color themes** — 12 high-contrast accessibility palettes (yellow-on-black, green-on-black, sepia, etc.) implemented as `ColorFilter.matrix`.
- **Whiteboard mode** — custom GLSL fragment shader that binarizes the image around an adjustable luminance threshold for crisp handwriting.
- **UI scaling** — four global scale factors (small / medium / large / extra-large) that resize every text, icon, and control.
- **Persisted settings** — all preferences stored locally with `shared_preferences`.

---

## Requirements

| Tool         | Version                          |
|--------------|----------------------------------|
| Flutter SDK  | `^3.10.8` (Dart 3.10+)           |
| Xcode        | 15+ (for iOS / iPad builds)      |
| Android SDK  | min API 21 (Android 5.0+)        |
| iOS target   | 12.0+                            |

Make sure `flutter doctor` reports no errors for your target platform before building.

---

## Installation

### 1. Clone and install dependencies

```bash
git clone <your-repo-url> tahtx
cd tahtx
flutter pub get
```

### 2. Generate launcher icons (only needed if `assets/icon.png` changed)

```bash
dart run flutter_launcher_icons
```

### 3. Run on a connected device

```bash
flutter devices              # list attached devices/emulators
flutter run -d <device_id>
```

For tablet-sized previews when no physical device is available, use any landscape-capable Android emulator (e.g. *Pixel Tablet*) or iPad simulator.

---

## Building Release Artifacts

### Android (APK / AAB)

```bash
# Universal APK
flutter build apk --release

# Play Store bundle
flutter build appbundle --release
```

Outputs land in `build/app/outputs/`. Sign with your own keystore before publishing — the project ships with debug signing only.

### iOS (iPad)

```bash
flutter build ipa --release
```

Then open `build/ios/archive/Runner.xcarchive` in Xcode → *Distribute App* to upload to App Store Connect or export an ad-hoc IPA. A valid Apple Developer account and provisioning profile are required.

---

## Configuration

### In-app camera setup
Open **Settings → Camera** and fill in:

- **IP Address** — e.g. `192.168.1.100`
- **Port** — usually `80` (ONVIF) or `8000` for some vendors
- **Username / Password** — ONVIF account credentials
- **Manual RTSP URL** — *optional*; if filled, ONVIF discovery is skipped and this URL is used directly

The app probes several common ONVIF service paths (`/onvif/device_service`, `/onvif/devices`, `/onvif/service`, `/onvif`). If discovery fails, fall back to a manual RTSP URL — common patterns are listed in the error message.

### Network permissions

- **Android:** `INTERNET` and `ACCESS_NETWORK_STATE` are declared in `android/app/src/main/AndroidManifest.xml`. `usesCleartextTraffic="true"` is enabled so HTTP-only local cameras work.
- **iOS:** `NSAppTransportSecurity → NSAllowsArbitraryLoads` is `true` in `ios/Runner/Info.plist` for the same reason.

Both apps lock to landscape (`landscapeLeft` / `landscapeRight`) and run in immersive sticky mode for fullscreen viewing.

---

## Project Structure

```
lib/
├── main.dart                 # App bootstrap, MultiProvider setup
├── models/                   # Plain data classes (settings, filters, crop region)
├── providers/                # ChangeNotifier ViewModels (camera, settings)
├── services/                 # ONVIF SOAP client, SharedPreferences wrapper
├── screens/                  # HomeScreen, SettingsScreen
└── widgets/                  # VideoViewer, ImageFilterControls, CropSelector
shaders/
└── whiteboard.frag           # GLSL fragment shader for whiteboard mode
assets/
├── icon.png                  # Launcher icon source (square)
└── icon_foreground.png       # Adaptive-icon foreground (Android)
```

---

## Troubleshooting

| Symptom                                    | Likely cause                                                                 |
|--------------------------------------------|------------------------------------------------------------------------------|
| `ONVIF servisi bulunamadı`                 | Camera doesn't expose ONVIF on the tried paths. Use **Manual RTSP URL**.     |
| Connects but black screen                  | Codec or transport issue. Confirm RTSP URL works in VLC first.               |
| `Stream URI bulunamadı`                    | Camera answered ONVIF but with an unexpected schema. Switch to manual RTSP.  |
| Authentication errors                      | Wrong username/password, or the account lacks ONVIF media permissions.       |
| Letterboxed UI on a foldable / split-view  | The app currently locks orientation; large form factors aren't optimized.    |

---

## Tech Stack

- **Flutter** + **Dart** (Material 3, dark theme)
- **provider** for state management
- **media_kit** (libmpv-based) for low-latency RTSP playback
- **http** + **xml** + **crypto** for the hand-rolled ONVIF SOAP client (WS-Security `PasswordDigest`)
- **shared_preferences** for local persistence
- **flutter_launcher_icons** for icon generation

---

## License

Proprietary — all rights reserved unless a `LICENSE` file is added.
