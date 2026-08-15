# Palestine Smart Addressing & Delivery — Hackathon Build Plan

**Project status:** Flutter project already exists.
**Primary build target:** Android Flutter demo + a FastAPI backend running on the developer laptop/server.
**Core AI design:** Speech-to-text → local NLP model → geographic candidate generation → ranked Google Maps coordinates → user confirmation.
**Primary success criterion:** A user gives a Palestinian descriptive address and receives **three useful candidate pins**, then confirms one final latitude/longitude that can be opened or shared in Google Maps.

---

# 0. BUILD THIS FIRST — THE MINIMUM DEMO THAT MUST WORK

Do not start with voice recording, photo recognition, routing, historical learning, WhatsApp Business, accounts, or a large dataset.

The first usable vertical slice is:

```text
User types a Palestinian address description
        ↓
Flutter POST /resolve-text
        ↓
Local NLP model parses the description into structured JSON
        ↓
Backend searches Google Places for extracted landmarks
        ↓
Backend groups geographically consistent results
        ↓
Backend returns top 3 candidate coordinates
        ↓
Flutter shows 3 markers on Google Maps
        ↓
User taps one marker/card
        ↓
Flutter displays final latitude/longitude
        ↓
Open in Google Maps / Share
```

Example input:

```text
أنا بالخليل، عين سارة، بعد دوار المنارة، باتجاه الجامعة، جنب صيدلية القدس
```

Minimum acceptable output:

```json
{
  "candidates": [
    {
      "id": "candidate_1",
      "label": "قرب صيدلية القدس - عين سارة",
      "latitude": 31.000000,
      "longitude": 35.000000,
      "score": 0.88
    },
    {
      "id": "candidate_2",
      "label": "قرب دوار المنارة",
      "latitude": 31.000000,
      "longitude": 35.000000,
      "score": 0.66
    },
    {
      "id": "candidate_3",
      "label": "قرب الجامعة",
      "latitude": 31.000000,
      "longitude": 35.000000,
      "score": 0.52
    }
  ]
}
```

**Stop condition:** If the hackathon ends after this works, you already have a valid AI demo. Everything after this section is an upgrade.

---

# 1. Problem Definition

## 1.1 The real delivery problem

In many Palestinian cities, villages, camps, and neighborhoods, delivery addresses are not communicated as standardized street/building addresses. Customers commonly describe locations using local knowledge:

- `جنب المسجد`
- `بعد الدوار الثاني`
- `ورا المدرسة`
- `قبال صيدلية القدس`
- `أول دخلة عاليمين بعد السوبرماركت`
- `اطلع باتجاه الجامعة`
- informal names that may not exist on a digital map
- old or alternative names for the same landmark

The delivery driver therefore needs to:

1. already know the neighborhood, or
2. call the customer repeatedly,
3. interpret the customer's spoken directions,
4. identify local landmarks,
5. manually translate them into a route.

This produces wasted delivery time, calls, fuel cost, driver dependency on local knowledge, and failed deliveries.

## 1.2 What the system solves

The application converts a **human Palestinian location description** into **ranked geographic hypotheses**.

It is intentionally a **human-in-the-loop system**:

```text
AI narrows the search space → customer confirms the correct candidate
```

The system does **not** claim that a voice sentence can always generate the exact private-house GPS coordinate. If the description only says `جنب المسجد`, the map may know the mosque but not which nearby building is the customer's home.

Therefore the product goal is:

> Generate the most likely candidate locations, minimize the amount of clarification needed, and obtain one customer-confirmed final coordinate.

Over time, previous confirmed deliveries allow the system to return increasingly exact private-location candidates.

---

# 2. Product Definition

## 2.1 Core MVP features — P0

These features are mandatory.

### Customer input

- Arabic RTL interface.
- Text description field.
- Submit button: `حدد موقعي`.
- Example placeholder containing a realistic Palestinian address description.

### Local NLP parsing

The backend local model extracts:

- city
- neighborhood/area
- landmark names
- landmark types
- spatial relationships
- normalized search phrases
- ambiguous/local terms if present

### Candidate location generation

- Search Google Places for each meaningful landmark.
- Include city + area + `Palestine` context in search queries.
- Deduplicate results.
- Group mutually consistent POI results by geographic proximity.
- Create candidate coordinate(s) from the best geographic clusters.
- Rank them.
- Return top 3.

### Candidate map

- Google Map embedded in Flutter.
- 3 numbered markers.
- Candidate cards below the map.
- Marker/card selection must stay synchronized.
- Confirm button disabled until a candidate is selected.

### Confirmation

On confirmation:

- show final latitude
- show final longitude
- show label
- provide `Open in Google Maps`
- provide generic OS `Share` action if time permits

### Fallback

Always provide:

`ولا واحد منهم؟`

For the first MVP, this can simply reveal a map where the user taps or drags a marker manually.

This fallback prevents the demo from reaching a dead end.

---

## 2.2 P1 features — after the P0 flow works

1. Voice recording.
2. Speech-to-text API.
3. Store confirmed coordinates.
4. Search confirmed historical descriptions before relying only on public maps.
5. Better local alias handling.

---

## 2.3 P2 features — only if time remains

1. Photo input.
2. OCR/vision landmark extraction.
3. Smart clarification questions.
4. Driver card with last-200-meters instructions.
5. WhatsApp Business integration.
6. Route recommendations.
7. Road closure/checkpoint data.
8. Company dashboard.

---

# 3. Explicit Non-Goals for the Hackathon MVP

Do **not** spend early time on:

- user authentication
- customer accounts
- driver accounts
- fleet management
- payment
- admin dashboard
- push notifications
- full WhatsApp Business integration
- Google Routes API
- checkpoint/closure routing
- production-level deployment
- custom model fine-tuning
- training a geolocation vision model
- processing all Palestine OSM data
- automatic continuous learning

Mention these as roadmap items. Do not let them block the core demo.

---

# 4. Final Architecture

```text
┌──────────────────────────────────────────────────────────────┐
│                         FLUTTER APP                          │
│                                                              │
│  Text input     Voice input [P1]     Photo input [P2]       │
│      │                 │                    │                │
└──────┼─────────────────┼────────────────────┼────────────────┘
       │                 │                    │
       │                 ▼                    ▼
       │          POST /resolve-audio   POST /resolve-photo
       │                 │                    │
       ▼                 ▼                    │
 POST /resolve-text    Speech-to-Text          │
       │                 │                    │
       └─────────────┬───┘                    │
                     ▼                        │
        ┌─────────────────────────┐            │
        │     FASTAPI BACKEND     │◄───────────┘
        └────────────┬────────────┘
                     │
                     ▼
        ┌─────────────────────────┐
        │ LOCAL NLP — OLLAMA      │
        │ Qwen3 4B                │
        │ JSON-schema output      │
        └────────────┬────────────┘
                     │
                     ▼
             Parsed Address JSON
                     │
           ┌─────────┴─────────┐
           ▼                   ▼
 Historical confirmed    Google Places
 locations [P1]          Text Search
           │                   │
           └─────────┬─────────┘
                     ▼
            Candidate Generator
                     │
                     ▼
             Geographic Ranker
                     │
                     ▼
              Top 3 candidates
                     │
                     ▼
               Flutter Map
                     │
                     ▼
              User confirmation
                     │
                     ▼
             POST /confirm [P1]
                     │
                     ▼
            Local SQLite database
```

