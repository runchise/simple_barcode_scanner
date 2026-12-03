import 'dart:io';

import 'package:barcode_scan2/barcode_scan2.dart' as zxing;
import 'package:flutter/material.dart';
import 'package:flutter_barcode_scanner/flutter_barcode_scanner.dart';
import 'package:google_api_availability/google_api_availability.dart';
import 'package:simple_barcode_scanner/enum.dart';
import 'package:simple_barcode_scanner/screens/window.dart';

/// Barcode scanner for mobile and desktop devices
class BarcodeScanner extends StatelessWidget {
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
  Widget build(BuildContext context) {
    if (Platform.isWindows) {
      ///Get Window barcode Scanner UI
      return WindowBarcodeScanner(
        lineColor: lineColor,
        cancelButtonText: cancelButtonText,
        isShowFlashIcon: isShowFlashIcon,
        scanType: scanType,
        onScanned: onScanned,
        appBarTitle: appBarTitle,
        centerTitle: centerTitle,
        isShowDebugInfo: isShowDebugInfo,
      );
    } else {
      /// Scan Android and ios barcode scanner with flutter_barcode_scanner
      _scanBarcodeForMobileAndTabDevices();
      return const Scaffold(
        body: Center(
          child: CircularProgressIndicator(),
        ),
      );
    }
  }

  _scanBarcodeForMobileAndTabDevices() async {
    /// Scan barcode for mobile devices
    ScanMode scanMode;
    switch (scanType) {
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
    String barcode;
    if (await _shouldUseZxing()) {
      barcode = await _scanWithZxing();
    } else {
      barcode = await FlutterBarcodeScanner.scanBarcode(
          lineColor, cancelButtonText, isShowFlashIcon, scanMode);
    }
    onScanned(barcode);
  }

  /// flutter_barcode_scanner relies on Google Play Services (Mobile Vision).
  /// On Android devices without it (e.g. Huawei), fall back to ZXing.
  ///
  /// The result is cached for the lifetime of the app, since Play Services
  /// availability does not change in practice. Failed checks are not cached.
  static bool? _useZxingCache;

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

  /// Scan with ZXing (no Google dependency).
  /// Returns "-1" when cancelled or failed, same as flutter_barcode_scanner.
  Future<String> _scanWithZxing() async {
    final List<zxing.BarcodeFormat> formats;
    switch (scanType) {
      case ScanType.qr:
        formats = [zxing.BarcodeFormat.qr];
        break;
      case ScanType.barcode:
        formats = [
          zxing.BarcodeFormat.code39,
          zxing.BarcodeFormat.code93,
          zxing.BarcodeFormat.code128,
          zxing.BarcodeFormat.ean8,
          zxing.BarcodeFormat.ean13,
          zxing.BarcodeFormat.upce,
          zxing.BarcodeFormat.interleaved2of5,
        ];
        break;
      default:
        formats = [];
        break;
    }
    try {
      final result = await zxing.BarcodeScanner.scan(
        options: zxing.ScanOptions(
          restrictFormat: formats,
          strings: {
            'cancel': cancelButtonText,
            'flash_on': 'Flash on',
            'flash_off': 'Flash off',
          },
        ),
      );
      if (result.type == zxing.ResultType.Barcode) {
        return result.rawContent;
      }
      return '-1';
    } catch (_) {
      return '-1';
    }
  }
}
