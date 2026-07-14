import 'dart:io';
import 'dart:math';
import 'package:flutter/foundation.dart'; // for kIsWeb

// ONLY used on web
// ignore: avoid_web_libraries_in_flutter
import 'dart:html' as html;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:share_plus/share_plus.dart';

// ─────────────────────────────────────────────────────────────────────
//  Design tokens
// ─────────────────────────────────────────────────────────────────────
class _C {
  static const Color greenDark  = Color(0xFF0D3B2E);
  static const Color greenMid   = Color(0xFF1B6B40);
  static const Color green      = Color(0xFF1B8A4A);
  static const Color greenLight = Color(0xFFE8F5EE);
  static const Color gold       = Color(0xFFC9A84C);
  static const Color goldLight  = Color(0xFFF5E9C0);
  static const Color bg         = Color(0xFFF5F9F6);
  static const Color textDark   = Color(0xFF0D2B1E);
  static const Color textMid    = Color(0xFF4E6B57);
  static const Color textLight  = Color(0xFF8FA898);
  static const Color border     = Color(0xFFD5E8DC);
}

// ═════════════════════════════════════════════════════════════════════
//  AdminVoucherPage
// ═════════════════════════════════════════════════════════════════════
class AdminVoucherPage extends StatefulWidget {
  const AdminVoucherPage({super.key});

  @override
  State<AdminVoucherPage> createState() => _AdminVoucherPageState();
}