---

# 5. Technology Choices

## Flutter

Use the existing Flutter project.

Add only what is necessary:

```bash
flutter pub add google_maps_flutter
flutter pub add http
flutter pub add url_launcher
```

When voice is started:

```bash
flutter pub add record
flutter pub add path_provider
flutter pub add permission_handler
```

If generic sharing is added:

```bash
flutter pub add share_plus
```

Do not introduce Riverpod/BLoC/Redux just for the hackathon unless it is already in the project. `setState` or a very small controller/service layer is enough.

## Backend

Use Python FastAPI because:

- Ollama runs locally next to it.
- API keys remain server-side.
- geographic scoring is easier to implement in Python.
- FastAPI provides simple typed request/response contracts.

Recommended dependencies:

```bash
python -m venv .venv
# Windows:
.venv\Scripts\activate
# macOS/Linux:
# source .venv/bin/activate

pip install fastapi uvicorn pydantic httpx python-multipart openai rapidfuzz
```

Optional later:

```bash
pip install sqlalchemy
```

SQLite itself is available through Python's standard library and is enough for the demo.

## Local NLP

Use Ollama + Qwen3 4B initially.

```bash
ollama pull qwen3:4b-instruct-2507-q4_K_M
```

Test:

```bash
ollama run qwen3:4b-instruct-2507-q4_K_M
```

Ollama server default:

```text
http://localhost:11434
```

## Speech-to-text

For the fastest reliable MVP, use OpenAI file transcription from the backend.

Recommended current starting model for file transcription:

```text
gpt-transcribe
```

Do not call the STT API directly from Flutter because the API key would be exposed.

## Geographic search

Use:

**Google Places API (New) — Text Search**

Backend endpoint:

```text
POST https://places.googleapis.com/v1/places:searchText
```

Use Google Maps Flutter SDK only for map rendering in the app.

## Persistent data

Use SQLite for the hackathon:

```text
backend/data/smart_address.db
```

Move to PostgreSQL/Supabase/etc. only after the prototype.

---

# 6. Repository Structure

Keep the Flutter project where it already exists. Add the backend at the project root.

```text
project-root/
│
├── lib/
│   ├── main.dart
│   ├── config/
│   │   └── app_config.dart
│   ├── models/
│   │   ├── parsed_address.dart
│   │   ├── candidate_location.dart
│   │   └── resolve_response.dart
│   ├── services/
│   │   └── smart_address_api.dart
│   ├── screens/
│   │   ├── describe_location_screen.dart
│   │   ├── candidate_map_screen.dart
│   │   └── confirmation_screen.dart
│   └── widgets/
│       ├── candidate_card.dart
│       └── recording_button.dart       # P1
│
├── android/
├── ios/
├── pubspec.yaml
│
├── backend/
│   ├── main.py
│   ├── requirements.txt
│   ├── .env.example
│   │
│   ├── models/
│   │   └── schemas.py
│   │
│   ├── nlp/
│   │   ├── parser.py
│   │   ├── prompt.py
│   │   └── palestinian_terms.py
│   │
│   ├── geo/
│   │   ├── google_places.py
│   │   ├── candidate_generator.py
│   │   ├── ranking.py
│   │   └── normalization.py
│   │
│   ├── speech/
│   │   └── transcriber.py              # P1
│   │
│   ├── storage/
│   │   ├── database.py                 # P1
│   │   └── repository.py
│   │
│   ├── data/
│   │   ├── palestinian_spatial_terms.json
│   │   ├── place_aliases.json
│   │   ├── evaluation.jsonl
│   │   └── smart_address.db
│   │
│   └── tests/
│       ├── test_parser.py
│       ├── test_ranking.py
│       └── fixtures/
│
└── docs/
    └── API_CONTRACT.md
```

**Rule for all coding agents:** `docs/API_CONTRACT.md` is frozen once created. Agents may not independently rename fields or endpoints.

---

# 7. Environment Variables and API Keys

Create:

```text
backend/.env
```

Example:

```env
OPENAI_API_KEY=...
GOOGLE_PLACES_API_KEY=...
OLLAMA_BASE_URL=http://localhost:11434
OLLAMA_MODEL=qwen3:4b-instruct-2507-q4_K_M
DATABASE_PATH=./data/smart_address.db
```

Do not commit `.env`.

Add to `.gitignore`:

```gitignore
backend/.env
*.db
.env
```

Use a **separate Google Maps API key for the Flutter map SDK** and a **server-side key for Places API**.

For a production-safe configuration:

- Android map key: restrict to Android application/package + SHA fingerprint; API restrict to Maps SDK for Android.
- iOS map key: restrict to iOS bundle identifier; API restrict to Maps SDK for iOS.
- server Places key: keep only on backend; API restrict to Places API. When backend has a stable public IP, apply IP restriction.

During a short hackathon, API restrictions can sometimes slow setup; however, never commit the server key into Flutter source code.

---

# 8. Google Maps Setup in the Existing Flutter Project

## 8.1 Google Cloud

Create/select a Google Cloud project with billing enabled.

Enable at minimum:

1. **Maps SDK for Android**
2. **Places API (New)**

Enable Maps SDK for iOS only if you are actually building iOS during the hackathon.

## 8.2 Flutter package

```bash
flutter pub add google_maps_flutter
```

## 8.3 Android

Current Google Maps Flutter setup requires Android minimum SDK 21 or higher.

Depending on whether your Flutter project uses Groovy or Kotlin Gradle files, follow the generated project structure. Configure the Maps API key using the Android secrets mechanism or Android manifest metadata.

The final Android manifest must expose the key to Google Maps through the metadata name:

```xml
<meta-data
    android:name="com.google.android.geo.API_KEY"
    android:value="${MAPS_API_KEY}" />
```

Do not put the server-side Places key here.

## 8.4 First map test

Before any AI integration, render one map with three hard-coded markers. The app must compile and display the map before continuing.

Use an initial camera position around the city you are using for the demo.

---

# 9. Frozen Backend API Contract

Create `docs/API_CONTRACT.md` before agents write implementation code.

