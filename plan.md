# GitaWall — Spiritual Gita Wallpaper App

> A Flutter app that fetches a random Bhagavad Gita verse from `api.bhagavadgita.io` (via RapidAPI), generates a 9:16 wallpaper using Gemini (default `gemini-3.1-flash-image-preview`, swappable), produces both a clean and verse-overlaid version, sets it as phone wallpaper daily, and saves everything to a local gallery. English by default with Hindi/Sanskrit switching. Max 5 generations/day. Default translation authors: Swami Sivananda (English), Swami Ramsukhdas (Hindi), changeable in settings.

---

## Tech Stack

| Layer             | Choice                                                                                    |
| ----------------- | ----------------------------------------------------------------------------------------- |
| Framework         | Flutter (Dart) — cross-platform (Android primary, iOS bonus)                              |
| Gita Verses       | `api.bhagavadgita.io/v2` via RapidAPI (free, 700 verses, 21 authors, 3 languages)         |
| Image Generation  | Google Gemini API — default `gemini-3.1-flash-image-preview`, swappable to 3 other models |
| Local Storage     | Hive (verses tracker, settings, wallpaper metadata) + SharedPreferences (rate limiter)    |
| Wallpaper Setting | `async_wallpaper` package (HOME / LOCK / BOTH)                                            |
| Background Tasks  | `workmanager` (daily auto-generation)                                                     |
| Localization      | `easy_localization` (English / Hindi / Sanskrit)                                          |
| Fonts             | `google_fonts` (Noto Serif Devanagari, Lora/Merriweather)                                 |
| Home Widget       | `home_widget` (later phase)                                                               |

---

## Project Structure

```
gitawall/
├── .env                          # GEMINI_API_KEY, GITA_RAPIDAPI_KEY, GITA_RAPIDAPI_HOST
├── assets/
│   ├── translations/
│   │   ├── en.json               # English UI strings
│   │   ├── hi.json               # Hindi UI strings
│   │   └── sa.json               # Sanskrit UI strings
│   └── style_previews/           # 7 pre-generated thumbnail PNGs
│       ├── indian_miniature.png
│       ├── ethereal_cosmic.png
│       ├── watercolor.png
│       ├── modern_minimal.png
│       ├── mandala.png
│       ├── warli_folk_art.png
│       └── temple_stone_carving.png
├── lib/
│   ├── main.dart                 # App entry, Hive init, localization, routing
│   ├── config/
│   │   ├── gemini_config.dart    # Available Gemini models with labels + costs
│   │   └── api_constants.dart    # API URLs, default authors, chapter verse counts
│   ├── models/
│   │   ├── verse.dart            # Verse, Translation, Commentary models
│   │   ├── art_style.dart        # ArtStyle enum with prompt templates + metadata
│   │   └── wallpaper_record.dart # WallpaperRecord for gallery history
│   ├── services/
│   │   ├── gita_service.dart     # Gita API integration (chapters, verses, search)
│   │   ├── verse_tracker.dart    # Random unused verse picker + used-verse memory
│   │   ├── gemini_service.dart   # Gemini image generation (swappable models)
│   │   ├── prompt_service.dart   # Prompt builder (verse + style → Gemini prompt)
│   │   ├── compositor_service.dart # Image + text overlay → final wallpaper PNG
│   │   ├── rate_limiter.dart     # 5/day cap with date-based reset
│   │   └── wallpaper_service.dart # Set wallpaper + daily background scheduler
│   ├── screens/
│   │   ├── home_screen.dart      # Today's wallpaper, preview, generate, set
│   │   ├── gallery_screen.dart   # Saved wallpapers grid + full-screen viewer
│   │   ├── settings_screen.dart  # Language, model, style, author, limits
│   │   └── style_picker_screen.dart # 2-col grid of art style previews
│   └── widgets/
│       ├── verse_card.dart       # Sanskrit + translation display card
│       ├── wallpaper_preview.dart # Full-screen preview with clean/verse toggle
│       ├── style_chip.dart       # Horizontal scrollable style selector chip
│       ├── generation_button.dart # Generate button with remaining count badge
│       └── wallpaper_target_sheet.dart # Bottom sheet: HOME / LOCK / BOTH
└── pubspec.yaml
```

---

## Data Models

### Verse

```dart
class Verse {
  final int chapter;
  final int verseNumber;
  final String slug;
  final String sanskrit;        // Original Devanagari (from API 'text' field)
  final String transliteration; // Roman/IAST transliteration
  final String wordMeanings;    // Word-by-word English meanings
  final List<Translation> translations;
  final List<Commentary> commentaries;
}

class Translation {
  final int id;
  final String description;
  final String authorName;
  final String language;        // "english", "hindi", "sanskrit"
}

class Commentary {
  final int id;
  final String description;
  final String authorName;
  final String language;
}
```

### ArtStyle (7 styles)

