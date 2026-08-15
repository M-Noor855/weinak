import 'package:flutter/material.dart';
import '../models/candidate_location.dart';

/// Tappable card that represents one GPS candidate in the selection list.
///
/// Displays the numbered label (①②③), Arabic location name, confidence
/// percentage, and matched landmark names. Animates a green border + checkmark
/// when [isSelected] is true, which is synced with the map marker colour.
class CandidateCard extends StatelessWidget {
  final CandidateLocation candidate;

  /// 0-based position in the candidate list — controls the ①②③ label.
  final int index;
  final bool isSelected;
  final VoidCallback onTap;

  const CandidateCard({
    super.key,
    required this.candidate,
    required this.index,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final scorePercent = (candidate.score * 100).round();
    final numberLabel = ['①', '②', '③'][index.clamp(0, 2)];

    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: isSelected
              ? const Color(0xFF1B5E20).withAlpha(20)
              : Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected ? const Color(0xFF2E7D32) : Colors.grey.shade300,
            width: isSelected ? 2 : 1,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withAlpha(13),
              blurRadius: 4,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          textDirection: TextDirection.rtl,
          children: [
            Text(
              numberLabel,
              style: TextStyle(
                fontSize: 22,
                color: isSelected
                    ? const Color(0xFF2E7D32)
                    : Colors.grey.shade600,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    candidate.label,
                    textDirection: TextDirection.rtl,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'تطابق $scorePercent%',
                    textDirection: TextDirection.rtl,
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.grey.shade600,
                    ),
                  ),
                  if (candidate.matchedLandmarks.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      candidate.matchedLandmarks.join('، '),
                      textDirection: TextDirection.rtl,
                      style: TextStyle(
                        fontSize: 11,
                        color: Colors.grey.shade500,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            if (isSelected)
              const Icon(Icons.check_circle,
                  color: Color(0xFF2E7D32), size: 20),
          ],
        ),
      ),
    );
  }
}
