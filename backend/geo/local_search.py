"""
Local fuzzy search over the Ramallah/Al-Bireh OSM dataset.

Replaces Google Places API with an offline-first approach:
- Dataset: backend/data/ramallah_al_bireh_locations_ar.json (715 locations)
- Matching: RapidFuzz max(partial_ratio, token_set_ratio) on normalized Arabic
- Category filtering: Gemini landmark type → allowed OSM categories
- Caching: dataset and pre-computed normalized names are loaded once per process

Typical call: search_local("بنك فلسطين", "bank", top_k=8)
"""
from __future__ import annotations
import json
from dataclasses import dataclass
from pathlib import Path
from rapidfuzz import fuzz, process
from .normalization import normalize_arabic

_DATA_FILE = Path(__file__).parent.parent / "data" / "ramallah_al_bireh_locations_ar.json"

# Map Gemini landmark types → dataset categories we accept
_TYPE_TO_CATEGORIES: dict[str, list[str]] = {
    "mosque":       ["mosque", "place_of_worship", "church"],
    "church":       ["church", "place_of_worship"],
    "school":       ["education"],
    "university":   ["education"],
    "hospital":     ["health"],
    "pharmacy":     ["health", "shop"],
    "supermarket":  ["shop", "market"],
    "shop":         ["shop", "market", "food"],
    "restaurant":   ["food"],
    "bank":         ["bank"],
    "gas_station":  ["fuel_station"],
    "roundabout":   ["roundabout"],
    "government":   ["public_service"],
    "other":        [],   # empty = search all categories
}


@dataclass
class LocalResult:
    name_ar: str
    category: str
    loc_type: str
    lat: float
    lng: float
    name_score: float      # 0–100 rapidfuzz score
    landmark_name: str     # the name we searched for
    landmark_type: str     # Gemini landmark type


# ── Module-level cache ────────────────────────────────────────────────────────

_locations: list[dict] | None = None
# Pre-computed normalized name for each location (same index as _locations)
_norm_names: list[str] | None = None


def _load() -> tuple[list[dict], list[str]]:
    global _locations, _norm_names
    if _locations is None:
        with open(_DATA_FILE, encoding="utf-8") as f:
            _locations = json.load(f)["locations"]
        _norm_names = [normalize_arabic(loc.get("name_ar", "")) for loc in _locations]
    return _locations, _norm_names  # type: ignore[return-value]


# ── Public API ────────────────────────────────────────────────────────────────

def _best_score(query_norm: str, name_norm: str) -> float:
    """
    Combine partial_ratio and token_set_ratio to handle:
    - substring matches (partial_ratio)
    - word-order / partial-word-set matches (token_set_ratio)
    """
    pr = fuzz.partial_ratio(query_norm, name_norm)
    tsr = fuzz.token_set_ratio(query_norm, name_norm)
    return max(pr, tsr)


def search_local(
    landmark_name: str,
    landmark_type: str,
    top_k: int = 8,
    min_score: float = 45,
) -> list[LocalResult]:
    """
    Fuzzy-search the local OSM dataset for a landmark name.
    Returns up to top_k results sorted by match score descending.
    """
    locations, norm_names = _load()
    allowed_cats = _TYPE_TO_CATEGORIES.get(landmark_type, [])
    norm_query = normalize_arabic(landmark_name)

    results: list[LocalResult] = []

    for loc, norm_name in zip(locations, norm_names):
        # Category filter (skip if we have a preference and it doesn't match)
        if allowed_cats and loc.get("category") not in allowed_cats:
            continue

        name_ar = loc.get("name_ar", "")
        if not name_ar:
            continue

        score = _best_score(norm_query, norm_name)

        # Also check aliases
        for alias in loc.get("aliases", []):
            alias_score = _best_score(norm_query, normalize_arabic(alias))
            if alias_score > score:
                score = alias_score

        if score < min_score:
            continue

        results.append(
            LocalResult(
                name_ar=name_ar,
                category=loc.get("category", ""),
                loc_type=loc.get("type", ""),
                lat=loc["latitude"],
                lng=loc["longitude"],
                name_score=score,
                landmark_name=landmark_name,
                landmark_type=landmark_type,
            )
        )

    results.sort(key=lambda r: r.name_score, reverse=True)
    return results[:top_k]
