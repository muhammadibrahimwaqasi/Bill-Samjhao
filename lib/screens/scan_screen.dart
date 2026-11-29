import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../services/ai_service.dart';
import 'bill_detail_screen.dart';

/// Photo lo -> zabaan chuno -> "AI se Samjhao".
class ScanScreen extends StatefulWidget {
  const ScanScreen({super.key});

  @override
  State<ScanScreen> createState() => _ScanScreenState();
}

class _ScanScreenState extends State<ScanScreen> {
  final _picker = ImagePicker();
  Uint8List? _bytes;
  String _mimeType = 'image/jpeg';
  String _language = 'roman';
  bool _loading = false;
  String? _error;

  Future<void> _pick(ImageSource source) async {
    try {
      final file = await _picker.pickImage(
        source: source,
        maxWidth: 2000, // bill ka text parhne ke liye kaafi, upload bhi halka
        imageQuality: 85,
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
      setState(() => _error = 'Photo nahi mili: $e');
    }
  }

  Future<void> _analyze() async {
    final bytes = _bytes;
    if (bytes == null) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final bill = await AiService.instance
          .analyzeBill(bytes, mimeType: _mimeType, language: _language);
      if (!mounted) return;
      if (!bill.isBill) {
        setState(() => _error =
            'Ye bill nahi lag raha. Poora bill frame mein rakh kar, '
            'achi roshni mein saaf photo lo.');
        return;
      }
      Navigator.of(context).pushReplacement(MaterialPageRoute(
        builder: (_) => BillDetailScreen(bill: bill, saved: false),
      ));
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = AiService.friendlyError(e));
    } finally {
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
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Bill Scan Karo')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // ---------- Photo ----------
          if (_bytes == null)
            Card(
              color: scheme.surfaceContainerHighest,
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  children: [
                    Icon(Icons.receipt_long, size: 64, color: scheme.primary),
                    const SizedBox(height: 12),
                    const Text(
                      'Poora bill frame mein ho, roshni achi ho, '
                      'aur photo hilni nahi chahiye.',
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 16),
                    Wrap(
                      spacing: 12,
                      runSpacing: 8,
                      alignment: WrapAlignment.center,
                      children: [
                        FilledButton.icon(
                          onPressed: () => _pick(ImageSource.camera),
                          icon: const Icon(Icons.photo_camera),
                          label: const Text('Camera'),
                        ),
                        OutlinedButton.icon(
                          onPressed: () => _pick(ImageSource.gallery),
                          icon: const Icon(Icons.photo_library),
                          label: const Text('Gallery'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            )
          else ...[
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Image.memory(_bytes!, height: 340, fit: BoxFit.contain),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                TextButton.icon(
                  onPressed:
                      _loading ? null : () => _pick(ImageSource.camera),
                  icon: const Icon(Icons.photo_camera),
                  label: const Text('Nayi photo'),
                ),
                TextButton.icon(
                  onPressed:
                      _loading ? null : () => _pick(ImageSource.gallery),
                  icon: const Icon(Icons.photo_library),
                  label: const Text('Gallery'),
                ),
              ],
            ),
          ],

          // ---------- Zabaan ----------
          const SizedBox(height: 16),
          Text('AI kis zabaan mein samjhaye?', style: theme.textTheme.titleSmall),
          const SizedBox(height: 8),
          SegmentedButton<String>(
            showSelectedIcon: false,
            segments: const [
              ButtonSegment(value: 'roman', label: Text('Roman Urdu')),
              ButtonSegment(value: 'urdu', label: Text('اردو')),
              ButtonSegment(value: 'english', label: Text('English')),
            ],
            selected: {_language},
            onSelectionChanged:
                _loading ? null : (s) => setState(() => _language = s.first),
          ),

          // ---------- Error ----------
          if (_error != null) ...[
            const SizedBox(height: 16),
            Card(
              color: scheme.errorContainer,
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: [
                    Icon(Icons.error_outline, color: scheme.onErrorContainer),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(_error!,
                          style: TextStyle(color: scheme.onErrorContainer)),
                    ),
                  ],
                ),
              ),
            ),
          ],

          // ---------- Button ----------
          const SizedBox(height: 24),
          FilledButton.icon(
            style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(52)),
            onPressed: (_bytes == null || _loading) ? null : _analyze,
            icon: _loading
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.auto_awesome),
            label: Text(_loading
                ? 'AI aapka bill parh raha hai...'
                : 'AI se Samjhao'),
          ),
        ],
      ),
    );
  }
}