## 9.1 `GET /health`

Response:

```json
{
  "status": "ok",
  "ollama": true
}
```

Use this before debugging Flutter.

---

## 9.2 `POST /resolve-text`

Request:

```json
{
  "text": "أنا بالخليل عين سارة بعد دوار المنارة جنب صيدلية القدس"
}
```

Response:

```json
{
  "resolution_id": "bcb690cc-...",
  "input_text": "أنا بالخليل عين سارة بعد دوار المنارة جنب صيدلية القدس",
  "parsed": {
    "city": "الخليل",
    "area": "عين سارة",
    "landmarks": [
      {
        "raw_name": "دوار المنارة",
        "normalized_name": "دوار المنارة",
        "type": "roundabout"
      },
      {
        "raw_name": "صيدلية القدس",
        "normalized_name": "صيدلية القدس",
        "type": "pharmacy"
      }
    ],
    "relations": [
      {
        "type": "after",
        "target": "دوار المنارة"
      },
      {
        "type": "near",
        "target": "صيدلية القدس"
      }
    ]
  },
  "candidates": [
    {
      "id": "candidate_1",
      "label": "قرب صيدلية القدس - عين سارة",
      "latitude": 31.0,
      "longitude": 35.0,
      "score": 0.88,
      "matched_landmarks": ["صيدلية القدس", "دوار المنارة"],
      "source": "google_places_cluster"
    }
  ]
}
```

Rules:

- Always return `candidates` as a list.
- Return at most 3 to Flutter.
- `score` must be between 0 and 1.
- Do not call the value `confidence` unless it is actually calibrated statistically. For the hackathon call it `score`.
- If no result is good enough, return an empty list and let Flutter show manual-map fallback.

---

## 9.3 `POST /resolve-audio` — P1

Request content type:

```text
multipart/form-data
```

Field:

```text
audio=<recorded file>
```

Backend sequence:

```text
file → OpenAI transcription → transcript → same resolve_text() function
```

Return the same response schema as `/resolve-text`, plus:

```json
{
  "transcription": "..."
}
```

The two routes must share the same downstream resolution logic. Do not duplicate the candidate generator.

---

## 9.4 `POST /confirm` — P1

Request:

```json
{
  "resolution_id": "bcb690cc-...",
  "candidate_id": "candidate_1",
  "confirmed_latitude": 31.0,
  "confirmed_longitude": 35.0,
  "was_candidate": true
}
```

If the user manually moved the marker:

```json
{
  "resolution_id": "bcb690cc-...",
  "candidate_id": null,
  "confirmed_latitude": 31.0,
  "confirmed_longitude": 35.0,
  "was_candidate": false
}
```

This record becomes training/retrieval data for future deliveries.

---

# 10. Local NLP Model — Exact Responsibility

The local model must **not geocode** and must **not invent coordinates**.

Its only responsibility is:

```text
unstructured Palestinian description
        ↓
structured spatial information
```

## 10.1 Model

Start with the compact non-thinking 4B instruct quantization for lower demo latency:

```text
qwen3:4b-instruct-2507-q4_K_M
```

If that exact tag is unavailable in your installed Ollama version, use `qwen3:4b` and set `think: false`.

via Ollama.

Do not fine-tune during the hackathon.

## 10.2 Ollama call

Endpoint:

```text
POST http://localhost:11434/api/chat
```

Request pattern:

```json
{
  "model": "qwen3:4b-instruct-2507-q4_K_M",
  "messages": [
    {
      "role": "system",
      "content": "<PALestinian address parser system prompt>"
    },
    {
      "role": "user",
      "content": "أنا بالخليل عين سارة بعد دوار المنارة جنب صيدلية القدس"
    }
  ],
  "stream": false,
  "think": false,
  "format": {
    "type": "object",
    "properties": {
      "city": {"type": ["string", "null"]},
      "area": {"type": ["string", "null"]},
      "landmarks": {"type": "array"},
      "relations": {"type": "array"}
    },
    "required": ["city", "area", "landmarks", "relations"]
  },
  "options": {
    "temperature": 0
  }
}
```

Prefer defining the complete schema with Pydantic and passing `model_json_schema()`.

## 10.3 Pydantic schema

Implement approximately:

```python
from typing import Literal
from pydantic import BaseModel

LandmarkType = Literal[
    "mosque", "church", "school", "university", "hospital",
    "pharmacy", "supermarket", "shop", "restaurant", "bank",
    "gas_station", "roundabout", "road", "government", "other"
]

RelationType = Literal[
    "near", "opposite", "behind", "before", "after", "toward",
    "first_right", "first_left", "second_right", "second_left",
    "between", "uphill", "downhill", "unknown"
]

class Landmark(BaseModel):
    raw_name: str
    normalized_name: str
    type: LandmarkType

class SpatialRelation(BaseModel):
    type: RelationType
    target: str | None = None

class ParsedAddress(BaseModel):
    city: str | None
    area: str | None
    landmarks: list[Landmark]
    relations: list[SpatialRelation]
```

## 10.4 System prompt behavior

The prompt must explicitly tell the model:

1. Input is Palestinian Arabic and may contain dialect, fillers, ASR spelling errors, Arabic/English mixing, and incomplete sentences.
2. Extract only facts stated or strongly implied by the user.
3. Never invent a city, landmark, or coordinate.
4. Preserve raw landmark names.
5. Normalize spelling where safe.
6. Convert colloquial spatial language to the fixed relation vocabulary.
7. Return only schema-compliant JSON.

Include domain examples:

```text
جنب / حذ / حد / بجانب / قرب → near
قبال / مقابل → opposite
ورا / خلف → behind
بعد → after
قبل → before
باتجاه / جهة / ناحية → toward
أول دخلة يمين / أول لفة عاليمين → first_right
أول دخلة شمال / أول لفة عالشمال → first_left
ثاني دخلة يمين → second_right
ثاني دخلة شمال → second_left
بين X و Y → between
```

Do not blindly map `اطلع` to north. It may mean continue/uphill rather than a cardinal direction.

---

# 11. Palestinian NLP Data You Need

For P0, the model is prompt-based; it does not need training data. You still need domain data for prompting and testing.

## 11.1 `palestinian_spatial_terms.json`

Target: 30–70 useful terms/variants.

Example:

```json
{
  "near": ["جنب", "بجنب", "حذ", "حد", "قرب", "قريب من", "عند"],
  "opposite": ["قبال", "مقابل", "قبالة"],
  "behind": ["ورا", "وراء", "خلف"],
  "toward": ["باتجاه", "ناحية", "جهة"],
  "right": ["يمين", "عاليمين", "ع اليمين"],
  "left": ["شمال", "عالشمال", "يسار"]
}
```

## 11.2 `place_aliases.json`

