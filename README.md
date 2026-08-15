# Weinak

Weinak is a Flutter + FastAPI prototype for resolving Palestinian descriptive
addresses into ranked map candidates.

The current demo flow is:

```text
Arabic address text -> backend parser -> candidate coordinates -> Flutter map -> user confirmation
```

## Repository Layout

```text
lib/        Flutter app
backend/    FastAPI backend, NLP parser, Google Places retrieval, data files
docs/       Frozen API contract and project documentation
test/       Flutter tests
```

## Required Local Configuration

Secrets are not committed. Create local files from the examples below.

### Android Maps Key

Edit `android/local.properties` locally:

```properties
MAPS_API_KEY=your_android_maps_sdk_key_here
```

This file is ignored by Git. Restrict this key in Google Cloud to:

- Android package: `com.example.weinak`
- Your debug/release SHA-1 fingerprints
- API: Maps SDK for Android only

### Backend Keys

Create `backend/.env` from `backend/.env.example`:

```env
GEMINI_API_KEY=your_gemini_api_key_here
GOOGLE_PLACES_API_KEY=your_google_places_server_key_here
GEMINI_MODEL=gemini-2.5-flash
DATABASE_PATH=./data/smart_address.db
```

Keep backend keys server-side only. Do not put Gemini or Places keys in Flutter.

## Flutter Setup

```powershell
flutter pub get
flutter test
flutter run
```

For Android emulator backend access, the app uses:

```dart
http://10.0.2.2:8000
```

See `lib/config/app_config.dart`.

## Backend Setup

```powershell
cd backend
python -m venv .venv
.\.venv\Scripts\activate
pip install -r requirements.txt
copy .env.example .env
```

Fill in `backend/.env`, then run from the project root:

```powershell
python -m uvicorn backend.main:app --reload --host 0.0.0.0 --port 8000
```

Health check:

```powershell
curl http://localhost:8000/health
```

## Data

`backend/data/ramallah_al_bireh_locations_ar.json` contains Arabic location
records for Ramallah and Al-Bireh, including WGS84 coordinates and Google Maps
URLs. Source metadata is included in the file.

## API Contract

The backend contract is documented in `docs/API_CONTRACT.md`. Do not rename
endpoints or response fields without updating the contract and Flutter models
together.

## GitHub Safety Checklist

Before pushing:

```powershell
git status --short
git diff --cached --check
git grep -n -E "AIza[0-9A-Za-z_-]{20,}" -- .
git grep -n -E "(GEMINI_API_KEY|GOOGLE_PLACES_API_KEY|MAPS_API_KEY)=" -- .
```

Expected result: no real API keys. Placeholder hits in README/example files are
fine. Local files such as `backend/.env` and `android/local.properties` must not
be tracked.
