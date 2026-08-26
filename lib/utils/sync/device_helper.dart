import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:device_info_plus/device_info_plus.dart';

class DeviceSummary {
  final String model;
  final String platform;
  final IconData icon;

  const DeviceSummary({required this.model, required this.platform, required this.icon});
}

class DeviceHelper {
  static final DeviceInfoPlugin deviceInfo = DeviceInfoPlugin();

  static Future<DeviceSummary> getDeviceSummary() async {
    if (kIsWeb) {
      final info = await deviceInfo.webBrowserInfo;
      return DeviceSummary(
        model: info.browserName.name.toUpperCase(),
        platform: 'Web Browser',
        icon: Icons.language,
      );
    }

    try {
      if (Platform.isAndroid) {
        final info = await deviceInfo.androidInfo;
        final brand = capitalize(info.brand);
        final model = info.model;
        final name = model.toLowerCase().startsWith(brand.toLowerCase()) ? model : '$brand $model';
        final os = 'Android ${info.version.release}';
        return DeviceSummary(
          model: name,
          platform: os,
          icon: Icons.phone_android,
        );
      } else if (Platform.isWindows) {
        final info = await deviceInfo.windowsInfo;
        final name = info.computerName.isNotEmpty ? info.computerName : 'Windows PC';
        final os = info.productName.isNotEmpty ? info.productName : 'Windows';
        return DeviceSummary(
          model: name,
          platform: os,
          icon: Icons.laptop_windows,
        );
      }
    } catch (_) {}

    return const DeviceSummary(
      model: 'CipherAuth Device',
      platform: 'Unknown OS',
      icon: Icons.devices,
    );
  }

  static String capitalize(String s) {
    if (s.isEmpty) return s;
    return s[0].toUpperCase() + s.substring(1);
  }

  static IconData getIconForPlatform(String? platformStr) {
    if (platformStr == null) return Icons.devices;
    final lower = platformStr.toLowerCase();
    if (lower.contains('android')) return Icons.phone_android;
    if (lower.contains('windows') || lower.contains('win')) return Icons.laptop_windows;
    return Icons.devices;
  }
}
