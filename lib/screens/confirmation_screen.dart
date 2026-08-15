import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../models/candidate_location.dart';

/// Final screen shown after the user confirms a candidate location.
///
/// Displays the confirmed coordinates and provides three share actions:
/// - Open in Google Maps
/// - Send via WhatsApp to +972594166193
/// - Send via email to sec.mnoor@gmail.com (opens Gmail)
class ConfirmationScreen extends StatelessWidget {
  final CandidateLocation confirmed;

  const ConfirmationScreen({super.key, required this.confirmed});

  Future<void> _openInMaps() async {
    final uri = Uri.parse(
      'https://www.google.com/maps/search/?api=1&query=${confirmed.latitude},${confirmed.longitude}',
    );
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  Future<void> _sendEmail(BuildContext context) async {
    final mapsLink =
        'https://www.google.com/maps/search/?api=1&query=${confirmed.latitude},${confirmed.longitude}';
    final subject = Uri.encodeComponent('📍 موقعي - ${confirmed.label}');
    final body = Uri.encodeComponent(
      'موقعي:\n${confirmed.label}\n\n'
      'الإحداثيات: ${confirmed.latitude.toStringAsFixed(6)}, ${confirmed.longitude.toStringAsFixed(6)}\n\n'
      '$mapsLink',
    );
    final uri = Uri.parse('mailto:sec.mnoor@gmail.com?subject=$subject&body=$body');
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  Future<void> _shareOnWhatsApp() async {
    final mapsLink =
        'https://www.google.com/maps/search/?api=1&query=${confirmed.latitude},${confirmed.longitude}';
    final message = Uri.encodeComponent(
      '📍 موقعي:\n${confirmed.label}\n\n$mapsLink',
    );
    // Try native WhatsApp app first, fall back to WhatsApp Web in browser
    final appUri = Uri.parse('https://wa.me/972594166193?text=$message');
    final webUri = Uri.parse('https://web.whatsapp.com/send?phone=972594166193&text=$message');
    if (await canLaunchUrl(appUri)) {
      await launchUrl(appUri, mode: LaunchMode.externalApplication);
    } else {
      await launchUrl(webUri, mode: LaunchMode.externalApplication);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F5F5),
      appBar: AppBar(
        backgroundColor: const Color(0xFF2E7D32),
        foregroundColor: Colors.white,
        title: const Text('تم تحديد الموقع',
            textDirection: TextDirection.rtl,
            style: TextStyle(fontWeight: FontWeight.bold)),
        centerTitle: true,
      ),
      body: SafeArea(
        child: Directionality(
          textDirection: TextDirection.rtl,
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: 24),
                const Icon(Icons.check_circle,
                    color: Color(0xFF2E7D32), size: 72),
                const SizedBox(height: 16),
                const Text(
                  'تم تحديد الموقع',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF1B5E20),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  confirmed.label,
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 16, color: Colors.black87),
                ),
                const SizedBox(height: 32),
                _CoordRow(
                    label: 'خط العرض',
                    value: confirmed.latitude.toStringAsFixed(6)),
                const SizedBox(height: 12),
                _CoordRow(
                    label: 'خط الطول',
                    value: confirmed.longitude.toStringAsFixed(6)),
                const Spacer(),
                ElevatedButton.icon(
                  onPressed: _openInMaps,
                  icon: const Icon(Icons.map_outlined),
                  label: const Text('فتح في Google Maps'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF2E7D32),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                    textStyle: const TextStyle(
                        fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                ),
                const SizedBox(height: 12),
                ElevatedButton.icon(
                  onPressed: _shareOnWhatsApp,
                  icon: const Icon(Icons.chat, color: Colors.white),
                  label: const Text('إرسال عبر WhatsApp'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF25D366),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                    textStyle: const TextStyle(
                        fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                ),
                const SizedBox(height: 12),
                ElevatedButton.icon(
                  onPressed: () => _sendEmail(context),
                  icon: const Icon(Icons.email_outlined),
                  label: const Text('إرسال بالبريد الإلكتروني'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF1565C0),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                    textStyle: const TextStyle(
                        fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: () {
                    Navigator.of(context).popUntil((route) => route.isFirst);
                  },
                  icon: const Icon(Icons.add_location_alt_outlined),
                  label: const Text('عنوان جديد'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFF2E7D32),
                    side: const BorderSide(color: Color(0xFF2E7D32)),
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                    textStyle: const TextStyle(fontSize: 16),
                  ),
                ),
                const SizedBox(height: 16),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _CoordRow extends StatelessWidget {
  final String label;
  final String value;
  const _CoordRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(value,
              style: const TextStyle(
                  fontSize: 15,
                  fontFamily: 'monospace',
                  fontWeight: FontWeight.w600)),
          Text(label,
              textDirection: TextDirection.rtl,
              style: TextStyle(fontSize: 14, color: Colors.grey.shade600)),
        ],
      ),
    );
  }
}