```dart
enum ArtStyle {
  indianMiniature,    // Rajasthani/Mughal, jewel tones, gold leaf borders
  etherealCosmic,     // Divine figure, galaxies, indigo & gold
  watercolor,         // Soft bleeding colors, meditative, muted earth tones
  modernMinimal,      // Flat geometric, saffron/white/blue, negative space
  mandala,            // Concentric sacred geometry, gold & purple
  warliFolkArt,       // White stick figures on terracotta
  templeStonCarving,  // Photorealistic Khajuraho/Ellora relief
}
```

### WallpaperRecord

```dart
class WallpaperRecord {
  final String id;              // UUID
  final String verseRef;        // "2_47"
  final ArtStyle artStyle;
  final String geminiModel;
  final DateTime dateGenerated;
  final String cleanImagePath;  // Path to clean version
  final String verseImagePath;  // Path to verse-overlaid version
  final int chapter;
  final int verseNumber;
  final String verseText;       // The translation used
}
```

---

## Services Detail

### 1. Gita API Service (`gita_service.dart`)

- **Base URL**: `https://bhagavad-gita3.p.rapidapi.com/v2/`
- **Headers**: `X-RapidAPI-Key` + `X-RapidAPI-Host` from `.env`
- **Endpoints used**:
  - `GET /v2/chapters/` → cache 18 chapters with `verses_count` in Hive on first launch
  - `GET /v2/chapters/{ch}/verses/{v}/` → full verse with translations + commentaries
- **Translation helper**: `getTranslation(verse, language, authorName)` → filters translations list, falls back to first available in that language

### 2. Verse Tracker (`verse_tracker.dart`)

- Hive box `usedVerses` stores `Set<String>` of `"ch_verse"` keys
- On `pickRandomUnusedVerse()`:
  1. Build flat list of all 700 `(chapter, verse)` pairs from cached chapter data
  2. Subtract used set
  3. Pick random from remaining
  4. If empty (all 700 used), clear set and restart cycle
  5. Mark picked verse as used
- Exposes `usedCount` and `totalCount` for the Settings progress bar

### 3. Gemini Service (`gemini_service.dart`)

- **Active model** stored in Hive `settings` box, default: `gemini-3.1-flash-image-preview`
- **Available models** (from `GeminiConfig`):

| Model ID                         | Label                | Cost/Image |
| -------------------------------- | -------------------- | ---------- |
| `gemini-2.0-flash`               | Flash 2.0 (Free)     | $0         |
| `gemini-2.5-flash-image`         | Flash 2.5 (Standard) | ~$0.04     |
| `gemini-3.1-flash-image-preview` | Flash 3.1 (Default)  | ~$0.07     |
| `gemini-3-pro-image-preview`     | Pro 3.0 (Premium)    | ~$0.13     |

- **API call**: `POST https://generativelanguage.googleapis.com/v1beta/models/{model}:generateContent?key={apiKey}`
- **Request body**:
  ```json
  {
    "contents": [{ "parts": [{ "text": "<prompt>" }] }],
    "generationConfig": {
      "responseModalities": ["IMAGE"],
      "imageConfig": { "aspectRatio": "9:16" }
    }
  }
  ```
- **Response parsing**: extract `candidates[0].content.parts[0].inlineData.data` (base64), decode to `Uint8List`
- **Error handling**: retry once on failure, don't decrement daily count on error

### 4. Prompt Service (`prompt_service.dart`)

- `buildPrompt(Verse verse, ArtStyle style)`:
  1. Get the **English translation** (always, regardless of user locale — best Gemini results)
  2. Inject into style's prompt template
  3. Append universal modifiers: _"vertical composition, 9:16 aspect ratio, phone wallpaper, no text, no watermark, no signature, serene spiritual atmosphere, space at bottom for text overlay, high detail"_

**Prompt templates per style:**

| Style                | Template (abbreviated)                                                                                                                                          |
| -------------------- | --------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| Indian Miniature     | "A traditional Rajasthani miniature painting depicting {verse}. Rich jewel-tone colors, gold leaf borders, intricate floral margins, Mughal miniature style..." |
| Ethereal Cosmic      | "An ethereal cosmic scene of {verse}. Glowing divine figure, swirling galaxies, celestial light rays, deep indigo and gold, mystical floating lotus petals..."  |
| Watercolor           | "A soft watercolor painting of {verse}. Gentle flowing brushstrokes, bleeding colors, meditative mood, muted earth tones with saffron and turquoise..."         |
| Modern Minimal       | "A clean modern minimalist illustration of {verse}. Geometric shapes, flat design, saffron/white/deep blue palette, sacred geometry elements..."                |
| Mandala              | "An intricate mandala pattern inspired by {verse}. Sacred geometry, concentric circles, lotus patterns, gold and deep purple on dark background..."             |
| Warli Folk Art       | "A Warli tribal art illustration depicting {verse}. White stick figures on warm terracotta background, geometric patterns, folk art motifs..."                  |
| Temple Stone Carving | "A photorealistic ancient Indian temple stone relief carving of {verse}. Intricate details, warm sandstone texture, dramatic side lighting..."                  |

### 5. Compositor Service (`compositor_service.dart`)

