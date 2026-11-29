import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../services/ai_service.dart';
import '../theme/app_theme.dart';
import 'bill_detail_screen.dart';

/// Photo lo -> zabaan chuno -> "Explain my bill".
class ScanScreen extends StatefulWidget {
  const ScanScreen({super.key});

  @override
  State<ScanScreen> createState() => _ScanScreenState();
}

class _ScanScreenState extends State<ScanScreen> {
  static const _stages = [
    'Reading the bill',
    'Finding the amount and due date',
    'Checking every charge',
    'Comparing with your usage history',
    'Writing your explanation',
  ];

  final _picker = ImagePicker();
  Uint8List? _bytes;
  String _mimeType = 'image/jpeg';
  String _language = 'english';
  bool _loading = false;
  int _stage = 0;
  Timer? _stageTimer;
  String? _error;

  @override
  void dispose() {
    _stageTimer?.cancel();
    super.dispose();
  }

  Future<void> _pick(ImageSource source) async {
    try {
      final file = await _picker.pickImage(
        source: source,
        maxWidth: 1600, // bill ka text parhne ke liye kaafi, upload bhi halka
        imageQuality: 80,
      );
      if (file == null) return; // user ne cancel kar diya
      final bytes = await file.readAsBytes();
      if (!mounted) return;
      setState(() {
        _bytes = bytes;
        _mimeType = _guessMime(file.name, file.mimeType);
        _error = null;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = 'Could not open the photo: $e');
    }
  }

  void _startStages() {
    _stage = 0;
    _stageTimer?.cancel();
    _stageTimer = Timer.periodic(const Duration(milliseconds: 2200), (_) {
      if (!mounted) return;
      setState(() {
        if (_stage < _stages.length - 1) _stage++;
      });
    });
  }

  Future<void> _analyze() async {
    final bytes = _bytes;
    if (bytes == null) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    _startStages();
    try {
      final bill = await AiService.instance
          .analyzeBill(bytes, mimeType: _mimeType, language: _language);
      if (!mounted) return;
      if (!bill.isBill) {
        setState(() => _error =
            'This does not look like a utility bill. Take a clear photo of '
            'the whole bill in good light.');
        return;
      }
      Navigator.of(context).pushReplacement(MaterialPageRoute(
        builder: (_) => BillDetailScreen(bill: bill, saved: false),
      ));
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = AiService.friendlyError(e));
    } finally {
      _stageTimer?.cancel();
      if (mounted) setState(() => _loading = false);
    }
  }

