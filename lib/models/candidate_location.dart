/// A single GPS candidate returned by the backend for a given address description.
///
/// The backend may return up to [Settings.max_candidates] candidates, ranked by
/// confidence [score]. The user picks the one that matches their actual location.
class CandidateLocation {
  /// Unique identifier within a resolution response (e.g. "candidate_1").
  final String id;

  /// Human-readable Arabic label shown on the card and confirmation screen
  /// (e.g. "قرب بنك فلسطين").
  final String label;

  final double latitude;
  final double longitude;

  /// Confidence score in the range [0, 1]. Computed by the backend from
  /// landmark coverage, fuzzy name match quality, and cluster compactness.
  final double score;

  /// Arabic names of the OSM landmarks that contributed to this candidate.
  final List<String> matchedLandmarks;

  /// Data source tag — "local_osm" for the Ramallah/Al-Bireh dataset,
  /// "fake" for hard-coded test data.
  final String source;

  const CandidateLocation({
    required this.id,
    required this.label,
    required this.latitude,
    required this.longitude,
    required this.score,
    this.matchedLandmarks = const [],
    this.source = '',
  });

  factory CandidateLocation.fromJson(Map<String, dynamic> json) {
    return CandidateLocation(
      id: json['id'] as String,
      label: json['label'] as String,
      latitude: (json['latitude'] as num).toDouble(),
      longitude: (json['longitude'] as num).toDouble(),
      score: (json['score'] as num).toDouble(),
      matchedLandmarks: (json['matched_landmarks'] as List<dynamic>?)
              ?.cast<String>() ??
          [],
      source: json['source'] as String? ?? '',
    );
  }
}