Start manually with demo-area aliases only.

Example:

```json
[
  {
    "canonical": "جامعة بوليتكنك فلسطين",
    "aliases": ["البوليتكنك", "جامعة البوليتكنك", "PPU", "Palestine Polytechnic University"]
  }
]
```

Do not attempt to create aliases for all Palestine before the demo.

## 11.3 `evaluation.jsonl`

Create at least 30 examples before the final presentation; 50–100 is better.

Each line:

```json
{"text":"أنا بالخليل عين سارة جنب صيدلية القدس","expected":{"city":"الخليل","area":"عين سارة","landmarks":["صيدلية القدس"],"relations":["near"]}}
```

Include:

- clean written Arabic
- Palestinian dialect
- ASR-style text with no punctuation
- spelling variants (`سارة/ساره`, `رأس/راس`)
- filler words (`يعني`, `اه`, `اممم`)
- English/Arabic landmark names
- repeated phrases

Keep 20–25% of the examples as a test set that is not copied into the prompt examples.

---

# 12. Google Places API — Exact Use

## 12.1 Why use Text Search

After NLP, search **focused landmark queries**, not the complete spoken paragraph.

Bad query:

```text
أنا بالخليل عين سارة بعد الدوار اطلع باتجاه الجامعة بعدين أول يمين...
```

Good queries:

```text
صيدلية القدس عين سارة الخليل فلسطين
دوار المنارة عين سارة الخليل فلسطين
جامعة الخليل الخليل فلسطين
```

## 12.2 Endpoint

```text
POST https://places.googleapis.com/v1/places:searchText
```

Headers:

```http
Content-Type: application/json
X-Goog-Api-Key: YOUR_SERVER_GOOGLE_PLACES_KEY
X-Goog-FieldMask: places.id,places.displayName,places.formattedAddress,places.location,places.types
```

Body:

```json
{
  "textQuery": "صيدلية القدس عين سارة الخليل فلسطين",
  "languageCode": "ar",
  "regionCode": "PS",
  "pageSize": 5
}
```

Use `pageSize` to request a small first page. The older `maxResultCount` field is deprecated. Your backend should still slice the returned array defensively to the number you actually use.

## 12.3 cURL test

```bash
curl -X POST \
  'https://places.googleapis.com/v1/places:searchText' \
  -H 'Content-Type: application/json' \
  -H 'X-Goog-Api-Key: YOUR_API_KEY' \
  -H 'X-Goog-FieldMask: places.id,places.displayName,places.formattedAddress,places.location,places.types' \
  -d '{
    "textQuery": "صيدلية القدس الخليل فلسطين",
    "languageCode": "ar",
    "regionCode": "PS"
  }'
```

## 12.4 Backend call

Implement Google Places only in:

```text
backend/geo/google_places.py
```

Pseudo-code:

```python
async def search_place(query: str) -> list[PlaceResult]:
    headers = {
        "Content-Type": "application/json",
        "X-Goog-Api-Key": settings.google_places_api_key,
        "X-Goog-FieldMask": (
            "places.id,places.displayName,places.formattedAddress,"
            "places.location,places.types"
        ),
    }
    body = {
        "textQuery": query,
        "languageCode": "ar",
        "regionCode": "PS",
    }
    ...
```

## 12.5 Query builder

For each landmark:

```python
parts = [
    landmark.normalized_name,
    parsed.area,
    parsed.city,
    "فلسطين",
]
query = " ".join(x for x in parts if x)
```

If the local alias table maps the landmark to a canonical form, search both:

```text
raw name + area + city
canonical name + area + city
```

Cap calls during MVP. For example:

- maximum 3 important landmarks
- maximum 2 query variants per landmark
- therefore maximum about 6 Places requests per resolution

Do not fire 20–30 requests from every sentence.

## 12.6 Google Places storage rule

Do **not** treat Google Places responses as the permanent database you are building. Google restricts pre-fetching/caching/storage of most Places content except where its terms explicitly permit it; Place IDs have a specific caching/storage exception.

For the hackathon:

- use Places responses transiently for candidate resolution/display;
- you may store the Google Place ID as the external reference;
- store **your own** user-provided description, parsed representation, customer-confirmed latitude/longitude, delivery outcome, and your own aliases as the learning dataset;
- use OpenStreetMap/open municipal data for a persistent external POI corpus where licensing permits.

This separation prevents your long-term Palestinian addressing dataset from depending on copying Google Places content.

---

# 13. Candidate Generation — The Technical Core

This is the part that turns individual POIs into location options.

## 13.1 Important limitation

Google Places can tell you where a named mosque/pharmacy/shop is. It usually cannot know which private home is meant by `جنب الصيدلية`.

Therefore P0 candidates should be interpreted as **candidate geographic anchors/zones**. The customer confirmation closes the final uncertainty.

Historical confirmed deliveries later turn these into increasingly exact destination coordinates.

## 13.2 Step A — Retrieve hypotheses for each landmark

Example:

```text
"صيدلية القدس" → Places results A1, A2, A3
"دوار المنارة" → Places results B1, B2
"جامعة الخليل" → Places results C1, C2
```

Each result becomes:

```python
PlaceHypothesis(
    landmark_name="صيدلية القدس",
    google_place_id="...",
    name="...",
    lat=...,
    lng=...,
    text_match=...
)
```

Use `rapidfuzz` to compare normalized returned names with the extracted landmark name.

## 13.3 Step B — Normalize Arabic names

Before fuzzy matching, normalize only for matching; keep the original for display.

Suggested normalization:

- remove Arabic diacritics
- convert `أ`, `إ`, `آ` → `ا`
- convert `ى` → `ي`
- optionally normalize `ة`/`ه` carefully
- remove tatweel `ـ`
- normalize whitespace
- lowercase Latin text

Do not destructively modify the stored user text.

## 13.4 Step C — Cluster geographically consistent landmarks

If three independently searched landmarks have result combinations that are within the same small geographic area, that combination is more plausible.

Hackathon implementation:

1. Gather all retrieved POI hypotheses.
2. For each hypothesis, find hypotheses from **different extracted landmarks** within a radius such as 1–2 km.
3. Create a cluster.
4. Deduplicate clusters with nearly identical members.
5. Score each cluster.

Use the Haversine distance function; no routing API is required.

```python
from math import radians, sin, cos, sqrt, atan2

def haversine_m(lat1, lon1, lat2, lon2):
    R = 6371000
    p1, p2 = radians(lat1), radians(lat2)
    dp = radians(lat2 - lat1)
    dl = radians(lon2 - lon1)
    a = sin(dp / 2)**2 + cos(p1) * cos(p2) * sin(dl / 2)**2
    return 2 * R * atan2(sqrt(a), sqrt(1 - a))
```