  static String _guessMime(String name, String? fromPicker) {
    if (fromPicker != null && fromPicker.startsWith('image/')) {
      return fromPicker;
    }
    final n = name.toLowerCase();
    if (n.endsWith('.png')) return 'image/png';
    if (n.endsWith('.webp')) return 'image/webp';
    if (n.endsWith('.heic')) return 'image/heic';
    return 'image/jpeg';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Scan a bill')),
      body: SafeArea(
        child: Constrained(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
            children: [
              _bytes == null
                  ? _EmptyPhoto(onPick: _pick)
                  : _PhotoPreview(
                      bytes: _bytes!,
                      onPick: _loading ? null : _pick,
                    ),
              const SizedBox(height: 26),
              Text('Explain it in',
                  style: AppText.font(
                      size: 17, weight: FontWeight.w700, color: AppColors.ink)),
              const SizedBox(height: 10),
              Row(
                children: [
                  for (final (value, label) in const [
                    ('english', 'English'),
                    ('roman', 'Roman Urdu'),
                    ('urdu', 'اردو'),
                  ]) ...[
                    if (value != 'english') const SizedBox(width: 8),
                    Expanded(
                      child: _LangTile(
                        label: label,
                        urduFont: value == 'urdu',
                        selected: _language == value,
                        onTap: _loading
                            ? null
                            : () => setState(() => _language = value),
                      ),
                    ),
                  ],
                ],
              ),
              if (_error != null) ...[
                const SizedBox(height: 18),
                Panel(
                  color: AppColors.dangerSoft,
                  borderColor: const Color(0xFFF5C2C2),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(Icons.error_outline_rounded,
                          color: AppColors.danger),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(_error!,
                            style: AppText.font(
                                size: 14, color: AppColors.ink, height: 1.4)),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Constrained(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
            child: _loading
                ? _ProgressCard(text: _stages[_stage])
                : FilledButton.icon(
                    onPressed: _bytes == null ? null : _analyze,
                    icon: const Icon(Icons.auto_awesome_rounded),
                    label: const Text('Explain my bill'),
                  ),
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------

class _EmptyPhoto extends StatelessWidget {
  final void Function(ImageSource) onPick;
  const _EmptyPhoto({required this.onPick});

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _DashedFramePainter(color: const Color(0xFF9FB3C8)),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(22, 34, 22, 22),
        child: Column(
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: const BoxDecoration(
                color: AppColors.surface,
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.receipt_long_rounded,
                  size: 34, color: AppColors.ink),
            ),
            const SizedBox(height: 16),
            Text('Photograph the whole bill',
                textAlign: TextAlign.center,
                style: AppText.font(
                    size: 19, weight: FontWeight.w700, color: AppColors.ink)),
            const SizedBox(height: 6),
            Text(
              'Lay it flat, use good light and keep the phone steady. '
              'The usage history table helps the AI explain more.',
              textAlign: TextAlign.center,
              style: AppText.font(size: 14, color: AppColors.muted, height: 1.4),
            ),
            const SizedBox(height: 22),
            Row(
              children: [
                Expanded(
                  child: FilledButton.icon(
                    onPressed: () => onPick(ImageSource.camera),
                    icon: const Icon(Icons.photo_camera_rounded),
                    label: const Text('Take photo'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                        backgroundColor: AppColors.surface),
                    onPressed: () => onPick(ImageSource.gallery),
                    icon: const Icon(Icons.photo_library_rounded),
                    label: const Text('Upload'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _PhotoPreview extends StatelessWidget {
  final Uint8List bytes;
  final void Function(ImageSource)? onPick;
  const _PhotoPreview({required this.bytes, required this.onPick});

  @override
  Widget build(BuildContext context) {
    final pick = onPick;
    return Column(
      children: [
        Container(
          height: 380,
          width: double.infinity,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: AppColors.line),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: Image.memory(bytes, fit: BoxFit.contain),
          ),
        ),
        const SizedBox(height: 6),
        // Wrap: choti screen pe button khud agli line mein chale jaate hain
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 8,
          children: [
            TextButton.icon(
              onPressed: pick == null ? null : () => pick(ImageSource.camera),
              icon: const Icon(Icons.photo_camera_rounded, size: 20),
              label: const Text('Retake'),
            ),
            TextButton.icon(
              onPressed: pick == null ? null : () => pick(ImageSource.gallery),
              icon: const Icon(Icons.photo_library_rounded, size: 20),
              label: const Text('Choose another'),
            ),
          ],
        ),
      ],
    );
  }
}

class _LangTile extends StatelessWidget {
  final String label;
  final bool urduFont;
  final bool selected;
  final VoidCallback? onTap;

  const _LangTile({
    required this.label,
    required this.urduFont,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final fg = selected ? Colors.white : AppColors.ink;
    return Material(
      color: selected ? AppColors.ink : AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(
            color: selected ? AppColors.ink : AppColors.line, width: 1.5),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: SizedBox(
          height: 52,
          child: Center(
            child: Text(
              label,
              style: urduFont
                  ? AppText.urdu(size: 15, color: fg).copyWith(height: 1.2)
                  : AppText.font(size: 15, weight: FontWeight.w600, color: fg),
            ),
          ),
        ),
      ),
    );
  }
}

class _ProgressCard extends StatelessWidget {
  final String text;
  const _ProgressCard({required this.text});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
      decoration: BoxDecoration(
        color: AppColors.ink,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 250),
            child: Text(
              '$text…',
              key: ValueKey(text),
              style: AppText.font(
                  size: 15, weight: FontWeight.w600, color: Colors.white),
            ),
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(99),
            child: LinearProgressIndicator(
              minHeight: 6,
              color: AppColors.volt,
              backgroundColor: Colors.white.withValues(alpha: 0.14),
            ),
          ),
        ],
      ),
    );
  }
}

/// Kaghaz jaisa dashed frame.
class _DashedFramePainter extends CustomPainter {
  final Color color;
  const _DashedFramePainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final rect = (Offset.zero & size).deflate(1);
    final path = Path()
      ..addRRect(RRect.fromRectAndRadius(rect, const Radius.circular(24)));
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6;
    for (final metric in path.computeMetrics()) {
      var distance = 0.0;
      while (distance < metric.length) {
        canvas.drawPath(metric.extractPath(distance, distance + 9), paint);
        distance += 15;
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DashedFramePainter oldDelegate) =>
      oldDelegate.color != color;
}
