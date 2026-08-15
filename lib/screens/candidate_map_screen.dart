import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import '../models/candidate_location.dart';
import '../models/resolve_response.dart';
import '../widgets/candidate_card.dart';
import 'confirmation_screen.dart';

/// Shows up to 3 GPS candidates as numbered markers on a Google Map.
///
/// The map auto-fits to include all markers on load. Tapping a marker or a
/// [CandidateCard] selects that candidate (turns its marker green). The
/// "تأكيد" button is disabled until a selection is made, then navigates to
/// [ConfirmationScreen].
class CandidateMapScreen extends StatefulWidget {
  final ResolveResponse response;

  const CandidateMapScreen({super.key, required this.response});

  @override
  State<CandidateMapScreen> createState() => _CandidateMapScreenState();
}

class _CandidateMapScreenState extends State<CandidateMapScreen> {
  GoogleMapController? _mapController;
  int? _selectedIndex;

  List<CandidateLocation> get _candidates => widget.response.candidates;

  Set<Marker> get _markers {
    final labels = ['①', '②', '③'];
    return {
      for (var i = 0; i < _candidates.length; i++)
        Marker(
          markerId: MarkerId(_candidates[i].id),
          position: LatLng(_candidates[i].latitude, _candidates[i].longitude),
          infoWindow: InfoWindow(title: labels[i], snippet: _candidates[i].label),
          icon: _selectedIndex == i
              ? BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueGreen)
              : BitmapDescriptor.defaultMarkerWithHue(
                  BitmapDescriptor.hueRed),
          onTap: () => _selectCandidate(i),
        ),
    };
  }

  void _selectCandidate(int index) {
    setState(() => _selectedIndex = index);
    final c = _candidates[index];
    _mapController?.animateCamera(
      CameraUpdate.newLatLngZoom(LatLng(c.latitude, c.longitude), 15),
    );
  }

  void _onMapCreated(GoogleMapController controller) {
    _mapController = controller;
    _fitBounds();
  }

  void _fitBounds() {
    if (_candidates.isEmpty) return;

    double minLat = _candidates.first.latitude;
    double maxLat = _candidates.first.latitude;
    double minLng = _candidates.first.longitude;
    double maxLng = _candidates.first.longitude;

    for (final c in _candidates) {
      if (c.latitude < minLat) minLat = c.latitude;
      if (c.latitude > maxLat) maxLat = c.latitude;
      if (c.longitude < minLng) minLng = c.longitude;
      if (c.longitude > maxLng) maxLng = c.longitude;
    }

    // Add padding so markers aren't clipped at the edges
    const pad = 0.005;
    _mapController?.animateCamera(
      CameraUpdate.newLatLngBounds(
        LatLngBounds(
          southwest: LatLng(minLat - pad, minLng - pad),
          northeast: LatLng(maxLat + pad, maxLng + pad),
        ),
        80,
      ),
    );
  }

  void _confirm() {
    if (_selectedIndex == null) return;
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) =>
            ConfirmationScreen(confirmed: _candidates[_selectedIndex!]),
      ),
    );
  }

  void _showManualFallback() {
    showModalBottomSheet(
      context: context,
      builder: (_) => Directionality(
        textDirection: TextDirection.rtl,
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'تحديد يدوي',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),
              const Text(
                'هذه الميزة ستُتاح قريباً — ستتمكن من سحب دبوس على الخريطة لتحديد موقعك بدقة.',
                textDirection: TextDirection.rtl,
                style: TextStyle(fontSize: 14, color: Colors.grey),
              ),
              const SizedBox(height: 20),
              ElevatedButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('حسناً'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final initialCamera = _candidates.isNotEmpty
        ? CameraPosition(
            target: LatLng(
              _candidates.first.latitude,
              _candidates.first.longitude,
            ),
            zoom: 13,
          )
        : const CameraPosition(target: LatLng(31.5264, 35.1039), zoom: 13);

    return Scaffold(
      backgroundColor: const Color(0xFFF5F5F5),
      appBar: AppBar(
        backgroundColor: const Color(0xFF2E7D32),
        foregroundColor: Colors.white,
        title: const Text(
          'اختر الموقع',
          textDirection: TextDirection.rtl,
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
      ),
      body: Column(
        children: [
          // Map — takes ~55% of screen
          Expanded(
            flex: 55,
            child: GoogleMap(
              initialCameraPosition: initialCamera,
              markers: _markers,
              onMapCreated: _onMapCreated,
              myLocationButtonEnabled: false,
              zoomControlsEnabled: true,
            ),
          ),

          // Candidate list + buttons
          Expanded(
            flex: 45,
            child: Column(
              children: [
                const Padding(
                  padding: EdgeInsets.fromLTRB(16, 12, 16, 4),
                  child: Text(
                    'أي موقع هو الأقرب إلك؟',
                    textDirection: TextDirection.rtl,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF1B5E20),
                    ),
                  ),
                ),
                Expanded(
                  child: ListView.builder(
                    padding: const EdgeInsets.only(bottom: 4),
                    itemCount: _candidates.length,
                    itemBuilder: (_, i) => CandidateCard(
                      candidate: _candidates[i],
                      index: i,
                      isSelected: _selectedIndex == i,
                      onTap: () => _selectCandidate(i),
                    ),
                  ),
                ),
                Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      ElevatedButton(
                        onPressed: _selectedIndex != null ? _confirm : null,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF2E7D32),
                          foregroundColor: Colors.white,
                          disabledBackgroundColor: Colors.grey.shade300,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10)),
                          textStyle: const TextStyle(
                              fontSize: 16, fontWeight: FontWeight.bold),
                        ),
                        child: const Text('تأكيد هذا الموقع'),
                      ),
                      const SizedBox(height: 6),
                      TextButton(
                        onPressed: _showManualFallback,
                        child: const Text(
                          'ولا واحد منهم؟ حدد يدوياً',
                          textDirection: TextDirection.rtl,
                          style: TextStyle(
                              color: Colors.grey, fontSize: 14),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _mapController?.dispose();
    super.dispose();
  }
}
