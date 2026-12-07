import 'dart:io';

import 'package:flutter/material.dart';
import 'package:qr_code_scanner_plus/qr_code_scanner_plus.dart';
import 'package:simple_barcode_scanner/constant.dart';
import 'package:simple_barcode_scanner/enum.dart';

/// ZXing based scanner for Android devices without Google Play Services (e.g. Huawei).
///
/// Unlike flutter_barcode_scanner (native full screen activity), this scanner is a
/// Flutter widget, so it is wrapped in a [Scaffold] with a title and back button,
/// same as the Windows scanner.
class ZxingBarcodeScanner extends StatefulWidget {
  final String lineColor;
  final bool isShowFlashIcon;
  final ScanType scanType;
  final Function(String) onScanned;
  final String? appBarTitle;
  final bool? centerTitle;

  const ZxingBarcodeScanner({
    Key? key,
    required this.lineColor,
    required this.isShowFlashIcon,
    required this.scanType,
    required this.onScanned,
    this.appBarTitle,
    this.centerTitle,
  }) : super(key: key);

  @override
  State<ZxingBarcodeScanner> createState() => _ZxingBarcodeScannerState();
}

class _ZxingBarcodeScannerState extends State<ZxingBarcodeScanner> {
  final GlobalKey _qrKey = GlobalKey(debugLabel: 'zxing_scanner');
  QRViewController? _controller;
  bool _isScanned = false;
  bool _isFlashOn = false;

  /// Required for hot reload on Android, the camera keeps using the old view otherwise
  @override
  void reassemble() {
    super.reassemble();
    if (Platform.isAndroid) {
      _controller?.pauseCamera();
    }
    _controller?.resumeCamera();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.appBarTitle ?? kScanPageTitle),
        centerTitle: widget.centerTitle,
        leading: IconButton(
          /// "-1" is the same value flutter_barcode_scanner returns when cancelled
          onPressed: () => widget.onScanned('-1'),
          icon: const Icon(Icons.arrow_back_ios),
        ),
        actions: [
          if (widget.isShowFlashIcon)
            IconButton(
              onPressed: _toggleFlash,
              icon: Icon(_isFlashOn ? Icons.flash_on : Icons.flash_off),
            ),
        ],
      ),
      body: LayoutBuilder(builder: (context, constraints) {
        final shortestSide = constraints.biggest.shortestSide;
        final isQr = widget.scanType == ScanType.qr;
        final cutOutWidth = (isQr ? 0.7 : 0.85) * shortestSide;
        final cutOutHeight = isQr ? cutOutWidth : cutOutWidth * 0.5;
        return QRView(
          key: _qrKey,
          onQRViewCreated: _onQRViewCreated,
          formatsAllowed: _formats,
          overlay: QrScannerOverlayShape(
            borderColor: _parseColor(widget.lineColor),
            borderRadius: 8,
            borderLength: 30,
            borderWidth: 8,
            cutOutWidth: cutOutWidth,
            cutOutHeight: cutOutHeight,
          ),
        );
      }),
    );
  }

  List<BarcodeFormat> get _formats {
    switch (widget.scanType) {
      case ScanType.qr:
        return [BarcodeFormat.qrcode];
      case ScanType.barcode:
        return [
          BarcodeFormat.code39,
          BarcodeFormat.code93,
          BarcodeFormat.code128,
          BarcodeFormat.ean8,
          BarcodeFormat.ean13,
          BarcodeFormat.upcE,
          BarcodeFormat.itf,
        ];
      case ScanType.defaultMode:
        return const [];
    }
  }

  void _onQRViewCreated(QRViewController controller) {
    _controller = controller;
    controller.scannedDataStream.listen((scanData) {
      final code = scanData.code;
      if (_isScanned || code == null || code.isEmpty) return;
      _isScanned = true;
      widget.onScanned(code);
    });
  }

  Future<void> _toggleFlash() async {
    await _controller?.toggleFlash();
    final status = await _controller?.getFlashStatus();
    if (mounted) setState(() => _isFlashOn = status ?? false);
  }

  /// Parse "#ff6666" like color string, falls back to red
  Color _parseColor(String hex) {
    final value = int.tryParse(hex.replaceFirst('#', ''), radix: 16);
    if (value == null) return Colors.red;
    return Color(0xFF000000 | value);
  }
}
