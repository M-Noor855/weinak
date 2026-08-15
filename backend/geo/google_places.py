from __future__ import annotations
from dataclasses import dataclass
import httpx
from ..config import settings


PLACES_URL = "https://places.googleapis.com/v1/places:searchText"
FIELD_MASK = (
    "places.id,places.displayName,places.formattedAddress,"
    "places.location,places.types"
)


@dataclass
class PlaceResult:
    place_id: str
    name: str
    address: str
    lat: float
    lng: float
    types: list[str]


async def search_place(query: str) -> list[PlaceResult]:
    headers = {
        "Content-Type": "application/json",
        "X-Goog-Api-Key": settings.google_places_api_key,
        "X-Goog-FieldMask": FIELD_MASK,
    }
    body = {
        "textQuery": query,
        "languageCode": "ar",
        "regionCode": "PS",
        "pageSize": settings.max_results_per_query,
    }

    async with httpx.AsyncClient(timeout=15) as client:
        resp = await client.post(PLACES_URL, headers=headers, json=body)
        resp.raise_for_status()

    places = resp.json().get("places", [])
    results: list[PlaceResult] = []
    for p in places[: settings.max_results_per_query]:
        loc = p.get("location", {})
        results.append(
            PlaceResult(
                place_id=p.get("id", ""),
                name=p.get("displayName", {}).get("text", ""),
                address=p.get("formattedAddress", ""),
                lat=loc.get("latitude", 0.0),
                lng=loc.get("longitude", 0.0),
                types=p.get("types", []),
            )
        )
    return results


def build_query(landmark_name: str, area: str | None, city: str | None) -> str:
    parts = [p for p in [landmark_name, area, city, "فلسطين"] if p]
    return " ".join(parts)
