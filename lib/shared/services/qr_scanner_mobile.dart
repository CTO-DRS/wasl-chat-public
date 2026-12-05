import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:qr_flutter/qr_flutter.dart';

import 'package:wasl_chat/shared/theme.dart';

/// صفحة مسح رمز QR — تعيد نص أول رمز مقروء أو null عند الإلغاء.
/// كاميرا + فلاش + تبديل الكاميرا + قراءة من صورة في المعرض،
/// و«رمزي» اختيارياً ليمسحك الطرف الآخر من نفس الشاشة.
class _QrScannerPage extends StatefulWidget {
  const _QrScannerPage({this.title, this.hint, this.myLink});
  final String? title;
  final String? hint;
  final Future<String?> Function()? myLink;
  @override
  State<_QrScannerPage> createState() => _QrScannerPageState();
}

class _QrScannerPageState extends State<_QrScannerPage> with SingleTickerProviderStateMixin {
  final _ctrl = MobileScannerController(formats: const [BarcodeFormat.qrCode]);
  late final AnimationController _line =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 1800))
        ..repeat(reverse: true);
  bool _done = false;
  bool _busy = false;

  @override
  void dispose() {
    _line.dispose();
    _ctrl.dispose();
    super.dispose();
  }

  void _found(BarcodeCapture capture) {
    if (_done) return;
    for (final b in capture.barcodes) {
      final v = b.rawValue;
      if (v == null || v.isEmpty) continue;
      _done = true;
      HapticFeedback.mediumImpact();
      Navigator.of(context).pop(v);
      return;
    }
  }

  Future<void> _fromGallery() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final img = await ImagePicker().pickImage(source: ImageSource.gallery);
      if (img == null || !mounted) return;
      final ok = await _ctrl.analyzeImage(img.path);
      if (!ok && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('لم أجد رمز QR في هذه الصورة')));
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('تعذّرت قراءة الصورة')));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _showMine() async {
    final link = await widget.myLink!.call();
    if (!mounted) return;
    if (link == null) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('اختر اسم مستخدم من ملفك أولاً ليصير لك رمز')));
      return;
    }
    await showDialog<void>(
      context: context,
      builder: (c) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(WaslRadius.xxl)),
        child: Padding(
          padding: const EdgeInsets.all(WaslSpace.xl),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Text('رمزي', style: TextStyle(fontSize: WaslFont.titleLarge, fontWeight: FontWeight.w800)),
            const SizedBox(height: WaslSpace.md),
            Container(
              padding: const EdgeInsets.all(WaslSpace.md),
              decoration: BoxDecoration(
                  color: Colors.white, borderRadius: BorderRadius.circular(WaslRadius.lg)),
              child: QrImageView(data: link, size: 220),
            ),
            const SizedBox(height: WaslSpace.sm),
            Text(link, textDirection: TextDirection.ltr,
                style: TextStyle(fontSize: WaslFont.small, color: c.textTertiary)),
            const SizedBox(height: WaslSpace.sm),
            const Text('من يمسحه يفتح محادثة معك مباشرة', textAlign: TextAlign.center),
          ]),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    const box = 250.0;
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        title: Text(widget.title ?? 'امسح رمز الطرف الآخر'),
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        actions: [
          ValueListenableBuilder<TorchState>(
            valueListenable: _ctrl.torchState,
            builder: (_, t, _) => IconButton(
              tooltip: 'الفلاش',
              icon: Icon(t == TorchState.on ? Icons.flash_on_rounded : Icons.flash_off_rounded),
              onPressed: _ctrl.toggleTorch,
            ),
          ),
          IconButton(
            tooltip: 'تبديل الكاميرا',
            icon: const Icon(Icons.cameraswitch_outlined),
            onPressed: _ctrl.switchCamera,
          ),
        ],
      ),
      body: Stack(children: [
        MobileScanner(
          controller: _ctrl,
          onDetect: _found,
          errorBuilder: (context, error, child) => Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Text(
                'تعذّر تشغيل الكاميرا. امنح صلاحية الكاميرا، أو اقرأ الرمز من صورة في المعرض.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.white.withValues(alpha: 0.85), height: 1.6),
              ),
            ),
          ),
        ),
        // إطار إرشادي بخط مسح يتحرك بلون الهوية
        Center(
          child: SizedBox(
            width: box,
            height: box,
            child: Stack(children: [
              Container(
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.white70, width: 2),
                  borderRadius: BorderRadius.circular(24),
                ),
              ),
              AnimatedBuilder(
                animation: _line,
                builder: (_, _) => Positioned(
                  left: 14,
                  right: 14,
                  top: 14 + (box - 30) * _line.value,
                  child: Container(
                    height: 2,
                    decoration: BoxDecoration(
                      gradient: WaslColors.gradient,
                      boxShadow: [
                        BoxShadow(color: WaslColors.teal.withValues(alpha: 0.6), blurRadius: 10),
                      ],
                    ),
                  ),
                ),
              ),
            ]),
          ),
        ),
        Align(
          alignment: Alignment.bottomCenter,
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(WaslSpace.xl),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Text(
                  widget.hint ?? 'وجّه الكاميرا نحو رمز QR الظاهر في شاشة «رمز الأمان» عند الطرف الآخر',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.white.withValues(alpha: 0.85), height: 1.5),
                ),
                const SizedBox(height: WaslSpace.lg),
                Wrap(spacing: WaslSpace.md, runSpacing: WaslSpace.sm, alignment: WrapAlignment.center, children: [
                  FilledButton.tonalIcon(
                    key: const Key('qr-gallery'),
                    onPressed: _busy ? null : _fromGallery,
                    icon: const Icon(Icons.photo_library_outlined),
                    label: const Text('من المعرض'),
                  ),
                  if (widget.myLink != null)
                    FilledButton.tonalIcon(
                      key: const Key('qr-mine'),
                      onPressed: _showMine,
                      icon: const Icon(Icons.qr_code_2_rounded),
                      label: const Text('رمزي'),
                    ),
                ]),
              ]),
            ),
          ),
        ),
      ]),
    );
  }
}

/// يفتح صفحة المسح ويعيد نص الرمز أو null
Future<String?> scanQrCode(
  BuildContext context, {
  String? title,
  String? hint,
  Future<String?> Function()? myLink,
}) =>
    Navigator.of(context).push<String>(
      MaterialPageRoute(
          builder: (_) => _QrScannerPage(title: title, hint: hint, myLink: myLink)),
    );
