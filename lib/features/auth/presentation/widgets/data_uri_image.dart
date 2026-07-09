// ignore_for_file: avoid_web_libraries_in_flutter, deprecated_member_use
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'dart:ui_web' as ui_web;
import 'package:web/web.dart' as web;

class DataUriImage extends StatelessWidget {
  final String dataUri;
  final double? width;
  final double? height;

  const DataUriImage({
    super.key,
    required this.dataUri,
    this.width,
    this.height,
  });

  @override
  Widget build(BuildContext context) {
    if (kIsWeb) {
      // Use the hash code of the dataUri to create a unique view type id
      final viewId = 'img-${dataUri.hashCode}';
      
      // Register the platform view factory
      ui_web.platformViewRegistry.registerViewFactory(viewId, (int viewId) {
        final element = web.HTMLImageElement()
          ..src = dataUri
          ..style.width = '100%'
          ..style.height = '100%'
          ..style.setProperty('object-fit', 'contain');
        return element;
      });

      return SizedBox(
        width: width ?? 32,
        height: height ?? 32,
        child: HtmlElementView(viewType: viewId),
      );
    } else {
      return SizedBox(
        width: width ?? 32,
        height: height ?? 32,
        child: const Icon(Icons.key),
      );
    }
  }
}
