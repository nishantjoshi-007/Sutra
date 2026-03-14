# Sutra 🙏

**AI-generated wallpapers inspired by the Bhagavad Gita.**

Sutra picks a random verse from the 700 shlokas of the Bhagavad Gita each day, generates a beautiful wallpaper using Google's Gemini AI in your chosen art style, and sets it as your phone wallpaper — automatically.

## 📲 Download

| Platform    | Link                                                                                           |
| ----------- | ---------------------------------------------------------------------------------------------- |
| **Android** | [⬇️ Download APK](https://github.com/nishant/sutra/releases/latest/download/sutra-release.apk) |
| **iOS**     | Build from source (see [Getting Started](#-getting-started))                                   |

> **Note:** Replace the download URL above with your actual GitHub Releases link once you upload the APK.

---

## ✨ Features

- **700 Verses** — Every verse from all 18 chapters of the Bhagavad Gita
- **5 Art Styles** — Indian Miniature, Ethereal Cosmic, Watercolor, Mandala, Temple Stone Carving
- **3 Wallpaper Modes** — Clean image, text overlay (verse), AI-rendered text-in-image
- **AI Insights** — One-liner wisdom distilled from each verse by Gemini
- **Daily Auto-Generation** — Background task generates & sets wallpaper at 6 AM
- **Bilingual** — Full English & Hindi support with multiple translation authors
- **Home Screen Widget** — 8 widget layout options for your home screen
- **Gallery** — Browse, filter, zoom, and manage all generated wallpapers
- **Privacy-First** — Your API key stays on your device (encrypted storage)
- **Offline Gallery** — All wallpapers are saved locally

## 📸 Screenshots

_Coming soon_

## 🚀 Getting Started

### Prerequisites

- Flutter SDK `^3.11.1`
- Android Studio / Xcode
- A **Google Gemini API key** (free tier available at [AI Studio](https://aistudio.google.com/app/apikey))
- A **RapidAPI key** for the [Bhagavad Gita API](https://rapidapi.com/bhagavad-gita-bhagavad-gita-default/api/bhagavad-gita3) (free tier)

### Setup

1. **Clone the repository:**

   ```bash
   git clone https://github.com/nishant/sutra.git
   cd sutra
   ```

2. **Create your `.env` file:**

   ```bash
   cp .env.example .env
   ```

   Edit `.env` and add your RapidAPI key:

   ```
   GITA_RAPIDAPI_KEY=your_rapidapi_key_here
   GITA_RAPIDAPI_HOST=bhagavad-gita3.p.rapidapi.com
   ```

3. **Install dependencies:**

   ```bash
   flutter pub get
   ```

4. **Run:**

   ```bash
   flutter run
   ```

5. **On first launch**, the app will prompt you to enter your Gemini API key. You can also add it later in Settings.

### Building a Release APK

```bash
flutter build apk --release
```

The APK will be at `build/app/outputs/flutter-apk/app-release.apk`.

### iOS (sideload via Xcode)

```bash
flutter build ios --release
```

Open `ios/Runner.xcworkspace` in Xcode, select your device, and run.

## 🏗️ Architecture

```
lib/
├── main.dart                  # App entry point & navigation
├── config/
│   ├── api_constants.dart     # API URLs, chapter/verse counts
│   └── gemini_config.dart     # Model definitions & cost estimates
├── models/
│   ├── art_style.dart         # Art style enum + prompt templates
│   ├── verse.dart             # Verse, Translation, Commentary models
│   ├── wallpaper_record.dart  # Generated wallpaper metadata
│   └── widget_style.dart      # Home widget layout variants
├── screens/
│   ├── home_screen.dart       # Main generation screen
│   ├── gallery_screen.dart    # Wallpaper gallery with masonry grid
│   ├── settings_screen.dart   # All user preferences
│   └── style_picker_screen.dart  # Art style selection grid
├── services/
│   ├── api_key_service.dart       # Encrypted API key storage
│   ├── gemini_service.dart        # Gemini image & text generation
│   ├── gita_service.dart          # Bhagavad Gita verse API
│   ├── prompt_service.dart        # Prompt engineering
│   ├── compositor_service.dart    # Image compositing & storage
│   ├── rate_limiter.dart          # Daily generation limits
│   ├── verse_tracker.dart         # Track which verses have been used
│   ├── wallpaper_service.dart     # Set wallpaper + background scheduling
│   └── widget_service.dart        # Home screen widget integration
└── widgets/
    ├── generation_button.dart
    ├── gita_home_widget.dart      # 8 widget layout variants
    ├── style_chip.dart
    ├── verse_card.dart
    ├── wallpaper_preview.dart
    └── wallpaper_target_sheet.dart
```

## 🔐 Security

- **Gemini API key** is stored in Android's EncryptedSharedPreferences via `flutter_secure_storage` — never in plain text
- **RapidAPI key** is loaded from `.env` at runtime — this file is gitignored and never committed
- The `.env.example` file shows the required variables without real values
- Network traffic is HTTPS-only (enforced via Android network security config + iOS ATS)
- R8/ProGuard minification is enabled for release builds

## 🔧 Tech Stack

| Component         | Technology                       |
| ----------------- | -------------------------------- |
| Framework         | Flutter 3.11+ (Material 3)       |
| AI Generation     | Google Gemini API (image + text) |
| Verse Data        | Bhagavad Gita API via RapidAPI   |
| Local Storage     | Hive, SharedPreferences          |
| Secure Storage    | flutter_secure_storage           |
| Background Tasks  | Workmanager                      |
| Wallpaper Setting | async_wallpaper                  |
| Home Widget       | home_widget                      |
| Localization      | easy_localization                |
| Image Viewer      | photo_view                       |

## 🌍 Supported Languages

- English
- Hindi (हिन्दी)

## 📄 License

This project is open source under the MIT License. See [LICENSE](LICENSE) for details.

## 🙏 Credits

- **Bhagavad Gita API** — [bhagavad-gita3 on RapidAPI](https://rapidapi.com/bhagavad-gita-bhagavad-gita-default/api/bhagavad-gita3)
- **Google Gemini** — AI image and text generation
- Translations by Swami Sivananda, Swami Ramsukhdas, and other scholars

---

_"You have the right to work, but never to the fruit of work." — Bhagavad Gita 2.47_
