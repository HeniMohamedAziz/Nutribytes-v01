# NutriBytes

A cross-platform Flutter application for scanning food barcodes, inspecting detailed nutritional facts, tracking scan history, and managing a community-verified product database backed by Supabase.

## Features

- **Barcode Scanner**: Fast camera-based product lookup using `mobile_scanner`.
- **Detailed Nutrition Facts**: View calories, macronutrients, vitamins, minerals, ingredients, allergen flags, and health scores.
- **Community Product Database**: Add new packaged products, generic foods, or meals, and edit unverified community entries.
- **Personal Tracking**: Save favorite products and review your scan history.
- **Admin Dashboard**: Built-in moderation tools for product verification, user management, category management, user reports, and platform analytics.
- **Authentication & Profiles**: Email/password authentication, profile management, and role-based access (`user` / `admin`) via Supabase.
- **Multilingual Support**: Dynamic language switching powered by `shared_preferences` and translation helpers.

## Tech Stack

- **Framework**: Flutter (Dart SDK `^3.10.7`)
- **Backend & Auth**: Supabase (`supabase_flutter`)
- **Barcode Scanning**: `mobile_scanner`
- **Local Storage & Connectivity**: `shared_preferences`, `connectivity_plus`
- **Notifications**: `flutter_local_notifications`

## Getting Started

### Prerequisites

- Flutter SDK (Dart `>=3.10.7`)
- A Supabase project

### Configuration

1. Copy `.env.example` to `.env` and fill in your Supabase credentials:

```bash
cp .env.example .env
```

```env
SUPABASE_URL=https://your-project-id.supabase.co
SUPABASE_ANON_KEY=your-supabase-anon-key
```

2. Install dependencies:

```bash
flutter pub get
```

3. Run the app with your environment file:

```bash
flutter run --dart-define-from-file=.env
```

Or pass the values directly:

```bash
flutter run \
  --dart-define=SUPABASE_URL=https://your-project-id.supabase.co \
  --dart-define=SUPABASE_ANON_KEY=your-supabase-anon-key
```

## Project Structure

```text
lib/
├── assets/img/        # App icons and splash artwork
├── data/services/     # Data services (profiles, etc.)
├── features/
│   ├── admin/         # Admin dashboard, analytics, verification, reports, users
│   ├── auth/          # Login and registration screens
│   ├── home/          # Landing screen
│   ├── intro/         # Onboarding flow
│   ├── product/       # Barcode scanner, product details, add/edit flows
│   ├── profile/       # User profile, favorites, scan history
│   └── settings/      # App settings, info, privacy, support
├── providers/         # Language provider
├── supabase/          # Supabase initialization and auth controller
├── app.dart
├── main.dart
└── splash.dart
```

## License

MIT
