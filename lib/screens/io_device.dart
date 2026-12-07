import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_barcode_scanner/flutter_barcode_scanner.dart';
import 'package:google_api_availability/google_api_availability.dart';
import 'package:simple_barcode_scanner/enum.dart';
import 'package:simple_barcode_scanner/screens/window.dart';
import 'package:simple_barcode_scanner/screens/zxing_scanner.dart';

/// Barcode scanner for mobile and desktop devices
class BarcodeScanner extends StatefulWidget {
  final String lineColor;
  final String cancelButtonText;
  final bool isShowFlashIcon;
  final ScanType scanType;
  final Function(String) onScanned;
  final String? appBarTitle;
  final bool? centerTitle;
  final bool isShowDebugInfo;
  const BarcodeScanner({
    Key? key,
    required this.lineColor,
    required this.cancelButtonText,
    required this.isShowFlashIcon,
    required this.scanType,
    required this.onScanned,
    this.appBarTitle,
    this.centerTitle,
    this.isShowDebugInfo = false,
  }) : super(key: key);

  @override
  State<BarcodeScanner> createState() => _BarcodeScannerState();
}

class _BarcodeScannerState extends State<BarcodeScanner> {
  /// flutter_barcode_scanner relies on Google Play Services (Mobile Vision).
  /// On Android devices without it (e.g. Huawei), a ZXing scanner widget is used instead.
  ///
  /// The result is cached for the lifetime of the app, since Play Services
  /// availability does not change in practice. Failed checks are not cached.
  static bool? _useZxingCache;

  Future<bool>? _useZxingFuture;

  @override
  void initState() {
    super.initState();
    if (!Platform.isWindows) {
      _useZxingFuture = _shouldUseZxing();

      /// Scan with flutter_barcode_scanner once the check says Play Services is available
      _useZxingFuture!.then((useZxing) {
        if (!useZxing) _scanBarcodeForMobileAndTabDevices();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (Platform.isWindows) {
      ///Get Window barcode Scanner UI
      return WindowBarcodeScanner(
        lineColor: widget.lineColor,
        cancelButtonText: widget.cancelButtonText,
        isShowFlashIcon: widget.isShowFlashIcon,
        scanType: widget.scanType,
        onScanned: widget.onScanned,
        appBarTitle: widget.appBarTitle,
        centerTitle: widget.centerTitle,
        isShowDebugInfo: widget.isShowDebugInfo,
      );
    }

    return FutureBuilder<bool>(
      future: _useZxingFuture,
      builder: (context, snapshot) {
        if (snapshot.data == true) {
          /// Google Play Services is not available, scan with ZXing inside a Scaffold
          return ZxingBarcodeScanner(
            lineColor: widget.lineColor,
            isShowFlashIcon: widget.isShowFlashIcon,
            scanType: widget.scanType,
            onScanned: widget.onScanned,
            appBarTitle: widget.appBarTitle,
            centerTitle: widget.centerTitle,
          );
        }

        /// Scan Android and ios barcode scanner with flutter_barcode_scanner
        return const Scaffold(
          body: Center(
            child: CircularProgressIndicator(),
          ),
        );
      },
    );
  }

  Future<bool> _shouldUseZxing() async {
    if (!Platform.isAndroid) return false;
    final cached = _useZxingCache;
    if (cached != null) return cached;
    try {
      final availability = await GoogleApiAvailability.instance
          .checkGooglePlayServicesAvailability();
      return _useZxingCache =
          availability != GooglePlayServicesAvailability.success;
    } catch (_) {
      // Could not determine availability, assume it is missing for this scan
      // but retry the check next time.
      return true;
    }
  }

  _scanBarcodeForMobileAndTabDevices() async {
    /// Scan barcode for mobile devices
    ScanMode scanMode;
    switch (widget.scanType) {
      case ScanType.barcode:
        scanMode = ScanMode.BARCODE;
        break;
      case ScanType.qr:
        scanMode = ScanMode.QR;
        break;
      default:
        scanMode = ScanMode.DEFAULT;
        break;
    }
    String barcode = await FlutterBarcodeScanner.scanBarcode(
        widget.lineColor,
        widget.cancelButtonText,
        widget.isShowFlashIcon,
        scanMode);
    widget.onScanned(barcode);
  }
}
