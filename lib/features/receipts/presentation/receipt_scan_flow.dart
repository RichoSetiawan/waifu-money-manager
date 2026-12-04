import 'dart:io';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import '../../../app/money_input.dart';

import '../../../app/formatting.dart';
import '../../../bootstrap/providers.dart';
import '../../../core/money/currency.dart';
import '../../../core/money/money_format.dart';
import '../data/ocr_engines.dart';
import '../domain/receipt_parser.dart';

/// What the user confirmed in the review sheet. Nothing is saved yet: the
/// values only pre-fill the transaction form.
class ReceiptConfirmation {
  const ReceiptConfirmation({this.merchant, this.totalMinor, this.date, this.categoryId});
  final String? merchant;
  final int? totalMinor;
  final ReceiptDate? date;
  final String? categoryId;
}

enum _Source { camera, gallery, file }

/// Pick → scan (local OCR, temp copy deleted afterwards) → review.
Future<ReceiptConfirmation?> scanReceiptFlow(BuildContext context, WidgetRef ref) async {
  final mobile = Platform.isAndroid || Platform.isIOS;
  final source = mobile
      ? await showModalBottomSheet<_Source>(
          context: context,
          showDragHandle: true,
          builder: (c) => SafeArea(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const ListTile(
                  title: Text('Scan struk'),
                  subtitle: Text('Diproses di perangkat. Gambar tidak disimpan dan langsung dihapus setelah dibaca.'),
                ),
                ListTile(
                  leading: const Icon(Icons.photo_camera),
                  title: const Text('Kamera'),
                  onTap: () => Navigator.pop(c, _Source.camera),
                ),
                ListTile(
                  leading: const Icon(Icons.photo_library),
                  title: const Text('Galeri'),
                  onTap: () => Navigator.pop(c, _Source.gallery),
                ),
              ],
            ),
          ),
        )
      : _Source.file;
  if (source == null || !context.mounted) return null;

  Uint8List? bytes;
  String? name;
  String? pickerCopy;
  try {
    if (source == _Source.file) {
      final files = await FilePicker.pickFiles(type: FileType.image, dialogTitle: 'Pilih foto struk');
      if (files.isEmpty) return null;
      bytes = await files.first.readAsBytes();
      name = files.first.name;
      pickerCopy = files.first.path;
    } else {
      final x = await ImagePicker().pickImage(
        source: source == _Source.camera ? ImageSource.camera : ImageSource.gallery,
      );
      if (x == null) return null;
      bytes = await x.readAsBytes();
      name = x.name;
      pickerCopy = x.path;
    }
  } catch (_) {
    if (context.mounted) showInfo(context, 'Gambar tidak dapat dibuka.');
    return null;
  } finally {
    // Pickers may leave a copy in our cache; the user's original elsewhere
    // is never touched.
    if (pickerCopy != null) {
      try {
        await ref.read(receiptTempStoreProvider).deleteIfAppOwned(pickerCopy);
      } catch (_) {}
    }
  }
  if (!context.mounted) return null;

  final nav = Navigator.of(context, rootNavigator: true);
  showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (_) => const PopScope(
      canPop: false,
      child: AlertDialog(
        content: Row(
          children: [
            SizedBox(width: 24, height: 24, child: CircularProgressIndicator(strokeWidth: 3)),
            SizedBox(width: 16),
            Expanded(child: Text('Membaca struk di perangkat…')),
          ],
        ),
      ),
    ),
  );
  ReceiptScan? scan;
  String? error;
  try {
    scan = await ref.read(receiptScannerProvider).scanBytes(bytes, fileName: name);
  } on OcrUnavailable catch (e) {
    error = e.message;
  } catch (_) {
    error = 'Struk tidak dapat dibaca. Coba foto yang lebih terang dan lurus.';
  } finally {
    bytes = null;
    nav.pop();
  }
  if (!context.mounted) return null;
  if (error != null || scan == null) {
    await showDialog<void>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Scan gagal'),
        content: Text(error ?? 'Struk tidak dapat dibaca.'),
        actions: [TextButton(onPressed: () => Navigator.pop(c), child: const Text('Tutup'))],
      ),
    );
    return null;
  }
  if (scan.isEmpty) {
    showInfo(context, 'Tidak ada teks struk yang terbaca. Coba foto ulang dengan cahaya yang cukup.');
    return null;
  }
  return showModalBottomSheet<ReceiptConfirmation>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => ReceiptReviewSheet(scan: scan!),
  );
}

class ReceiptReviewSheet extends StatefulWidget {
  const ReceiptReviewSheet({super.key, required this.scan});
  final ReceiptScan scan;

  @override
  State<ReceiptReviewSheet> createState() => _ReceiptReviewSheetState();
}

class _ReceiptReviewSheetState extends State<ReceiptReviewSheet> {
  late final _total = TextEditingController(
    text: widget.scan.totalMinor == null
        ? ''
        : MoneyFormat.format(widget.scan.totalMinor!, Currencies.idr, withSymbol: false),
  );
  late final _merchant = TextEditingController(text: widget.scan.merchant ?? '');
  late ReceiptDate? _date = widget.scan.date;
  late bool _swapped = false;