## 13.5 Step D — Produce candidate coordinates

For a cluster with multiple matching landmarks, produce its coordinate as a weighted centroid.

Give more weight to the most destination-specific landmark:

Example specificity weights:

```text
shop/pharmacy/building        1.0
mosque/school                 0.9
roundabout                    0.8
university/hospital campus    0.7
area/city center              0.3
```

Weighted centroid:

```text
candidate_lat = Σ(lat_i × weight_i) / Σ(weight_i)
candidate_lng = Σ(lng_i × weight_i) / Σ(weight_i)
```

For a single-landmark cluster, use that landmark coordinate as the candidate anchor.

This is intentionally approximate until historical delivery data exists.

## 13.6 Step E — Candidate score

Start with a deterministic score, not another LLM.

Suggested P0 components:

```text
30% — number/importance of distinct description landmarks explained
25% — name similarity of matched landmarks
20% — geographic consistency: matched landmarks are close enough
15% — city/area consistency from returned address/context
10% — relation usefulness / destination specificity
```

Example normalized score:

```python
score = (
    0.30 * landmark_coverage +
    0.25 * name_match +
    0.20 * geo_consistency +
    0.15 * context_match +
    0.10 * relation_specificity
)
```

Later add:

```text
historical-match score
successful-delivery count
customer-confirmation count
```

Do not pretend that `after` or `first_right` is fully verified in P0. Correctly understanding it is an NLP achievement, but checking it requires road/intersection topology that can be added later.

---

# 14. Speech-to-Text API — P1

The user says a description in Palestinian Arabic; Flutter records a short file and uploads it to your backend.

## 14.1 OpenAI API call

Endpoint:

```text
POST https://api.openai.com/v1/audio/transcriptions
```

Authorization:

```http
Authorization: Bearer OPENAI_API_KEY
```

File is multipart form data.

Basic cURL:

```bash
curl --request POST \
  --url https://api.openai.com/v1/audio/transcriptions \
  --header "Authorization: Bearer $OPENAI_API_KEY" \
  --form file=@address.m4a \
  --form model=gpt-transcribe
```

For `gpt-transcribe`, use transcription context to help Palestinian place names if needed. The API supports prompt/keywords/language hints.

Backend concept:

```python
with open(audio_path, "rb") as audio_file:
    transcription = client.audio.transcriptions.create(
        model="gpt-transcribe",
        file=audio_file,
        prompt=(
            "Palestinian Arabic delivery address. Expect city, village, "
            "neighborhood, mosque, pharmacy, supermarket, university, "
            "roundabout and local landmark names."
        ),
        extra_body={
            "languages": ["ar"]
        }
    )
```

Do not send both singular `language` and `languages` for `gpt-transcribe`.

## 14.2 Flutter recording behavior

Keep recordings short:

- user presses microphone
- request microphone permission
- record
- user presses stop
- show file is ready
- upload once
- show transcription on processing/confirmation UI

Do not build realtime streaming STT for the hackathon. File transcription is simpler and sufficient.

---

# 15. Flutter Screens — Exact Scope

## Screen 1 — `DescribeLocationScreen`

Contains:

- title: `وين موقعك؟`
- short instruction
- text field, RTL
- example description
- button `حدد موقعي`
- P1 microphone button

State:

```dart
String description;
bool loading;
String? error;
```

On submit:

```text
POST /resolve-text
```

While waiting:

```text
جاري فهم وصف الموقع والبحث عن المعالم...
```

If success → CandidateMapScreen.

If zero candidates → map fallback.

---

## Screen 2 — `CandidateMapScreen`

Inputs:

```dart
ResolveResponse response;
```

Map:

- show all returned candidates
- fit camera bounds around them
- numbered markers 1, 2, 3
- tapping marker updates selected candidate

Below map:

```text
أي موقع هو الأقرب إلك؟
```

Candidate card:

```text
① قرب صيدلية القدس - عين سارة
Score: 88%
Matched: صيدلية القدس، دوار المنارة
```

For presentation, displaying `88% match` is safer language than `88% confidence` unless you have calibrated confidence.

Buttons:

```text
[ تأكيد هذا الموقع ]
[ ولا واحد منهم؟ حدد يدوياً ]
```

---

## Screen 3 — `ConfirmationScreen`

Show:

```text
✅ تم تحديد الموقع

Latitude:  ...
Longitude: ...
```

Buttons:

```text
[ فتح في Google Maps ]
[ مشاركة الموقع ]
[ عنوان جديد ]
```

Google Maps URL:

```text
https://www.google.com/maps/search/?api=1&query=LATITUDE,LONGITUDE
```

Use `url_launcher`.

Maps URLs do not require a separate API key.

---

# 16. Flutter ↔ Backend Connectivity

## Emulator

Android emulator cannot reach your laptop backend using `localhost` because `localhost` points to the emulator itself.

Typical Android emulator host alias:

```text
http://10.0.2.2:8000
```

## Physical phone on same Wi-Fi

Run FastAPI on all interfaces:

```bash
uvicorn main:app --host 0.0.0.0 --port 8000 --reload
```

Find laptop LAN IP, for example:

```text
192.168.1.20
```

Flutter config:

```dart
const backendBaseUrl = 'http://192.168.1.20:8000';
```

The laptop firewall must allow port 8000.

For a public demo on a different network, use a secure tunnel or deploy the backend. Do not make tunnel setup a prerequisite for the first working build.

---

# 17. Data Strategy

You need four categories of data, but only the first three matter initially.

| Data | Purpose | Hackathon target | Priority |
|---|---|---:|---|
| Palestinian language examples | Test NLP parser | 30–100 | Critical |
| Place aliases/spatial vocabulary | Improve parser/search | 30–100 records | Critical |
| Public map/POI data | Candidate coordinates | live Google Places | Critical |
| Confirmed description→GPS pairs | Future exact resolution | collect during demo/pilot | Very high value |
| Geotagged photos | Visual disambiguation | optional | Later |

---

# 18. Confirmed Delivery Dataset — The Long-Term Moat

Once `/confirm` exists, store every successful resolution with consent and without unnecessary personally identifying information.

Suggested SQLite schema:

```sql
CREATE TABLE resolutions (
    id TEXT PRIMARY KEY,
    original_text TEXT NOT NULL,
    transcription TEXT,
    parsed_json TEXT NOT NULL,
    created_at TEXT NOT NULL
);

CREATE TABLE confirmations (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    resolution_id TEXT NOT NULL,
    candidate_id TEXT,
    latitude REAL NOT NULL,
    longitude REAL NOT NULL,
    was_candidate INTEGER NOT NULL,
    successful_delivery INTEGER,
    created_at TEXT NOT NULL,
    FOREIGN KEY(resolution_id) REFERENCES resolutions(id)
);

CREATE TABLE place_aliases (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    alias TEXT NOT NULL,
    canonical_name TEXT NOT NULL,
    latitude REAL,
    longitude REAL,
    evidence_count INTEGER DEFAULT 1
);
```

