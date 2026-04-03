# NavFlow – Flutter Navigation App

A production-ready, Google Maps-inspired Flutter navigation app with Firebase Phone Auth, real-time routing, and a highly polished Material 3 + glassmorphism UI.

---

## 🚀 Quick Start – Before You Run

### 1. Google Maps API Key

1. Go to [Google Cloud Console](https://console.cloud.google.com/)
2. Create a new project (or select existing)
3. Enable these APIs:
   - **Maps SDK for Android**
   - **Maps SDK for iOS**
   - **Directions API**
   - **Places API**
   - **Geocoding API**
4. Create an API Key → restrict it to your app's package name `com.navapp.navigation_app`
5. Replace `YOUR_GOOGLE_MAPS_API_KEY` in:
   - `android/app/src/main/AndroidManifest.xml` (line with `com.google.android.geo.API_KEY`)
   - `lib/services/directions_service.dart` (line with `_apiKey`)
   - For iOS: `ios/Runner/AppDelegate.swift` → `GMSServices.provideAPIKey("YOUR_KEY")`

### 2. Firebase Setup

```bash
# Install Firebase CLI
npm install -g firebase-tools

# Login
firebase login

# Install FlutterFire CLI
dart pub global activate flutterfire_cli

# Configure Firebase (run from project root)
flutterfire configure
```

This generates `lib/firebase_options.dart`. Then update `lib/main.dart`:
```dart
// Replace:
await Firebase.initializeApp();
// With:
await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
// And add import: import 'firebase_options.dart';
```

3. In Firebase Console → Authentication → Sign-in method → Enable **Phone**
4. For Android: Add your SHA-1 fingerprint:
   ```bash
   cd android
   ./gradlew signingReport
   ```
   Copy the SHA-1 → Firebase Console → Project Settings → Your App → Add fingerprint

### 3. iOS Setup (extra steps)

In `ios/Runner/AppDelegate.swift`:
```swift
import GoogleMaps

@UIApplicationMain
@objc class AppDelegate: FlutterAppDelegate {
  override func application(...) -> Bool {
    GMSServices.provideAPIKey("YOUR_GOOGLE_MAPS_API_KEY")
    return super.application(...)
  }
}
```

In `ios/Runner/Info.plist`, add:
```xml
<key>NSLocationWhenInUseUsageDescription</key>
<string>NavFlow needs your location to show the map and provide navigation.</string>
<key>NSLocationAlwaysUsageDescription</key>
<string>NavFlow needs your location for background navigation.</string>
```

---

## 📦 Dependencies

| Package | Purpose |
|---|---|
| `google_maps_flutter` | Map widget |
| `geolocator` | GPS location |
| `geocoding` | Reverse geocoding |
| `flutter_polyline_points` | Route polylines |
| `firebase_core` + `firebase_auth` | Phone authentication |
| `flutter_riverpod` | State management |
| `go_router` | Navigation routing |
| `google_fonts` | Poppins/Inter fonts |
| `lottie` | Animations |
| `pinput` | OTP input |
| `country_code_picker` | Country dial code |

---

## 📂 Project Structure

```
lib/
├── main.dart                    # Entry point
├── app.dart                     # MaterialApp + routes
├── core/
│   ├── constants/               # Colors, strings, routes
│   ├── theme/                   # Material 3 light/dark theme
│   └── utils/                   # Extensions
├── models/                      # UserModel, LocationModel, RouteModel
├── services/                    # Auth, Location, Geocoding, Directions
├── providers/                   # Riverpod: auth, location, map
├── screens/
│   ├── splash/                  # Animated splash
│   ├── auth/                    # Phone + OTP
│   ├── home/                    # Full-screen map
│   └── navigation_screen/       # Route + polyline
└── widgets/                     # GlassCard, AppButton, RouteInfoCard, etc.
```

---

## 🎨 UI Features

- **Splash**: rotating gradient ring logo with floating orbs and animated text
- **Auth**: glassmorphism cards, country code picker, 6-digit Pinput with auto-focus
- **Home Map**: dark-styled Google Map, tap-to-pin, draggable marker, sliding bottom card
- **Navigation**: autocomplete search, polyline route, distance/ETA chip cards
- **Material 3** + **Poppins** font throughout
- **Dark mode** support

---

## 🔧 Run the App

```bash
flutter pub get
flutter run
```

> ⚠️ **Phone Auth requires a real device** (or Firebase Test Phone Numbers) — iOS/Android simulators may not receive real SMS.

---

## 🛡 Architecture

- **Clean Architecture**: services → providers → screens
- **Riverpod** state management (no BuildContext coupling)
- **Named routes** with argument passing (OTP screen receives phone number)
- **Error states** handled at provider + UI level
