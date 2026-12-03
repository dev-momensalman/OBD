# 🚀 DEPLOYMENT.md — CI/CD, Build & Release Pipeline

> **Platforms:** Android (APK / App Bundle) & iOS (IPA) • Supabase Direct & Vercel AI Engine

---

## 1. Build Flavors & Environments

The app supports runtime configuration via `--dart-define` / `AppEnv`:

| Variable / Setting | Default / Target | Purpose |
|---|---|---|
| `SUPABASE_URL` | `https://euekmlrxktgywjdzclvl.supabase.co` | Supabase Auth, PostgREST & Storage project |
| `SUPABASE_ANON_KEY` | Supplied via `--dart-define` | Public Supabase client key (protected by RLS) |
| `AI_ENGINE_BASE_URL` | `https://obd-ai-engine.vercel.app` | Hybrid AI microservice (`/api/health`, `/api/scenarios`, `/api/analyze`) |
| `USE_REAL_AUTH` | `true` (Supabase) / `false` (Mock) | Selects real Supabase Auth/PostgREST vs offline mock datasources |
| `USE_REAL_AI` | `true` (Vercel AI) / `false` (Offline RuleEngine) | Enables cloud Hybrid AI diagnostic analysis |

---

## 2. Android Build & Release Commands

```bash
# Build Development APK with Simulated OBD mode
flutter build apk --debug

# Build Production Release Android App Bundle (AAB) for Google Play
flutter build appbundle --release --obfuscate --split-debug-info=./build/app/outputs/symbols
```

### Required Android Permissions (`AndroidManifest.xml`)
```xml
<uses-permission android:name="android.permission.BLUETOOTH" android:maxSdkVersion="30" />
<uses-permission android:name="android.permission.BLUETOOTH_ADMIN" android:maxSdkVersion="30" />
<uses-permission android:name="android.permission.BLUETOOTH_SCAN" android:usesPermissionFlags="neverForLocation" />
<uses-permission android:name="android.permission.BLUETOOTH_CONNECT" />
<uses-permission android:name="android.permission.ACCESS_FINE_LOCATION" />
<uses-permission android:name="android.permission.INTERNET" />
```

---

## 3. iOS Configuration (`Info.plist`)
```xml
<key>NSBluetoothAlwaysUsageDescription</key>
<string>This app requires Bluetooth access to connect to your vehicle's OBD-II diagnostic scanner.</string>
<key>NSBluetoothPeripheralUsageDescription</key>
<string>This app connects to OBD-II hardware adapters to stream vehicle telemetry.</string>
<key>NSLocationWhenInUseUsageDescription</key>
<string>Location is used to locate nearby automotive service centers and workshops.</string>
```
