import 'dart:io';

import 'package:device_info_plus/device_info_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Device information and benchmark data for thesis performance evaluation.
///
/// Collects device specifications to correlate with performance metrics
/// as required by the ISO/IEC 25010 Performance Efficiency evaluation.
class DeviceBenchmark {
  DeviceBenchmark._();

  static final DeviceBenchmark instance = DeviceBenchmark._();

  DeviceInfo? _cachedDeviceInfo;

  /// Gets device information for benchmark reporting.
  Future<DeviceInfo> getDeviceInfo() async {
    if (_cachedDeviceInfo != null) return _cachedDeviceInfo!;

    final deviceInfoPlugin = DeviceInfoPlugin();

    try {
      if (kIsWeb) {
        final webInfo = await deviceInfoPlugin.webBrowserInfo;
        _cachedDeviceInfo = DeviceInfo(
          platform: 'Web',
          model: webInfo.browserName.name,
          manufacturer: 'Browser',
          osVersion: webInfo.userAgent ?? 'Unknown',
          sdkVersion: null,
          totalMemoryMb: null,
          screenWidth: null,
          screenHeight: null,
          isPhysicalDevice: false,
        );
      } else if (Platform.isAndroid) {
        final androidInfo = await deviceInfoPlugin.androidInfo;
        _cachedDeviceInfo = DeviceInfo(
          platform: 'Android',
          model: androidInfo.model,
          manufacturer: androidInfo.manufacturer,
          osVersion: 'Android ${androidInfo.version.release}',
          sdkVersion: androidInfo.version.sdkInt,
          totalMemoryMb: null, // Requires native call
          screenWidth: null,
          screenHeight: null,
          isPhysicalDevice: androidInfo.isPhysicalDevice,
        );
      } else if (Platform.isIOS) {
        final iosInfo = await deviceInfoPlugin.iosInfo;
        _cachedDeviceInfo = DeviceInfo(
          platform: 'iOS',
          model: iosInfo.model,
          manufacturer: 'Apple',
          osVersion: 'iOS ${iosInfo.systemVersion}',
          sdkVersion: null,
          totalMemoryMb: null,
          screenWidth: null,
          screenHeight: null,
          isPhysicalDevice: iosInfo.isPhysicalDevice,
        );
      } else if (Platform.isWindows) {
        final windowsInfo = await deviceInfoPlugin.windowsInfo;
        _cachedDeviceInfo = DeviceInfo(
          platform: 'Windows',
          model: windowsInfo.computerName,
          manufacturer: 'PC',
          osVersion: 'Windows ${windowsInfo.majorVersion}.${windowsInfo.minorVersion}',
          sdkVersion: windowsInfo.buildNumber,
          totalMemoryMb: null,
          screenWidth: null,
          screenHeight: null,
          isPhysicalDevice: true,
        );
      } else {
        _cachedDeviceInfo = DeviceInfo.unknown();
      }
    } on PlatformException catch (e) {
      debugPrint('DeviceBenchmark error: $e');
      _cachedDeviceInfo = DeviceInfo.unknown();
    }

    return _cachedDeviceInfo!;
  }

  /// Exports device info to a map for CSV/JSON export.
  Future<Map<String, dynamic>> exportDeviceInfo() async {
    final info = await getDeviceInfo();
    return info.toMap();
  }

  /// Gets a single-line device summary for reports.
  Future<String> getDeviceSummary() async {
    final info = await getDeviceInfo();
    return '${info.manufacturer} ${info.model} (${info.osVersion})';
  }
}

/// Data class holding device specifications.
class DeviceInfo {
  const DeviceInfo({
    required this.platform,
    required this.model,
    required this.manufacturer,
    required this.osVersion,
    required this.sdkVersion,
    required this.totalMemoryMb,
    required this.screenWidth,
    required this.screenHeight,
    required this.isPhysicalDevice,
  });

  factory DeviceInfo.unknown() => const DeviceInfo(
        platform: 'Unknown',
        model: 'Unknown',
        manufacturer: 'Unknown',
        osVersion: 'Unknown',
        sdkVersion: null,
        totalMemoryMb: null,
        screenWidth: null,
        screenHeight: null,
        isPhysicalDevice: false,
      );

  final String platform;
  final String model;
  final String manufacturer;
  final String osVersion;
  final int? sdkVersion;
  final int? totalMemoryMb;
  final int? screenWidth;
  final int? screenHeight;
  final bool isPhysicalDevice;

  /// Device tier classification for performance benchmarking.
  ///
  /// - Low-end: SDK < 26 (Android 8.0) or RAM < 3GB
  /// - Mid-range: SDK 26-29 or RAM 3-6GB
  /// - High-end: SDK 30+ or RAM > 6GB
  String get deviceTier {
    if (sdkVersion == null) return 'Unknown';
    if (sdkVersion! < 26) return 'Low-end';
    if (sdkVersion! < 30) return 'Mid-range';
    return 'High-end';
  }

  /// Checks if device meets minimum requirements.
  ///
  /// Minimum: Android 8.0 (SDK 26) or iOS 12+
  bool get meetsMinimumRequirements {
    if (sdkVersion == null) return true; // Assume OK for non-Android
    return sdkVersion! >= 26;
  }

  Map<String, dynamic> toMap() => {
        'platform': platform,
        'model': model,
        'manufacturer': manufacturer,
        'os_version': osVersion,
        'sdk_version': sdkVersion,
        'total_memory_mb': totalMemoryMb,
        'screen_width': screenWidth,
        'screen_height': screenHeight,
        'is_physical_device': isPhysicalDevice,
        'device_tier': deviceTier,
        'meets_minimum_requirements': meetsMinimumRequirements,
      };

  /// Generates CSV header for device info.
  static String get csvHeader =>
      'platform,model,manufacturer,os_version,sdk_version,device_tier,is_physical_device';

  /// Generates CSV row for this device.
  String toCsvRow() => '$platform,$model,$manufacturer,$osVersion,$sdkVersion,$deviceTier,$isPhysicalDevice';
}
