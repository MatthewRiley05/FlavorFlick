# FlavorFlick

FlavorFlick is a personal Flutter app that helps you decide where to eat by turning your OpenRice saved bookmarks into a Tinder-style swiping deck. Can't decide between your 80+ saved restaurants? Just swipe!

## Features

- 🔐 **In-App OpenRice Sync** - Log into your OpenRice account inside the app and import your Saved list directly into local cache
- 🍜 **Swipe to Decide** - Swipe right (`LET'S GO`) to open in Google Maps, left (`SKIP`) to pass, or tap **Undo** to bring back the last card
- 📍 **Distance Sorting & Pull-to-Refresh** - Sorts restaurants by real walking distance via Google Routes API; pull down anytime to recalculate distances from your current GPS and reset the deck
- 🎛️ **Quick Filters** - Filter by max distance (`500 m`, `1 km`, `2 km`), cuisine tags, or toggle **Shuffle order**
- 🎴 **Material 3 Expressive UI** - Hero photo cards with ratings, full addresses, cuisine tags, price range, deck counter pill, and an animated **FlavorFlick** header
- 📳 **Tactile Haptics** - Threshold ticks while dragging, distinct skip/confirm/undo feedback tuned for linear actuators
- 🌙 **Theme Support** - System, Light, and Dark modes

## How It Works

1. Open **FlavorFlick** and tap **Connect OpenRice** (or **Settings → Sync OpenRice Account**)
2. Log into OpenRice, open your Saved list, and tap **Import**
3. Filter by distance/cuisine if you want, then swipe through your deck
4. Swiping right launches Google Maps (Directions or Search, configurable in Settings)

## Tech Stack

- **Flutter / Dart** (Material 3)
- **`webview_flutter` & `html`** for authenticated OpenRice DOM extraction
- **Google Routes API & `geolocator`** for walking distance calculation
- **`flutter_card_swiper`** for the horizontal swipe deck
- **`shared_preferences`** for local bookmark caching and settings

## Building

1. Create a `.env` file in the project root with your Google Routes API key:

```env
ROUTES_API_KEY=your_api_key_here
```

2. Install dependencies and run:

```bash
flutter pub get
flutter run
```
