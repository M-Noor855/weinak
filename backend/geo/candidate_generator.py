"""
Candidate generator — converts parsed address landmarks into ranked GPS candidates.

Pipeline
--------
1. For each landmark extracted by Gemini, run a fuzzy local search (top 8 hits).
2. Cluster all hits within `cluster_radius_meters` (default 800 m) using a
   greedy nearest-neighbour approach. Each cluster's position is the weighted
   centroid (weight = landmark specificity).
3. Score each cluster with a weighted combination of:
   - landmark_coverage  (35%) — fraction of input landmarks present in cluster
   - name_match         (30%) — average RapidFuzz score of hits in cluster
   - geo_consistency    (20%) — cluster compactness (tight = high score)
   - relation_specificity (15%) — average specificity of landmark types
4. Deduplicate candidates closer than `candidate_dedup_radius_meters` (100 m).
5. Return top `max_candidates` (default 3) as CandidateLocation objects.
"""
from __future__ import annotations
from math import radians, sin, cos, sqrt, atan2

from ..models.schemas import ParsedAddress, CandidateLocation
from ..config import settings
from .local_search import search_local, LocalResult

# ── Specificity weights ───────────────────────────────────────────────────────

_SPECIFICITY: dict[str, float] = {
    "pharmacy": 1.0, "shop": 1.0,
    "mosque": 0.9, "church": 0.9, "school": 0.9,
    "roundabout": 0.8,
    "university": 0.7, "hospital": 0.7,
    "other": 0.5,
}


def _specificity(landmark_type: str) -> float:
    return _SPECIFICITY.get(landmark_type, 0.5)


# ── Haversine ─────────────────────────────────────────────────────────────────

def haversine_m(lat1: float, lon1: float, lat2: float, lon2: float) -> float:
    R = 6_371_000
    p1, p2 = radians(lat1), radians(lat2)
    dp, dl = radians(lat2 - lat1), radians(lon2 - lon1)
    a = sin(dp / 2) ** 2 + cos(p1) * cos(p2) * sin(dl / 2) ** 2
    return 2 * R * atan2(sqrt(a), sqrt(1 - a))


# ── Main entry point ──────────────────────────────────────────────────────────

async def generate_candidates(parsed: ParsedAddress) -> list[CandidateLocation]:
    landmarks = parsed.landmarks[: settings.max_landmarks_to_search]
    if not landmarks:
        return []

    # Gather all local search hits
    all_hits: list[LocalResult] = []
    for lm in landmarks:
        hits = search_local(lm.normalized_name, lm.type, top_k=5)
        all_hits.extend(hits)

    if not all_hits:
        return []

    # Cluster geographically consistent hits
    clusters = _cluster(all_hits)

    # Score and sort
    clusters.sort(key=lambda c: c["score"], reverse=True)

    # Deduplicate very close candidates
    deduplicated: list[dict] = []
    for c in clusters:
        if all(
            haversine_m(c["lat"], c["lng"], d["lat"], d["lng"])
            > settings.candidate_dedup_radius_meters
            for d in deduplicated
        ):
            deduplicated.append(c)

    candidates = []
    for i, c in enumerate(deduplicated[: settings.max_candidates]):
        candidates.append(
            CandidateLocation(
                id=f"candidate_{i + 1}",
                label=c["label"],
                latitude=round(c["lat"], 7),
                longitude=round(c["lng"], 7),
                score=round(c["score"], 3),
                matched_landmarks=c["matched_landmarks"],
                source="local_osm",
            )
        )
    return candidates


# ── Clustering ────────────────────────────────────────────────────────────────

def _cluster(hits: list[LocalResult]) -> list[dict]:
    radius = settings.cluster_radius_meters
    groups: list[list[LocalResult]] = []

    for h in hits:
        placed = False
        for g in groups:
            rep = g[0]
            if haversine_m(h.lat, h.lng, rep.lat, rep.lng) <= radius:
                g.append(h)
                placed = True
                break
        if not placed:
            groups.append([h])

    results = []
    for g in groups:
        # Weighted centroid
        total_w = sum(_specificity(h.landmark_type) for h in g)
        if total_w == 0:
            continue

        lat = sum(h.lat * _specificity(h.landmark_type) for h in g) / total_w
        lng = sum(h.lng * _specificity(h.landmark_type) for h in g) / total_w

        # Unique landmarks matched in this cluster
        matched = list({h.landmark_name for h in g})

        score = _score_cluster(g, len({h.landmark_name for h in hits}))
        label = _make_label(g)

        results.append({
            "lat": lat,
            "lng": lng,
            "score": score,
            "label": label,
            "matched_landmarks": matched,
        })

    return results


def _geo_consistency(group: list[LocalResult]) -> float:
    """
    1.0 when all points are very close together (tight cluster),
    approaches 0.0 for a spread-out cluster.
    Uses max pairwise distance capped at cluster_radius.
    """
    if len(group) == 1:
        return 1.0
    from ..config import settings
    max_d = 0.0
    for i in range(len(group)):
        for j in range(i + 1, len(group)):
            d = haversine_m(group[i].lat, group[i].lng, group[j].lat, group[j].lng)
            if d > max_d:
                max_d = d
    return max(0.0, 1.0 - max_d / settings.cluster_radius_meters)


def _score_cluster(group: list[LocalResult], total_landmarks: int) -> float:
    unique_covered = len({h.landmark_name for h in group})
    landmark_coverage = min(unique_covered / max(total_landmarks, 1), 1.0)
    name_match = (sum(h.name_score for h in group) / len(group)) / 100.0
    geo_consistency = _geo_consistency(group)
    relation_specificity = sum(_specificity(h.landmark_type) for h in group) / len(group)

    return (
        0.35 * landmark_coverage
        + 0.30 * name_match
        + 0.20 * geo_consistency
        + 0.15 * relation_specificity
    )


def _make_label(group: list[LocalResult]) -> str:
    best = max(group, key=lambda h: h.name_score)
    return f"قرب {best.name_ar}"