Long-term record concept:

```json
{
  "description": "ورا مسجد الأنصار عند دخلة الصيدلية",
  "parsed": {
    "landmarks": ["مسجد الأنصار", "الصيدلية"],
    "relations": ["behind", "near"]
  },
  "confirmed_coordinate": [31.0, 35.0],
  "successful_delivery": true
}
```

Future query:

```text
new description
    ↓
retrieve similar previous descriptions
    ↓
their confirmed coordinates become candidate hypotheses
    ↓
combine with map candidates
```

This is how the system eventually understands informal expressions that public maps do not.

---

# 19. Optional OpenStreetMap Data Layer — After Core Demo

Do not block the MVP on OSM ingestion.

Use it later to create a persistent Palestinian POI layer that you control.

Two practical ways:

## Option A — Overpass API for a small area

Endpoint commonly used for small queries:

```text
POST https://overpass-api.de/api/interpreter
```

Use a bounding box around only the demo city/area, not all Palestine.

Template query:

```text
[out:json][timeout:30];
(
  nwr["amenity"](SOUTH,WEST,NORTH,EAST);
  nwr["shop"](SOUTH,WEST,NORTH,EAST);
  nwr["tourism"](SOUTH,WEST,NORTH,EAST);
  nwr["name"](SOUTH,WEST,NORTH,EAST);
);
out center tags;
```

Filter in your script to useful categories only.

Public Overpass servers are shared infrastructure. Keep queries small and cache your own extracted results.

## Option B — Geofabrik regional extract

For a larger persistent dataset, download the current Israel-and-Palestine OSM `.osm.pbf` extract and process it offline later.

Do **not** add this processing pipeline before the P0 demo works.

Suggested persistent local place schema:

```text
place_id
source
source_id
name_ar
name_en
normalized_name
aliases_json
category
city
area
latitude
longitude
```

Use OSM as your persistent open data layer; use Google Places as live retrieval. Follow each provider's terms and attribution/storage rules.

---

# 20. Historical Retrieval — P1/P2

Before Google Places search, query your own confirmed location database.

Fast hackathon version:

1. Normalize new text.
2. Fuzzy compare with previous descriptions using RapidFuzz.
3. If similarity exceeds a threshold, add the confirmed GPS as a candidate.
4. Increase candidate score if multiple successful historical descriptions point to the same small area.

Later, replace lexical matching with multilingual embeddings.

Do not add a vector database during the first build unless the rest of the system is already complete.

---

# 21. Photo Feature — P2

Purpose: **extract additional location clues**, not magically geolocate a generic building.

Input examples:

- store sign
- pharmacy sign
- mosque sign
- school sign
- visible road/roundabout landmark

Preferred flow:

```text
photo
 ↓
vision/OCR model
 ↓
visible landmark names + types
 ↓
merge with voice/text ParsedAddress
 ↓
rerun same Places search and ranking
```

Do not create a second independent geolocation pipeline.

A possible local model after the core demo is a small Qwen vision-language model through Ollama. Treat it as experimental and test Arabic sign recognition before depending on it.

---

# 22. Smart Clarification — P2

Only build after three-pin flow works.

If the top two candidate clusters are close in score, generate a clarification from **known differences between them**.

Example:

```text
Candidate A contains a place named "مدرسة ابن رشد" nearby.
Candidate B does not.
```

Question:

```text
المكان اللي قصدك عنه قريب من مدرسة ابن رشد؟
```

For the first version, use deterministic question templates rather than another agentic loop.

---

# 23. Routing — Future, Not MVP

Once a final coordinate is confirmed, the fastest current action is to open that coordinate in Google Maps using Maps URLs.

Do not implement turn-by-turn routing inside Flutter for P0.

Future options:

- Google Routes API
- Google Navigation SDK / Flutter navigation integration
- OSM routing engine such as OSRM
- custom road/checkpoint constraints

The addressing engine and routing engine should remain separate services.

---

# 24. Phase Plan — Ordered So Every Stage Is Demoable

## PHASE 0 — Freeze contracts and create fake demo

### Goal

Flutter looks like the product before AI exists.

### Tasks

1. Create `docs/API_CONTRACT.md` from Section 9.
2. Add Flutter packages:

```bash
flutter pub add google_maps_flutter http url_launcher
```

3. Create the three screens.
4. Hard-code three candidate coordinates.
5. Display markers.
6. Select marker/card.
7. Confirm coordinate.
8. Open selected coordinate in Google Maps.

### Definition of done

You can demonstrate:

```text
input screen → map with 3 pins → select → final coordinate
```

even if every candidate is fake.

**If everything fails later, this is still a UI/product demo.**

---

## PHASE 1 — Local NLP parser

### Goal

Text becomes correct structured JSON without any Google API.

### Tasks

1. Install Ollama.
2. Pull `qwen3:4b-instruct-2507-q4_K_M` (or `qwen3:4b` with thinking disabled if necessary).
3. Implement Pydantic schemas.
4. Write parser system prompt.
5. Implement `nlp/parser.py`.
6. Create `/health`.
7. Create temporary `/parse-debug` route if useful.
8. Create at least 20 local address test examples.

### Test manually

Input:

```text
اه انا بالخليل عين ساره يعني بعد دوار المنارة جنب صيدليه القدس
```

Expected concepts:

```text
city = الخليل
area = عين سارة
landmarks = دوار المنارة, صيدلية القدس
relations = after, near
```

### Definition of done

At least 80% of your small hand-reviewed test set has correct critical entities/relations. Do not over-optimize rare edge cases yet.

---

## PHASE 2 — Google Places retrieval

### Goal

Each parsed landmark produces real place candidates and coordinates.

### Tasks

1. Enable Places API (New).
2. Create server API key.
3. Test endpoint using cURL.
4. Implement query builder.
5. Implement `google_places.py`.
6. Return only needed fields.
7. Normalize Google responses into internal `PlaceHypothesis` objects.
8. Limit number of requests.

### Definition of done

Given:

```text
صيدلية / جامعة / مسجد / دوار + city
```

you can print valid latitude/longitude results from Python.

---

## PHASE 3 — Candidate clustering and ranking

### Goal

Multiple landmark searches become three useful geographic options.

### Tasks

1. Arabic/name normalization.
2. RapidFuzz name score.
3. Haversine distance.
4. Cross-landmark proximity clusters.
5. Weighted centroids.
6. Deterministic ranking.
7. Deduplicate candidate coordinates within roughly 50–100 m.
8. Return top 3.