- **Input**: raw image bytes (`Uint8List`) + `Verse` + user locale
- **Output**: two PNG files saved to `getApplicationDocumentsDirectory()/wallpapers/`
- **Clean version**: direct bytes → file save
- **Verse version**:
  1. Decode bytes to `ui.Image`
  2. Create `PictureRecorder` + `Canvas` at image resolution
  3. Draw image
  4. Draw gradient overlay: bottom 30% of image, `Colors.transparent` → `Colors.black.withOpacity(0.7)`
  5. Render verse ref ("Bhagavad Gita 2.47") in small caps, then verse translation using `TextPainter`
  6. Font: `Noto Serif Devanagari` (Hindi/Sanskrit) or `Merriweather` (English) via `google_fonts`
  7. Text shadows: `Shadow(blurRadius: 8, color: Colors.black)` for readability
  8. Export composited image to PNG

### 6. Rate Limiter (`rate_limiter.dart`)

- `SharedPreferences` keys: `gen_date` (String `yyyy-MM-dd`), `gen_count` (int)
- `canGenerate()`: true if date is new (reset count) or count < 5
- `recordGeneration()`: increment count
- `remainingToday()`: returns `5 - count` (or 5 if new day)

### 7. Wallpaper Service (`wallpaper_service.dart`)

- `setWallpaper(filePath, target)`: wraps `async_wallpaper` for HOME / LOCK / BOTH
- `scheduleDailyGeneration()`: called on app launch, uses `Workmanager.registerPeriodicTask` with 24h frequency, constraint `NetworkType.connected`
- **Background callback** runs full pipeline: `pickRandomUnusedVerse()` → `fetchVerse()` → `buildPrompt()` → `generateImage()` → `compositeWallpaper()` → `setWallpaper()` → `recordGeneration()`

---

## UI Screens

### Home Screen

- Full-screen wallpaper preview (takes ~70% of viewport)
- Toggle switch at top of preview: "Clean" ↔ "With Verse"
- Verse card below: Sanskrit shloka (collapsible) + translation in user's language + "— Bhagavad Gita {ch}.{v}"
- Horizontal scrollable style chips (7 art styles, selected one has accent border)
- Bottom action bar:
  - "Set as Wallpaper" → shows bottom sheet with HOME / LOCK / BOTH options
  - "Generate New" button with badge: "4 left"
- Loading state: shimmer placeholder while Gemini generates

### Gallery Screen

- `flutter_staggered_grid_view` masonry grid, 2 columns, newest first
- Each tile: clean version thumbnail + verse ref overlay at bottom-left
- Tap → full-screen `photo_view` with pinch-to-zoom
  - Swipe/toggle between clean and verse versions
  - Actions: "Set as Wallpaper", "Delete" (with confirmation)
- Filter chips at top: "All" + each art style name

### Settings Screen

| Setting             | Control                                                 | Default                         |
| ------------------- | ------------------------------------------------------- | ------------------------------- |
| Language            | Segmented control: EN / HI / SA                         | English                         |
| Translation Author  | Dropdown (filtered by language)                         | Sivananda (EN), Ramsukhdas (HI) |
| Wallpaper Target    | Radio: Home / Lock / Both                               | Both                            |
| Art Style           | Current style + "Change" link → style picker            | Indian Miniature                |
| Gemini Model        | Dropdown with 4 models + cost labels                    | Flash 3.1                       |
| Est. Monthly Cost   | Read-only, calculated from model cost × avg daily usage | "~$2.10/mo"                     |
| Daily Limit         | Read-only: "3 of 5 used today"                          | —                               |
| Verse Progress      | "142 of 700" + linear progress bar                      | —                               |
| Reset Verse History | Button with confirmation dialog                         | —                               |
| About               | App name, version, credits                              | —                               |

### Style Picker Screen

- 2-column grid of 7 style preview thumbnails (bundled in assets)
- Style name + 1-line description below each thumbnail
- Selected style: accent border + checkmark overlay
- Accessible from Home (style chips → "See All") and from Settings

---

## Error Handling

| Scenario            | Handling                                                                                      |
| ------------------- | --------------------------------------------------------------------------------------------- |
| Gita API down       | Show last cached verse from Hive; toast "Offline — showing cached verse"                      |
| Gemini API failure  | Retry once; if still fails, toast "Generation failed, try again"; don't decrement daily count |
| No internet         | Check connectivity before generation; disable "Generate New" button with tooltip              |
| All 700 verses used | Clear used-verse set, toast "All verses explored! Starting a new cycle 🕉️"                    |
| Daily limit hit     | Disable "Generate New", show "Come back tomorrow for a new verse"                             |
| Storage > 500MB     | Show warning in Settings: "Wallpapers using {X} MB — consider clearing old ones"              |

---

## Phase 2 (Later)

- **Android Home Screen Widget**: `home_widget` — displays today's verse + thumbnail, updated daily by `workmanager` task
- **Favorite verses**: heart icon on wallpapers, separate "Favorites" tab in gallery
- **Share wallpaper**: share generated image via system share sheet
- **Notification**: daily notification with verse preview, tapping opens app
