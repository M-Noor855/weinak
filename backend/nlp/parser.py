"""
Address NLP parser — wraps the Gemini REST API to extract structured
location data from free-form Palestinian Arabic text.

Why direct HTTP instead of the google-genai SDK?
  The SDK had DNS resolution failures in this environment. Direct httpx calls
  to generativelanguage.googleapis.com/v1beta are more reliable.

Why a flat hardcoded schema instead of Pydantic's model_json_schema()?
  Gemini rejects JSON schemas that contain $ref or $defs (standard Pydantic
  output). The schema below is intentionally flat.

Output: ParsedAddress with city, area, landmarks (name + type), and spatial
relations (near / opposite / behind / …).
"""
from __future__ import annotations
import json
import httpx
from ..models.schemas import ParsedAddress
from .prompt import SYSTEM_PROMPT
from ..config import settings

_GEMINI_URL = (
    "https://generativelanguage.googleapis.com/v1beta/models"
    "/{model}:generateContent?key={key}"
)

# Gemini requires a flat schema — no $ref or $defs allowed.
_RESPONSE_SCHEMA = {
    "type": "object",
    "properties": {
        "city": {"type": "string", "nullable": True},
        "area": {"type": "string", "nullable": True},
        "landmarks": {
            "type": "array",
            "items": {
                "type": "object",
                "properties": {
                    "raw_name":        {"type": "string"},
                    "normalized_name": {"type": "string"},
                    "type": {
                        "type": "string",
                        "enum": [
                            "mosque", "church", "school", "university",
                            "hospital", "pharmacy", "supermarket", "shop",
                            "restaurant", "bank", "gas_station", "roundabout",
                            "road", "government", "other",
                        ],
                    },
                },
                "required": ["raw_name", "normalized_name", "type"],
            },
        },
        "relations": {
            "type": "array",
            "items": {
                "type": "object",
                "properties": {
                    "type": {
                        "type": "string",
                        "enum": [
                            "near", "opposite", "behind", "before", "after",
                            "toward", "first_right", "first_left",
                            "second_right", "second_left", "between",
                            "uphill", "downhill", "unknown",
                        ],
                    },
                    "target": {"type": "string", "nullable": True},
                },
                "required": ["type"],
            },
        },
    },
    "required": ["city", "area", "landmarks", "relations"],
}


async def parse_address(text: str) -> ParsedAddress:
    payload = {
        "system_instruction": {"parts": [{"text": SYSTEM_PROMPT}]},
        "contents": [{"parts": [{"text": text}]}],
        "generationConfig": {
            "temperature": 0,
            "responseMimeType": "application/json",
            "responseSchema": _RESPONSE_SCHEMA,
        },
    }

    url = _GEMINI_URL.format(
        model=settings.gemini_model,
        key=settings.gemini_api_key,
    )

    async with httpx.AsyncClient(timeout=30) as client:
        resp = await client.post(url, json=payload)
        resp.raise_for_status()

    raw = resp.json()["candidates"][0]["content"]["parts"][0]["text"]
    return ParsedAddress.model_validate_json(raw)