### Definition of done

`POST /resolve-text` returns real candidates.

This is the **core AI/geospatial MVP milestone**.

---

## PHASE 4 — Connect Flutter to real backend

### Goal

Remove hard-coded candidates.

### Tasks

1. Implement `SmartAddressApi.resolveText()`.
2. Parse JSON response.
3. Add loading state.
4. Add error state.
5. Send response to candidate map screen.
6. Fit map to real coordinates.
7. Confirm selected coordinate.

### Definition of done

You can type a Palestinian descriptive address into Flutter and get three real pins.

**If time is nearly finished: polish and stop here.**

---

## PHASE 5 — Voice

### Goal

Replace typing with the natural customer behavior.

### Tasks

1. Add `record`, `path_provider`, `permission_handler`.
2. Request microphone permission.
3. Record M4A/WAV.
4. Upload multipart to `/resolve-audio`.
5. Backend calls OpenAI transcription.
6. Display transcript.
7. Feed transcript into existing text resolution function.

### Definition of done

```text
voice → transcript → local NLP → Places → 3 pins
```

This is the preferred final hackathon demonstration.

---

## PHASE 6 — Confirmation memory

### Goal

Show that every successful delivery improves future resolution.

### Tasks

1. Create SQLite tables.
2. Store every resolution.
3. Implement `/confirm`.
4. Store final GPS.
5. Add simple fuzzy retrieval over historical descriptions.
6. Insert matching historical coordinates into candidate list.

### Demo trick

First run:

```text
"ورا مسجد الأنصار عند دخلة الصيدلية"
```

Confirm a location.

Second run with similar wording:

```text
"عند دخلة الصيدلية ورا الجامع"
```

Show the previously confirmed area now ranks higher.

This communicates the project's long-term value very effectively.

---

## PHASE 7 — Photo

Only now add image input and landmark extraction.

If it destabilizes the app, remove it from live demo and present it as roadmap.

---

## PHASE 8 — Operational features

After hackathon:

- company integration API
- WhatsApp Business messages
- driver app mode
- delivery analytics
- failed-delivery data
- route optimization
- closures/checkpoint feeds
- offline caches
- model fine-tuning

---

# 25. Parallel Agent Work Plan

Run agents in parallel only where contracts isolate their work.

## Agent A — Flutter shell

Give it:

```text
Work only in Flutter UI/models/services. Implement the three-screen Arabic RTL flow using mock candidates. Add Google Maps, candidate marker selection, confirmation, and Google Maps URL launching. Do not implement backend code. Follow docs/API_CONTRACT.md exactly and do not rename fields.
```

Deliverable:

```text
working Phase 0
```

---

## Agent B — Local NLP backend

Prompt:

```text
Implement backend/models/schemas.py and backend/nlp/*. Use FastAPI + Ollama qwen3:4b-instruct-2507-q4_K_M (fallback: qwen3:4b with think=false). Parse Palestinian Arabic descriptive addresses into the exact ParsedAddress schema. Use Ollama structured JSON schema output. Do not call Google APIs. Add tests for dialect, fillers, spelling variation, landmarks and spatial relations. Do not change docs/API_CONTRACT.md.
```

Deliverable:

```text
text → ParsedAddress
```

---

## Agent C — Google retrieval + ranker

Prompt:

```text
Implement backend/geo/*. Input is ParsedAddress only. Build focused Google Places Text Search queries, normalize returned places, compute name similarity, geographic clusters, weighted centroids and deterministic candidate scores. Return at most 3 CandidateLocation objects. Do not implement Flutter or NLP. Mock Google API in unit tests. Do not change the API contract.
```

Deliverable:

```text
ParsedAddress → 3 coordinates
```

---

## Agent D — Data/test agent

Prompt:

```text
Create palestinian_spatial_terms.json, place_aliases.json for the chosen demo area, and evaluation.jsonl with realistic Palestinian delivery descriptions. Include dialect, spelling errors, no punctuation, fillers, English/Arabic mixing and spatial relations. Do not fabricate GPS coordinates for evaluation unless they are manually verified.
```

Deliverable:

```text
parser/evaluation data
```

---

## Agent E — Voice after MVP

Prompt:

```text
Implement Flutter short audio recording and backend multipart upload. Implement /resolve-audio by calling OpenAI file transcription and then invoking the existing resolve_text function. Do not alter NLP, candidate ranking or API response fields.
```

---

## Agent F — Integration engineer

Use only when A/B/C have working pieces.

Prompt:

```text
Act as integration engineer. The API contract is frozen. Connect Flutter to FastAPI, fix compile/runtime/schema/CORS/network errors, and test the complete text flow. Do not redesign architecture, rename endpoints, or add features.
```

---

# 26. Testing Plan

## Unit test 1 — NLP

For each test example compare:

- city exact/normalized match
- area match
- landmark recall
- relation recall

Do not use exact full-JSON string equality when order is irrelevant.

## Unit test 2 — geographic functions

Test:

- Haversine known distances
- Arabic normalization
- fuzzy name matching
- clustering
- duplicate removal
- score range 0–1

## Integration test 1

```text
POST /resolve-text
```

must return within a reasonable demo latency and valid coordinates.

## Integration test 2

Turn off Ollama and confirm `/health` reports failure clearly.

## Integration test 3

Use an invalid Google key and confirm Flutter shows a useful error, not a crash.

## Flutter test checklist

- map loads
- no blank grey map
- candidates visible
- marker tap selects card
- card tap selects marker
- confirmation disabled before selection
- Google Maps opens selected coordinate
- RTL text renders correctly
- back navigation works

---

# 27. Evaluation Metrics

Do not report arbitrary model confidence as product accuracy.

For a small manually verified evaluation set, track:

## NLP metrics

```text
City accuracy
Area accuracy
Landmark recall
Relation recall
```

## Location metrics

If true GPS is available:

```text
Top-1 @ 100 m
Top-3 @ 100 m
Top-1 @ 250 m
Top-3 @ 250 m
```

A candidate counts as correct if its Haversine distance from the true coordinate is within the threshold.

Primary product KPI:

```text
% of deliveries resolved without a confirmation phone call
```

Also useful:

```text
average resolution time
number of clarification interactions
failed delivery rate
```

For the hackathon, do not claim a 90% location accuracy unless you actually measure it on held-out descriptions.

---

# 28. Demo Script

Use one rehearsed example where map data is known to work.

## Step 1

Show the existing problem:

```text
"الخليل، عين سارة، بعد دوار المنارة، باتجاه الجامعة، جنب صيدلية ..."
```

Explain that this is meaningful to a local driver but not a standardized address.

## Step 2 — Voice

Record the description.

## Step 3 — Show transcript

Display the STT text briefly.

