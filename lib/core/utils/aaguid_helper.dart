import 'dart:convert';
import 'package:flutter/services.dart';

class AaguidHelper {
  static Map<String, dynamic>? _data;

  static Future<void> init() async {
    if (_data != null) return;
    try {
      final jsonString = await rootBundle.loadString('assets/aaguids.json');
      _data = json.decode(jsonString) as Map<String, dynamic>;
    } catch (e) {
      _data = {};
    }
  }

  static String? getProviderName(String? aaguid) {
    if (aaguid == null || _data == null) return null;
    final entry = _data![aaguid.toLowerCase()];
    if (entry is Map) {
      return entry['name'] as String?;
    }
    return null;
  }

  static String? getIconDataUri(String? aaguid, {bool isDark = false}) {
    if (aaguid == null || _data == null) return null;
    final entry = _data![aaguid.toLowerCase()];
    if (entry is Map) {
      return (isDark ? entry['icon_dark'] : entry['icon_light']) as String? ?? entry['icon_light'] as String?;
    }
    return null;
  }
}
