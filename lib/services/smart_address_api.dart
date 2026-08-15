import 'dart:convert';
import 'package:http/http.dart' as http;
import '../config/app_config.dart';
import '../models/resolve_response.dart';
import '../models/candidate_location.dart';

/// Client for the Weinak FastAPI backend.
///
/// All methods are static — no instance needed.
/// Set [_useFake] to `true` during offline development to skip the network call.
class SmartAddressApi {
  // Switch to true for offline UI development (returns hard-coded Hebron data).
  static const bool _useFake = false;

  /// Sends [text] (Palestinian Arabic address description) to the backend
  /// `/resolve-text` endpoint and returns ranked GPS candidates.
  ///
  /// Throws an [Exception] if the server responds with a non-200 status.
  static Future<ResolveResponse> resolveText(String text) async {
    if (_useFake) return _fakeResponse(text);

    final uri = Uri.parse('$backendBaseUrl/resolve-text');
    final response = await http
        .post(
          uri,
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({'text': text}),
        )
        .timeout(const Duration(seconds: 30));

    if (response.statusCode != 200) {
      throw Exception('Backend error ${response.statusCode}');
    }
    return ResolveResponse.fromJson(
        jsonDecode(response.body) as Map<String, dynamic>);
  }

  static ResolveResponse _fakeResponse(String text) {
    return ResolveResponse(
      resolutionId: 'fake-001',
      inputText: text,
      candidates: const [
        CandidateLocation(
          id: 'candidate_1',
          label: 'قرب صيدلية القدس - عين سارة',
          latitude: 31.5264,
          longitude: 35.1039,
          score: 0.88,
          matchedLandmarks: ['صيدلية القدس', 'دوار المنارة'],
          source: 'fake',
        ),
        CandidateLocation(
          id: 'candidate_2',
          label: 'قرب دوار المنارة',
          latitude: 31.5253,
          longitude: 35.1047,
          score: 0.66,
          matchedLandmarks: ['دوار المنارة'],
          source: 'fake',
        ),
        CandidateLocation(
          id: 'candidate_3',
          label: 'قرب جامعة بوليتكنك فلسطين',
          latitude: 31.5167,
          longitude: 35.0972,
          score: 0.52,
          matchedLandmarks: ['الجامعة'],
          source: 'fake',
        ),
      ],
    );
  }
}