class _AdminVoucherPageState extends State<AdminVoucherPage>
    with SingleTickerProviderStateMixin {
  final _amountCtrl    = TextEditingController();
  final _recipientCtrl = TextEditingController();
  final _expiryCtrl    = TextEditingController();
  final _noteCtrl      = TextEditingController();
  final _formKey       = GlobalKey<FormState>();

  String _voucherCode   = '';
  bool   _isSaving      = false;
  bool   _codeGenerated = false;

  late final AnimationController _pulse;
  late final Animation<double>   _pulseAnim;

  @override
  void initState() {
    super.initState();
    _pulse = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 1400))
      ..repeat(reverse: true);
    _pulseAnim = Tween<double>(begin: 0.95, end: 1.0)
        .animate(CurvedAnimation(parent: _pulse, curve: Curves.easeInOut));
    _generateCode();
  }

  @override
  void dispose() {
    _pulse.dispose();
    _amountCtrl.dispose();
    _recipientCtrl.dispose();
    _expiryCtrl.dispose();
    _noteCtrl.dispose();
    super.dispose();
  }

  // ── Generate voucher code ─────────────────────────────────────────────
  void _generateCode() {
    const chars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    final rng   = Random.secure();
    final code  = List.generate(6, (_) => chars[rng.nextInt(chars.length)]).join();
    setState(() {
      _voucherCode   = 'PLG-$code';
      _codeGenerated = true;
    });
  }

  // ── Date picker ───────────────────────────────────────────────────────
  Future<void> _pickExpiry() async {
    final now  = DateTime.now();
    final date = await showDatePicker(
      context: context,
      initialDate: now.add(const Duration(days: 30)),
      firstDate: now,
      lastDate: now.add(const Duration(days: 365 * 3)),
      builder: (ctx, child) => Theme(
        data: Theme.of(ctx).copyWith(
          colorScheme: const ColorScheme.light(
              primary: _C.green, onPrimary: Colors.white, surface: Colors.white),
        ),
        child: child!,
      ),
    );
    if (date != null) {
      _expiryCtrl.text =
      '${date.day.toString().padLeft(2, '0')}/'
          '${date.month.toString().padLeft(2, '0')}/'
          '${date.year}';
      setState(() {});
    }
  }

  // ════════════════════════════════════════════════════════════════════
  //  SAVE TO PDF  — card-style voucher with logo image
  // ════════════════════════════════════════════════════════════════════
  Future<void> _saveVoucher() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isSaving = true);

    try {
      // ── Load logo image from assets ─────────────────────────────────
      final logoData  = await rootBundle.load('assets/images/picc.jpg');
      final logoImage = pw.MemoryImage(logoData.buffer.asUint8List());

      final pdf = pw.Document();
      final now = DateTime.now();

      final issued =
          '${now.day.toString().padLeft(2, '0')}/'
          '${now.month.toString().padLeft(2, '0')}/'
          '${now.year}';

      // ── PDF color palette (mirrors _C) ──────────────────────────────
      const darkGreen  = PdfColor.fromInt(0xFF0A2E20);
      const midGreen   = PdfColor.fromInt(0xFF145F34);
      const gold       = PdfColor.fromInt(0xFFC9A84C);
      const goldLight  = PdfColor.fromInt(0xFFF5E9C0);
      const pdfWhite   = PdfColors.white;
      const pdfBlack   = PdfColor.fromInt(0xFF0D2B1E);

      final recipientText =
      _recipientCtrl.text.trim().isEmpty ? 'Valued Customer' : _recipientCtrl.text.trim();
      final amountText = _amountCtrl.text.trim();
      final noteText   = _noteCtrl.text.trim();

      pdf.addPage(
        pw.Page(
          pageFormat: PdfPageFormat.a4,
          margin: const pw.EdgeInsets.all(40),
          build: (ctx) => pw.Center(
            child: pw.Column(
              mainAxisAlignment: pw.MainAxisAlignment.center,
              children: [

                // ── Brand label above card ───────────────────────────
                pw.Text(
                  'PLUGIFYSTORESHUB · OFFICIAL GIFT VOUCHER',
                  style: pw.TextStyle(
                    color: PdfColor.fromInt(0xFF8FA898),
                    fontSize: 8,
                    letterSpacing: 2,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
                pw.SizedBox(height: 14),

                // ════ VOUCHER CARD ════════════════════════════════════
                pw.Container(
                  width: 480,
                  height: 200,
                  decoration: pw.BoxDecoration(
                    borderRadius: pw.BorderRadius.circular(16),
                    color: darkGreen,
                  ),
                  child: pw.Stack(
                    children: [

                      // ── Left sidebar (brand panel) ──────────────────
                      pw.Positioned(
                        left: 0, top: 0, bottom: 0,
                        child: pw.Container(
                          width: 110,
                          decoration: pw.BoxDecoration(
                            color: midGreen,
                            borderRadius: pw.BorderRadius.only(
                              topLeft: pw.Radius.circular(16),
                              bottomLeft: pw.Radius.circular(16),
                            ),
                          ),
                          child: pw.Column(
                            mainAxisAlignment: pw.MainAxisAlignment.center,
                            children: [
                              // ── Gold circle with LOGO IMAGE ──────────
                              pw.Container(
                                width: 50,
                                height: 50,
                                decoration: pw.BoxDecoration(
                                  color: gold,
                                  shape: pw.BoxShape.circle,
                                ),
                                child: pw.Center(
                                  child: pw.ClipOval(
                                    child: pw.Image(
                                      logoImage,
                                      width: 42,
                                      height: 42,
                                      fit: pw.BoxFit.cover,
                                    ),
                                  ),
                                ),
                              ),
                              pw.SizedBox(height: 8),
                              pw.Text(
                                'PLUGIFYSTOREHUB',
                                style: pw.TextStyle(
                                  color: gold,
                                  fontSize: 6.5,
                                  fontWeight: pw.FontWeight.bold,
                                  letterSpacing: 1.2,
                                ),
                              ),
                              pw.SizedBox(height: 4),
                              pw.Text(
                                'GIFT VOUCHER',
                                style: pw.TextStyle(
                                  color: pdfWhite,
                                  fontSize: 5.5,
                                  letterSpacing: 1,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),

                      // ── Divider dots between sidebar and content ────
                      pw.Positioned(
                        left: 110, top: 0, bottom: 0,
                        child: pw.Column(
                          mainAxisAlignment: pw.MainAxisAlignment.spaceEvenly,
                          children: List.generate(
                            9,
                                (_) => pw.Container(
                              width: 6, height: 6,
                              decoration: pw.BoxDecoration(
                                color: darkGreen,
                                shape: pw.BoxShape.circle,
                              ),
                            ),
                          ),
                        ),
                      ),

                      // ── Main content ────────────────────────────────
                      pw.Positioned(
                        left: 126, right: 16, top: 24, bottom: 24,
                        child: pw.Column(
                          crossAxisAlignment: pw.CrossAxisAlignment.start,
                          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                          children: [

                            // Top: recipient + amount
                            pw.Column(
                              crossAxisAlignment: pw.CrossAxisAlignment.start,
                              children: [
                                pw.Text(
                                  'FOR',
                                  style: pw.TextStyle(
                                    color: PdfColor.fromInt(0xFF8FA898),
                                    fontSize: 7,
                                    letterSpacing: 2,
                                    fontWeight: pw.FontWeight.bold,
                                  ),
                                ),
                                pw.SizedBox(height: 3),
                                pw.Text(
                                  recipientText,
                                  style: pw.TextStyle(
                                    color: pdfWhite,
                                    fontSize: 18,
                                    fontWeight: pw.FontWeight.bold,
                                  ),
                                ),
                                pw.SizedBox(height: 10),
                                pw.Text(
                                  'GHS $amountText',
                                  style: pw.TextStyle(
                                    color: gold,
                                    fontSize: 30,
                                    fontWeight: pw.FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),

                            // Bottom row: code badge + dates
                            pw.Row(
                              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                              crossAxisAlignment: pw.CrossAxisAlignment.end,
                              children: [
                                // Code badge
                                pw.Container(
                                  padding: const pw.EdgeInsets.symmetric(
                                      horizontal: 12, vertical: 6),
                                  decoration: pw.BoxDecoration(
                                    color: goldLight,
                                    borderRadius: pw.BorderRadius.circular(6),
                                    border: pw.Border.all(color: gold, width: 1),
                                  ),
                                  child: pw.Text(
                                    _voucherCode,
                                    style: pw.TextStyle(
                                      color: pdfBlack,
                                      fontSize: 13,
                                      fontWeight: pw.FontWeight.bold,
                                      letterSpacing: 2,
                                    ),
                                  ),
                                ),

                                // Dates column
                                pw.Column(
                                  crossAxisAlignment: pw.CrossAxisAlignment.end,
                                  children: [
                                    pw.Text(
                                      'ISSUED: $issued',
                                      style: pw.TextStyle(
                                        color: PdfColor.fromInt(0xFF8FA898),
                                        fontSize: 7,
                                        letterSpacing: 0.8,
                                      ),
                                    ),
                                    pw.SizedBox(height: 3),
                                    pw.Text(
                                      'EXPIRES: ${_expiryCtrl.text}',
                                      style: pw.TextStyle(
                                        color: pdfWhite,
                                        fontSize: 7,
                                        fontWeight: pw.FontWeight.bold,
                                        letterSpacing: 0.8,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),

                    ],
                  ),
                ),
                // ════ END CARD ════════════════════════════════════════

                // ── Optional note below card ─────────────────────────
                if (noteText.isNotEmpty) ...[
                  pw.SizedBox(height: 20),
                  pw.Container(
                    width: 480,
                    padding: const pw.EdgeInsets.symmetric(
                        horizontal: 20, vertical: 12),
                    decoration: pw.BoxDecoration(
                      color: PdfColor.fromInt(0xFFE8F5EE),
                      borderRadius: pw.BorderRadius.circular(10),
                      border: pw.Border.all(
                          color: PdfColor.fromInt(0xFFD5E8DC)),
                    ),
                    child: pw.Row(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        pw.Text('💬  ',
                            style: pw.TextStyle(fontSize: 11)),
                        pw.Expanded(
                          child: pw.Text(
                            noteText,
                            style: pw.TextStyle(
                              color: PdfColor.fromInt(0xFF4E6B57),
                              fontSize: 11,
                              fontStyle: pw.FontStyle.italic,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],

                pw.SizedBox(height: 28),

                // ── Footer ──────────────────────────────────────────
                pw.Container(
                  width: 480,
                  child: pw.Column(
                    children: [
                      pw.Container(
                        height: 1,
                        color: PdfColor.fromInt(0xFFD5E8DC),
                      ),
                      pw.SizedBox(height: 10),
                      pw.Text(
                        'This voucher is redeemable at PLUGIFYSTOREHUB. '
                            'Present this code at checkout to apply your discount.',
                        textAlign: pw.TextAlign.center,
                        style: pw.TextStyle(
                          color: PdfColor.fromInt(0xFF8FA898),
                          fontSize: 8,
                        ),
                      ),
                      pw.SizedBox(height: 6),
                      pw.Text(
                        'www.plugifystorehub.web.com',
                        style: pw.TextStyle(
                          color: PdfColor.fromInt(0xFF1B6B40),
                          fontSize: 8,
                          fontWeight: pw.FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),

              ],
            ),
          ),
        ),
      );

      // ───────────────── SAVE / DOWNLOAD ─────────────────
      final bytes    = await pdf.save();
      final fileName = 'PLUGIFY_${_voucherCode}_${now.millisecondsSinceEpoch}.pdf';

      if (kIsWeb) {
        final blob   = html.Blob([bytes], 'application/pdf');
        final url    = html.Url.createObjectUrlFromBlob(blob);
        final anchor = html.AnchorElement(href: url)
          ..setAttribute("download", fileName)
          ..click();
        html.Url.revokeObjectUrl(url);

        if (mounted) _showSaveSuccessDialog("Downloaded (check browser downloads)");
      } else {
        Directory? dir;
        if (Platform.isAndroid) {
          dir = Directory('/storage/emulated/0/Download');
          if (!await dir.exists()) dir = await getExternalStorageDirectory();
        } else if (Platform.isIOS) {
          dir = await getApplicationDocumentsDirectory();
        } else {
          dir = await getDownloadsDirectory() ??
              await getApplicationDocumentsDirectory();
        }

        final file = File('${dir!.path}/$fileName');
        await file.writeAsBytes(bytes);
        if (mounted) _showSaveSuccessDialog(file.path);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(_snack('Error: $e', isError: true));
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  // ── Success dialog ────────────────────────────────────────────────────
  void _showSaveSuccessDialog(String filePath) {
    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 64, height: 64,
                decoration: const BoxDecoration(
                    color: _C.greenLight, shape: BoxShape.circle),
                child: const Icon(Icons.check_circle_rounded,
                    color: _C.green, size: 36),
              ),
              const SizedBox(height: 16),
              const Text('Voucher Saved!',
                  style: TextStyle(
                      fontSize: 18, fontWeight: FontWeight.w800,
                      color: _C.textDark)),
              const SizedBox(height: 8),
              const Text(
                'Your voucher PDF has been saved to your device.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 13, color: _C.textMid),
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: _C.greenLight,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.folder_open_rounded,
                        color: _C.green, size: 16),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(filePath,
                          style: const TextStyle(
                              fontSize: 10, color: _C.textMid),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              Row(children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(ctx),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: _C.green,
                      side: const BorderSide(color: _C.green),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12)),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                    child: const Text('Close',
                        style: TextStyle(fontWeight: FontWeight.w600)),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () {
                      Navigator.pop(ctx);
                      Share.shareXFiles(
                        [XFile(filePath)],
                        subject: 'PLUGIFYSTORESHUB Gift Voucher',
                      );
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _C.green,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12)),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                    icon: const Icon(Icons.share_rounded, size: 17),
                    label: const Text('Share',
                        style: TextStyle(fontWeight: FontWeight.w600)),
                  ),
                ),
              ]),
            ],
          ),
        ),
      ),
    );
  }

  // ════════════════════════════════════════════════════════════════════
  //  BUILD
  // ════════════════════════════════════════════════════════════════════
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _C.bg,
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: 130,
            pinned: true,
            backgroundColor: _C.greenDark,
            iconTheme: const IconThemeData(color: Colors.white),
            flexibleSpace: FlexibleSpaceBar(
              background: Stack(
                fit: StackFit.expand,
                children: [
                  Container(
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        colors: [Color(0xFF0A2E20), Color(0xFF1B6B40)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                    ),
                  ),
                  Positioned(
                    top: -20, right: -20,
                    child: Container(
                      width: 100, height: 100,
                      decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: Colors.white.withOpacity(0.05)),
                    ),
                  ),
                  Positioned(
                    bottom: -10, left: -10,
                    child: Container(
                      width: 70, height: 70,
                      decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: Colors.white.withOpacity(0.04)),
                    ),
                  ),
                  Align(
                    alignment: Alignment.bottomCenter,
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: 20),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Text('PLUGIFYSTORESHUB',
                              style: TextStyle(
                                  color: Colors.white, fontSize: 22,
                                  fontWeight: FontWeight.w800, letterSpacing: 1)),
                          const SizedBox(height: 3),
                          Text('Gift Voucher Generator',
                              style: TextStyle(
                                  color: Colors.white.withOpacity(0.7),
                                  fontSize: 12)),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            bottom: PreferredSize(
              preferredSize: const Size.fromHeight(1),
              child: Container(height: 1.5, color: _C.gold),
            ),
          ),

          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 20, 16, 60),
              child: Form(
                key: _formKey,
                child: Column(
                  children: [
                    _VoucherPreviewCard(
                      amount   : _amountCtrl.text,
                      recipient: _recipientCtrl.text,
                      code     : _voucherCode,
                      expiry   : _expiryCtrl.text,
                      pulseAnim: _pulseAnim,
                    ),
                    const SizedBox(height: 24),

                    _SectionCard(
                      title   : 'Voucher Details',
                      icon    : Icons.card_giftcard_rounded,
                      children: [
                        _buildField(
                          ctrl     : _recipientCtrl,
                          label    : 'Recipient Name',
                          icon     : Icons.person_outline_rounded,
                          hint     : 'e.g. John Mensah',
                          onChanged: (_) => setState(() {}),
                        ),
                        const SizedBox(height: 12),
                        _buildField(
                          ctrl     : _amountCtrl,
                          label    : 'Voucher Amount (GHS)',
                          icon     : Icons.attach_money_rounded,
                          hint     : '0.00',
                          inputType: const TextInputType.numberWithOptions(decimal: true),
                          onChanged: (_) => setState(() {}),
                          validator: (v) {
                            final d = double.tryParse(v?.trim() ?? '');
                            return (d == null || d <= 0) ? 'Enter a valid amount' : null;
                          },
                        ),
                        const SizedBox(height: 12),
                        GestureDetector(
                          onTap: _pickExpiry,
                          child: AbsorbPointer(
                            child: _buildField(
                              ctrl     : _expiryCtrl,
                              label    : 'Expiry Date',
                              icon     : Icons.calendar_month_rounded,
                              hint     : 'Tap to select',
                              onChanged: (_) => setState(() {}),
                              validator: (v) => (v == null || v.isEmpty)
                                  ? 'Select expiry date' : null,
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        _buildField(
                          ctrl     : _noteCtrl,
                          label    : 'Note (Optional)',
                          icon     : Icons.notes_rounded,
                          hint     : 'e.g. Happy Birthday!',
                          maxLines : 2,
                          onChanged: (_) => setState(() {}),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    _SectionCard(
                      title   : 'Voucher Code',
                      icon    : Icons.qr_code_2_rounded,
                      children: [
                        Row(children: [
                          Expanded(
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 16, vertical: 14),
                              decoration: BoxDecoration(
                                color: _C.goldLight,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: _C.gold, width: 1.5),
                              ),
                              child: Row(children: [
                                const Icon(Icons.confirmation_number_outlined,
                                    color: _C.gold, size: 20),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(_voucherCode,
                                      style: const TextStyle(
                                          fontSize: 18, fontWeight: FontWeight.w800,
                                          color: _C.greenDark, letterSpacing: 2)),
                                ),
                                GestureDetector(
                                  onTap: () {
                                    Clipboard.setData(
                                        ClipboardData(text: _voucherCode));
                                    ScaffoldMessenger.of(context).showSnackBar(
                                        _snack('Code copied!', isError: false));
                                  },
                                  child: const Icon(Icons.copy_rounded,
                                      color: _C.gold, size: 18),
                                ),
                              ]),
                            ),
                          ),
                          const SizedBox(width: 10),
                          GestureDetector(
                            onTap: _generateCode,
                            child: Container(
                              padding: const EdgeInsets.all(13),
                              decoration: BoxDecoration(
                                  color: _C.green,
                                  borderRadius: BorderRadius.circular(12)),
                              child: const Icon(Icons.refresh_rounded,
                                  color: Colors.white, size: 22),
                            ),
                          ),
                        ]),
                        const SizedBox(height: 8),
                        Text('Tap refresh to generate a new code',
                            style: TextStyle(fontSize: 11, color: _C.textLight)),
                      ],
                    ),
                    const SizedBox(height: 28),

                    // ── Save to PDF button ──────────────────────────────
                    _isSaving
                        ? Column(children: [
                      const CircularProgressIndicator(
                          color: _C.green, strokeWidth: 2.5),
                      const SizedBox(height: 10),
                      const Text('Saving voucher...',
                          style: TextStyle(
                              color: _C.textMid, fontSize: 13)),
                    ])
                        : GestureDetector(
                      onTap: _saveVoucher,
                      child: Container(
                        width: double.infinity,
                        height: 56,
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [Color(0xFF0D3B2E), Color(0xFF1B8A4A)],
                            begin: Alignment.centerLeft,
                            end: Alignment.centerRight,
                          ),
                          borderRadius: BorderRadius.circular(16),
                          boxShadow: [
                            BoxShadow(
                              color: _C.green.withOpacity(0.35),
                              blurRadius: 16,
                              offset: const Offset(0, 6),
                            )
                          ],
                        ),
                        child: const Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.download_for_offline_rounded,
                                color: Colors.white, size: 22),
                            SizedBox(width: 10),
                            Text('Save Voucher as PDF',
                                style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 16,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: 0.3)),
                          ],
                        ),
                      ),
                    ),

                    const SizedBox(height: 12),
                    TextButton.icon(
                      onPressed: () {
                        _amountCtrl.clear();
                        _recipientCtrl.clear();
                        _expiryCtrl.clear();
                        _noteCtrl.clear();
                        _generateCode();
                        setState(() {});
                      },
                      icon: const Icon(Icons.restart_alt_rounded,
                          size: 17, color: _C.textMid),
                      label: const Text('Reset Form',
                          style: TextStyle(color: _C.textMid, fontSize: 13)),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildField({
    required TextEditingController ctrl,
    required String label,
    required IconData icon,
    String? hint,
    int maxLines            = 1,
    TextInputType inputType = TextInputType.text,
    required void Function(String) onChanged,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller  : ctrl,
      keyboardType: inputType,
      maxLines    : maxLines,
      onChanged   : onChanged,
      validator   : validator ?? (v) => null,
      style: const TextStyle(
          color: _C.textDark, fontSize: 14, fontWeight: FontWeight.w500),
      decoration: InputDecoration(
        labelText : label,
        hintText  : hint,
        labelStyle: const TextStyle(color: _C.textLight, fontSize: 13),
        hintStyle : TextStyle(color: _C.textLight.withOpacity(0.6), fontSize: 13),
        prefixIcon: Icon(icon, color: _C.green, size: 20),
        filled    : true,
        fillColor : const Color(0xFFF0F7F3),
        contentPadding: const EdgeInsets.symmetric(vertical: 15, horizontal: 14),
        border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(13), borderSide: BorderSide.none),
        enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(13),
            borderSide: const BorderSide(color: Color(0xFFD5E8DC), width: 1.2)),
        focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(13),
            borderSide: const BorderSide(color: _C.green, width: 1.8)),
        errorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(13),
            borderSide: const BorderSide(color: Colors.redAccent, width: 1.2)),
      ),
    );
  }

  SnackBar _snack(String msg, {required bool isError}) => SnackBar(
    content: Row(children: [
      Icon(isError ? Icons.error_outline : Icons.check_circle_outline,
          color: Colors.white, size: 17),
      const SizedBox(width: 8),
      Text(msg, style: const TextStyle(fontWeight: FontWeight.w600)),
    ]),
    backgroundColor: isError ? Colors.redAccent : _C.green,
    behavior: SnackBarBehavior.floating,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
    margin: const EdgeInsets.all(14),
  );
}

// ═════════════════════════════════════════════════════════════════════
//  Voucher Preview Card
// ═════════════════════════════════════════════════════════════════════
class _VoucherPreviewCard extends StatelessWidget {
  final String amount;
  final String recipient;
  final String code;
  final String expiry;
  final Animation<double> pulseAnim;

  const _VoucherPreviewCard({
    required this.amount,
    required this.recipient,
    required this.code,
    required this.expiry,
    required this.pulseAnim,
  });

  @override
  Widget build(BuildContext context) {
    return ScaleTransition(
      scale: pulseAnim,
      child: Container(
        height: 130,
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFF0A2E20), Color(0xFF1B6B40)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF1B8A4A).withOpacity(0.35),
              blurRadius: 20,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Stack(children: [
          Positioned(
            top: -15, right: -15,
            child: Container(
              width: 80, height: 80,
              decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white.withOpacity(0.05)),
            ),
          ),
          // ── Left brand panel with logo image ───────────────────────
          Positioned(
            left: 0, top: 0, bottom: 0, width: 85,
            child: Container(
              decoration: const BoxDecoration(
                color: Color(0xFF145F34),
                borderRadius: BorderRadius.only(
                  topLeft: Radius.circular(20),
                  bottomLeft: Radius.circular(20),
                ),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  // Gold circle with logo image
                  Container(
                    width: 42, height: 42,
                    decoration: const BoxDecoration(
                        color: _C.gold, shape: BoxShape.circle),
                    child: ClipOval(
                      child: Image.asset(
                        'assets/images/picc.jpg',
                        width: 42,
                        height: 42,
                        fit: BoxFit.cover,
                        // Fallback if image fails to load
                        errorBuilder: (context, error, stackTrace) => const Center(
                          child: Text(
                            'PS',
                            style: TextStyle(
                              color: Color(0xFF0D3B2E),
                              fontWeight: FontWeight.w800,
                              fontSize: 14,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  const Text('PLUGIFYSTORESHUB',
                      style: TextStyle(
                          color: _C.gold, fontSize: 6,
                          fontWeight: FontWeight.bold, letterSpacing: 1.2)),
                ],
              ),
            ),
          ),
          Positioned(
            left: 100, right: 10, top: 0, bottom: 0,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('GIFT VOUCHER',
                    style: TextStyle(
                        color: _C.gold, fontSize: 8,
                        letterSpacing: 2, fontWeight: FontWeight.bold)),
                const SizedBox(height: 2),
                Text(
                  recipient.isEmpty ? 'Recipient Name' : recipient,
                  style: TextStyle(
                      color: recipient.isEmpty ? Colors.white38 : Colors.white,
                      fontSize: 13, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 6),
                Text(
                  'GHS ${amount.isEmpty ? '0.00' : amount}',
                  style: TextStyle(
                      color: amount.isEmpty ? Colors.white38 : _C.gold,
                      fontSize: 24, fontWeight: FontWeight.w800),
                ),
              ],
            ),
          ),
          Positioned(
            right: 10, bottom: 12,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: _C.goldLight,
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: _C.gold, width: 1),
              ),
              child: Text(code,
                  style: const TextStyle(
                      color: _C.greenDark, fontSize: 9,
                      fontWeight: FontWeight.w800, letterSpacing: 1)),
            ),
          ),
          Positioned(
            right: 10, top: 14,
            child: Text(
              expiry.isEmpty ? 'Expiry: --/--/----' : 'Expires: $expiry',
              style: TextStyle(
                  color: expiry.isEmpty ? Colors.white24 : Colors.white60,
                  fontSize: 9),
            ),
          ),
        ]),
      ),
    );
  }
}

// ═════════════════════════════════════════════════════════════════════
//  Section card
// ═════════════════════════════════════════════════════════════════════
class _SectionCard extends StatelessWidget {
  final String title;
  final IconData icon;
  final List<Widget> children;
  const _SectionCard(
      {required this.title, required this.icon, required this.children});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0D3B2E).withOpacity(0.07),
            blurRadius: 20, offset: const Offset(0, 5),
          ),
        ],
        border: Border.all(color: _C.border.withOpacity(0.7)),
      ),
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Container(
              padding: const EdgeInsets.all(7),
              decoration: BoxDecoration(
                  color: _C.greenLight, borderRadius: BorderRadius.circular(9)),
              child: Icon(icon, color: _C.green, size: 17),
            ),
            const SizedBox(width: 10),
            Text(title,
                style: const TextStyle(
                    fontSize: 14, fontWeight: FontWeight.w700, color: _C.textDark)),
          ]),
          const SizedBox(height: 14),
          Container(
            height: 1,
            decoration: BoxDecoration(
              gradient: LinearGradient(colors: [
                _C.border.withOpacity(0), _C.border, _C.border.withOpacity(0),
              ]),
            ),
          ),
          const SizedBox(height: 14),
          ...children,
        ],
      ),
    );
  }
}