## Step 4 — Show AI understanding

Optional processing display:

```text
المدينة: الخليل
المنطقة: عين سارة
المعالم: ...
```

## Step 5 — Map

Show 3 candidates.

Explain:

```text
The AI does not invent a GPS point. It retrieves real landmarks, combines the geographic evidence, and ranks candidate areas.
```

## Step 6

Tap correct candidate.

## Step 7

Show exact final coordinate and open Google Maps.

## Step 8 — if Phase 6 exists

Explain that the confirmation is stored, so the next delivery can recognize informal local descriptions not represented in standard maps.

---

# 29. Failure Handling for the Live Demo

Build these safeguards before visual polish.

## Ollama fails

Flutter message:

```text
تعذر تحليل الوصف. حاول مرة أخرى أو حدد الموقع يدوياً.
```

## Google returns zero places

Show manual-map fallback.

## Only one good candidate

Return one candidate; UI must support 1–3, not assume exactly 3.

## Candidate spread is huge

Do not auto-zoom all of Palestine. If points are extremely far apart, show cards first or cap map zoom/bounds.

## STT fails

Keep transcript editable before continuing, or allow the user to type instead.

## Internet fails

You cannot guarantee Google Places/Google Maps rendering. Keep screenshots/video of a successful run for the presentation, but the actual app should report connectivity failure cleanly.

---

# 30. Security and Privacy

For the prototype:

- do not store customer names or phone numbers unless absolutely needed
- store only address text + parsed data + confirmed coordinates for test users who consent
- do not log OpenAI/Google API keys
- do not return server API keys to Flutter
- do not commit `.env`
- do not expose Ollama port publicly
- if using a public tunnel, expose FastAPI only, not Ollama

Production later needs:

- authentication between delivery company and backend
- retention policy for precise location data
- user consent
- encryption in transit and at rest
- audit access
- deletion mechanism

---

# 31. Practical First Working Session Checklist

Execute in this exact order.

- [ ] Create `docs/API_CONTRACT.md`.
- [ ] `flutter pub add google_maps_flutter http url_launcher`.
- [ ] Configure Maps SDK API key.
- [ ] Render a map.
- [ ] Add 3 fake markers.
- [ ] Select one marker.
- [ ] Open selected coordinate using Google Maps URL.
- [ ] Create `backend/`.
- [ ] Create virtual environment.
- [ ] Install FastAPI dependencies.
- [ ] Run `ollama pull qwen3:4b`.
- [ ] Implement `/health`.
- [ ] Implement Pydantic NLP schemas.
- [ ] Implement local NLP parser.
- [ ] Test parser against 20 sample descriptions.
- [ ] Enable Places API (New).
- [ ] Test Places Text Search with cURL.
- [ ] Implement Google query builder.
- [ ] Implement candidate clustering/ranking.
- [ ] Implement `/resolve-text`.
- [ ] Test `/resolve-text` using curl/Postman.
- [ ] Connect Flutter to `/resolve-text`.
- [ ] Remove mock candidates.
- [ ] Test full text → 3 pins flow.
- [ ] **STOP AND SAVE A DEMO VIDEO.**
- [ ] Add voice only now.
- [ ] Add SQLite confirmation memory only after voice works.
- [ ] Add photo only if everything above is stable.

---

# 32. Configuration Values to Centralize

Do not scatter magic numbers.

Backend config:

```python
MAX_LANDMARKS_TO_SEARCH = 3
MAX_RESULTS_PER_QUERY = 5
CLUSTER_RADIUS_METERS = 1500
CANDIDATE_DEDUP_RADIUS_METERS = 75
MAX_CANDIDATES = 3
HISTORICAL_MATCH_THRESHOLD = 85  # RapidFuzz score; P1
```

These values are starting points, not truths. Tune them against your chosen demo city.

Flutter config:

```dart
const backendBaseUrl = '...';
const defaultMapZoom = 13.0;
```

---

# 33. Future Model/Data Roadmap

After obtaining real delivery data:

## Stage 1

Continue using local Qwen parser + retrieval database.

## Stage 2

Create labeled Palestinian address NER/relation dataset from reviewed production descriptions.

## Stage 3

Fine-tune a smaller Arabic/dialect model for:

```text
CITY
AREA
LANDMARK
POI
SPATIAL_RELATION
```

Keep Qwen as fallback for unusual language if needed.

## Stage 4

Add semantic retrieval over historical descriptions.

## Stage 5

Use successful delivery traces and road topology to understand:

```text
after roundabout
first right
toward university
```

at route level rather than only language level.

---

# 34. Final Product Pitch

A concise technical description:

> The system converts Palestinian natural-language delivery descriptions into structured spatial information using a local NLP model. It resolves the extracted landmarks against real geographic data, combines and ranks geographically consistent hypotheses, and presents the customer with the most likely map coordinates. The customer's confirmation creates a reusable description-to-location record, allowing the system to gradually build a Palestinian informal-address knowledge layer from successful deliveries.

Core pipeline:

```text
DESCRIBE → UNDERSTAND → RETRIEVE → RANK → CONFIRM → REMEMBER
```

The innovation is not merely speech recognition and not merely Google Maps search. It is the **translation layer between Palestinian human location language and machine-usable geographic coordinates**, with confirmation data continuously filling gaps in formal map addressing.

---

# 35. Official/Primary Technical References Checked for This Plan

The implementation details above were aligned against the current documentation on 2026-08-14.

- Google Places API (New), Text Search:
  https://developers.google.com/maps/documentation/places/web-service/text-search

- Google Maps for Flutter setup:
  https://developers.google.com/maps/flutter-package/config

- Google Maps Platform API-key security guidance:
  https://developers.google.com/maps/api-security-best-practices

- Google Maps URLs:
  https://developers.google.com/maps/documentation/urls/get-started

- Ollama Structured Outputs:
  https://docs.ollama.com/capabilities/structured-outputs

- Ollama Qwen3 4B model:
  https://ollama.com/library/qwen3:4b

- OpenAI file transcription guide:
  https://developers.openai.com/api/docs/guides/speech-to-text

- OpenAI Audio Transcriptions API:
  https://developers.openai.com/api/reference/resources/audio/subresources/transcriptions/methods/create

- OpenStreetMap Overpass API information:
  https://wiki.openstreetmap.org/wiki/Overpass_API

- Geofabrik Israel and Palestine OpenStreetMap extract:
  https://download.geofabrik.de/asia/israel-and-palestine.html

---

## Immediate Next Action

Do **Phase 0 first**. Do not install or debug Ollama until the Flutter app can already show and select three fake pins. Once Phase 0 is stable, have separate agents build Phase 1 and Phase 2/3 against the frozen API contract while you keep the Flutter branch stable.
