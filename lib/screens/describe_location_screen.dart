import 'package:flutter/material.dart';
import '../services/smart_address_api.dart';
import 'candidate_map_screen.dart';

/// Entry screen where the user types (or taps an example chip to pre-fill)
/// a Palestinian Arabic address description.
///
/// On submit, calls [SmartAddressApi.resolveText] and navigates to
/// [CandidateMapScreen] with the ranked results. Errors are shown inline.
class DescribeLocationScreen extends StatefulWidget {
  const DescribeLocationScreen({super.key});

  @override
  State<DescribeLocationScreen> createState() => _DescribeLocationScreenState();
}

class _DescribeLocationScreenState extends State<DescribeLocationScreen> {
  final _controller = TextEditingController();
  bool _loading = false;
  String? _error;

  Future<void> _submit() async {
    final text = _controller.text.trim();
    if (text.isEmpty) return;

    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final response = await SmartAddressApi.resolveText(text);

      if (!mounted) return;

      if (response.candidates.isEmpty) {
        setState(() {
          _loading = false;
          _error = 'لم يتم العثور على مواقع مطابقة. حاول بوصف أكثر تفصيلاً.';
        });
        return;
      }

      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => CandidateMapScreen(response: response),
        ),
      );
    } catch (e) {
      setState(() {
        _error = 'تعذر تحليل الوصف: $e';
      });
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _fillExample(String text) {
    setState(() {
      _controller.text = text;
      _controller.selection = TextSelection.collapsed(offset: text.length);
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F5F5),
      appBar: AppBar(
        backgroundColor: const Color(0xFF2E7D32),
        foregroundColor: Colors.white,
        title: const Text(
          'وين؟',
          textDirection: TextDirection.rtl,
          style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
      ),
      body: SafeArea(
        child: Directionality(
          textDirection: TextDirection.rtl,
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: 16),
                const Text(
                  'وين موقعك؟',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF1B5E20),
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'اوصف موقعك بالعربي — المنطقة، المعالم القريبة، الاتجاه',
                  style: TextStyle(fontSize: 14, color: Colors.grey),
                ),
                const SizedBox(height: 12),
                // Quick-fill examples — useful for demos and when Arabic keyboard is unavailable
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  reverse: true,
                  child: Row(
                    textDirection: TextDirection.rtl,
                    children: [
                      _ExampleChip(
                        label: 'مثال: الخليل',
                        onTap: () => _fillExample(
                            'أنا بالخليل، عين سارة، بعد دوار المنارة، باتجاه الجامعة، جنب صيدلية القدس'),
                      ),
                      const SizedBox(width: 8),
                      _ExampleChip(
                        label: 'مثال: رام الله',
                        onTap: () => _fillExample(
                            'في رام الله، المنارة، قرب بنك فلسطين، ورا محكمة البداية'),
                      ),
                      const SizedBox(width: 8),
                      _ExampleChip(
                        label: 'مثال: نابلس',
                        onTap: () => _fillExample(
                            'نابلس، المخفية، جنب مسجد النصر، قبل دوار الحسبة'),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _controller,
                  textDirection: TextDirection.rtl,
                  textAlign: TextAlign.right,
                  maxLines: 4,
                  minLines: 3,
                  style: const TextStyle(fontSize: 16),
                  decoration: InputDecoration(
                    hintText:
                        'مثال: أنا بالخليل، عين سارة، بعد دوار المنارة، باتجاه الجامعة، جنب صيدلية القدس',
                    hintTextDirection: TextDirection.rtl,
                    hintStyle:
                        TextStyle(color: Colors.grey.shade400, fontSize: 14),
                    filled: true,
                    fillColor: Colors.white,
                    contentPadding: const EdgeInsets.all(16),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(color: Colors.grey.shade300),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(color: Colors.grey.shade300),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(
                          color: Color(0xFF2E7D32), width: 2),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                if (_error != null) ...[
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.red.shade50,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.red.shade200),
                    ),
                    child: Text(
                      _error!,
                      textDirection: TextDirection.rtl,
                      style:
                          TextStyle(color: Colors.red.shade700, fontSize: 14),
                    ),
                  ),
                  const SizedBox(height: 16),
                ],
                ElevatedButton(
                  onPressed: _loading ? null : _submit,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF2E7D32),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    textStyle: const TextStyle(
                        fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  child: _loading
                      ? const Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                  color: Colors.white, strokeWidth: 2),
                            ),
                            SizedBox(width: 12),
                            Text('جاري فهم وصف الموقع والبحث عن المعالم...',
                                style: TextStyle(fontSize: 14)),
                          ],
                        )
                      : const Text('حدد موقعي'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ExampleChip extends StatelessWidget {
  final String label;
  final VoidCallback onTap;

  const _ExampleChip({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: const Color(0xFF2E7D32).withAlpha(15),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: const Color(0xFF2E7D32).withAlpha(80)),
        ),
        child: Text(
          label,
          textDirection: TextDirection.rtl,
          style: const TextStyle(
            fontSize: 12,
            color: Color(0xFF2E7D32),
            fontWeight: FontWeight.w500,
          ),
        ),
      ),
    );
  }
}
