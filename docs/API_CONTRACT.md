# API Contract — Weinak Smart Address

**FROZEN. Do not rename fields or endpoints.**

All endpoints served by the FastAPI backend.

---

## GET /health

Response:
```json
{ "status": "ok", "ollama": true }
```

---

## POST /resolve-text

Request:
```json
{ "text": "أنا بالخليل عين سارة بعد دوار المنارة جنب صيدلية القدس" }
```

Response:
```json
{
  "resolution_id": "bcb690cc-...",
  "input_text": "...",
  "parsed": {
    "city": "الخليل",
    "area": "عين سارة",
    "landmarks": [
      { "raw_name": "دوار المنارة", "normalized_name": "دوار المنارة", "type": "roundabout" },
      { "raw_name": "صيدلية القدس", "normalized_name": "صيدلية القدس", "type": "pharmacy" }
    ],
    "relations": [
      { "type": "after", "target": "دوار المنارة" },
      { "type": "near",  "target": "صيدلية القدس" }
    ]
  },
  "candidates": [
    {
      "id": "candidate_1",
      "label": "قرب صيدلية القدس - عين سارة",
      "latitude": 31.5264,
      "longitude": 35.1039,
      "score": 0.88,
      "matched_landmarks": ["صيدلية القدس", "دوار المنارة"],
      "source": "google_places_cluster"
    }
  ]
}
```

Rules:
- `candidates` is always a list (1–3 items, never more than 3).
- `score` is 0–1.
- Empty `candidates` list → Flutter shows manual-map fallback.

---

## POST /resolve-audio  [P1]

Request: `multipart/form-data`, field `audio=<file>`

Response: same schema as `/resolve-text` plus `"transcription": "..."`

---

## POST /confirm  [P1]

Request:
```json
{
  "resolution_id": "bcb690cc-...",
  "candidate_id": "candidate_1",
  "confirmed_latitude": 31.5264,
  "confirmed_longitude": 35.1039,
  "was_candidate": true
}
```

Manual pin (no candidate selected):
```json
{
  "resolution_id": "bcb690cc-...",
  "candidate_id": null,
  "confirmed_latitude": 31.5264,
  "confirmed_longitude": 35.1039,
  "was_candidate": false
}
```
