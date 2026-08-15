from __future__ import annotations
from typing import Literal
from pydantic import BaseModel


LandmarkType = Literal[
    "mosque", "church", "school", "university", "hospital",
    "pharmacy", "supermarket", "shop", "restaurant", "bank",
    "gas_station", "roundabout", "road", "government", "other",
]

RelationType = Literal[
    "near", "opposite", "behind", "before", "after", "toward",
    "first_right", "first_left", "second_right", "second_left",
    "between", "uphill", "downhill", "unknown",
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


# ── API request/response ──────────────────────────────────────────────────────

class ResolveTextRequest(BaseModel):
    text: str


class CandidateLocation(BaseModel):
    id: str
    label: str
    latitude: float
    longitude: float
    score: float
    matched_landmarks: list[str] = []
    source: str = ""


class ResolveResponse(BaseModel):
    resolution_id: str
    input_text: str
    parsed: ParsedAddress
    candidates: list[CandidateLocation]
    transcription: str | None = None  # only for /resolve-audio


class ConfirmRequest(BaseModel):
    resolution_id: str
    candidate_id: str | None
    confirmed_latitude: float
    confirmed_longitude: float
    was_candidate: bool


class HealthResponse(BaseModel):
    status: str
    ollama: bool