  @override
  void dispose() {
    _total.dispose();
    _merchant.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.scan;
    final t = Theme.of(context).textTheme;
    final parsed = MoneyFormat.tryParse(_total.text, Currencies.idr);
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.8,
        maxChildSize: 0.95,
        builder: (context, scroll) => Column(
          children: [
            Expanded(
              child: ListView(
                controller: scroll,
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                children: [
                  Text('Periksa hasil scan', style: t.titleLarge),
                  const SizedBox(height: 4),
                  Text(
                    'Semua isian bisa diubah. Gambar struk sudah dihapus; tidak ada yang disimpan sebelum kamu menekan Simpan di form transaksi.',
                    style: t.bodySmall,
                  ),
                  const SizedBox(height: 16),
                  _FieldHeader('Total', s.totalConfidence),
                  TextField(
                    controller: _total,
                    keyboardType: TextInputType.number,
                    inputFormatters: [MoneyInputFormatter()],
                    decoration: InputDecoration(
                      prefixText: 'Rp ',
                      errorText: parsed == null ? 'Nominal tidak valid' : null,
                    ),
                    onChanged: (_) => setState(() {}),
                  ),
                  if (s.totalCandidates.length > 1) ...[
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        for (final c in s.totalCandidates)
                          ActionChip(
                            label: Text('${c.label}: ${formatMoney(c.amountMinor)}'),
                            onPressed: () => setState(
                              () => _total.text = MoneyFormat.format(c.amountMinor, Currencies.idr, withSymbol: false),
                            ),
                          ),
                      ],
                    ),
                  ],
                  if (s.taxMinor != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Text(
                        'Pajak terbaca: ${formatMoney(s.taxMinor!)} (sudah termasuk di total)',
                        style: t.bodySmall,
                      ),
                    ),
                  const SizedBox(height: 16),
                  _FieldHeader('Merchant', s.merchantConfidence),
                  TextField(
                    controller: _merchant,
                    decoration: const InputDecoration(hintText: 'Nama toko'),
                  ),
                  const SizedBox(height: 16),
                  _FieldHeader('Tanggal', s.dateConfidence),
                  Text(
                    _date == null ? 'Tidak terbaca (akan memakai waktu sekarang)' : _formatDate(_date!),
                    style: t.bodyLarge,
                  ),
                  if (s.dateAmbiguous && _date != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Row(
                        children: [
                          const Icon(Icons.help_outline, size: 18),
                          const SizedBox(width: 6),
                          const Expanded(
                            child: Text('Format tanggal ambigu (hari/bulan).', style: TextStyle(fontSize: 12)),
                          ),
                          TextButton(
                            onPressed: () => setState(() {
                              _date = _date!.swappedDayMonth();
                              _swapped = !_swapped;
                            }),
                            child: Text(_swapped ? 'Kembalikan' : 'Tukar hari/bulan'),
                          ),
                        ],
                      ),
                    ),
                  if (s.ocrConfidence != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 12),
                      child: Text('Keyakinan OCR rata-rata: ${(s.ocrConfidence! * 100).round()}%', style: t.bodySmall),
                    ),
                  ExpansionTile(
                    tilePadding: EdgeInsets.zero,
                    title: const Text('Teks yang terbaca'),
                    children: [
                      SelectableText(s.rawText, style: const TextStyle(fontFamily: 'monospace', fontSize: 12)),
                    ],
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton(onPressed: () => Navigator.pop(context), child: const Text('Batal')),
                    const SizedBox(width: 8),
                    FilledButton(
                      onPressed: () => Navigator.pop(
                        context,
                        ReceiptConfirmation(
                          merchant: _merchant.text.trim().isEmpty ? null : _merchant.text.trim(),
                          totalMinor: parsed,
                          date: _date,
                          categoryId: s.suggestedCategoryId,
                        ),
                      ),
                      child: const Text('Isi ke form'),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  static String _formatDate(ReceiptDate d) {
    String two(int v) => v.toString().padLeft(2, '0');
    final time = d.hour == null ? '' : ' ${two(d.hour!)}:${two(d.minute ?? 0)}';
    return '${d.day} ${monthsLong[d.month - 1]} ${d.year}$time';
  }
}

class _FieldHeader extends StatelessWidget {
  const _FieldHeader(this.label, this.confidence);
  final String label;
  final double confidence;

  @override
  Widget build(BuildContext context) {
    final (text, color) = confidence >= 0.75
        ? ('yakin', Colors.green.shade700)
        : confidence >= 0.45
        ? ('periksa', Colors.orange.shade800)
        : ('ragu', Theme.of(context).colorScheme.error);
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        children: [
          Text(label, style: Theme.of(context).textTheme.labelLarge),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
            decoration: BoxDecoration(color: color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(6)),
            child: Text('$text · ${(confidence * 100).round()}%', style: TextStyle(fontSize: 11, color: color)),
          ),
        ],
      ),
    );
  }
}
