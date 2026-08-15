from __future__ import annotations
import uuid
import smtplib
from email.mime.text import MIMEText
from fastapi import FastAPI, HTTPException
from fastapi.middleware.cors import CORSMiddleware
from pydantic import BaseModel

from .models.schemas import (
    ResolveTextRequest,
    ResolveResponse,
    HealthResponse,
)
from .nlp.parser import parse_address
from .geo.candidate_generator import generate_candidates
from .config import settings

"""
Weinak Smart Address API
========================
FastAPI application that converts Palestinian Arabic address descriptions
into ranked GPS candidates using a two-stage pipeline:

  1. NLP  — Gemini 3.6-flash extracts landmarks and spatial relations from
             free-form Arabic text (see nlp/parser.py).
  2. Geo  — RapidFuzz fuzzy-matches extracted landmarks against a local OSM
             dataset (Ramallah/Al-Bireh, 715 entries), clusters geographically
             consistent hits, and ranks them by a composite confidence score
             (see geo/candidate_generator.py).

Endpoints
---------
GET  /health            — liveness check
POST /resolve-text      — main address → candidates pipeline
POST /send-location-email — sends confirmed location to a fixed recipient
"""

app = FastAPI(title="Weinak Smart Address API")

app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],  # tighten to your frontend origin in production
    allow_methods=["*"],
    allow_headers=["*"],
)


@app.get("/health", response_model=HealthResponse)
async def health() -> HealthResponse:
    gemini_ok = bool(settings.gemini_api_key)
    return HealthResponse(status="ok", ollama=gemini_ok)


class SendLocationEmailRequest(BaseModel):
    label: str
    latitude: float
    longitude: float


@app.post("/send-location-email")
async def send_location_email(req: SendLocationEmailRequest) -> dict:
    if not settings.email_sender or not settings.email_app_password:
        raise HTTPException(status_code=503, detail="Email not configured")

    maps_link = f"https://www.google.com/maps/search/?api=1&query={req.latitude},{req.longitude}"
    body = (
        f"موقعي:\n{req.label}\n\n"
        f"الإحداثيات: {req.latitude:.6f}, {req.longitude:.6f}\n\n"
        f"{maps_link}"
    )
    msg = MIMEText(body, "plain", "utf-8")
    msg["Subject"] = f"📍 موقعي - {req.label}"
    msg["From"] = settings.email_sender
    msg["To"] = settings.email_recipient

    with smtplib.SMTP_SSL("smtp.gmail.com", 465) as smtp:
        smtp.login(settings.email_sender, settings.email_app_password)
        smtp.send_message(msg)

    return {"status": "sent"}


@app.post("/resolve-text", response_model=ResolveResponse)
async def resolve_text(req: ResolveTextRequest) -> ResolveResponse:
    resolution_id = str(uuid.uuid4())
    parsed = await parse_address(req.text)
    candidates = await generate_candidates(parsed)
    return ResolveResponse(
        resolution_id=resolution_id,
        input_text=req.text,
        parsed=parsed,
        candidates=candidates,
    )
