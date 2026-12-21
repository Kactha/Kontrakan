import 'dart:convert';
import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

/// Displays either an HTTP(S) network image or a `data:image/...;base64,...` URI.
class SmartImage extends StatelessWidget {
  final String source;
  final double? width;
  final double? height;
  final BoxFit fit;
  final Widget? fallback;

  const SmartImage({
    super.key,
    required this.source,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
    this.fallback,
  });

  Widget _defaultFallback() {
    return fallback ??
        Container(
          width: width,
          height: height,
          color: const Color(0xFFF1F5F9),
          child: const Center(
            child: Icon(
              Icons.apartment_rounded,
              color: AppTheme.textMuted,
              size: 28,
            ),
          ),
        );
  }

  @override
  Widget build(BuildContext context) {
    if (source.startsWith('data:image/')) {
      try {
        final commaIdx = source.indexOf(',');
        if (commaIdx == -1) return _defaultFallback();
        final bytes = base64Decode(source.substring(commaIdx + 1));
        return Image.memory(
          bytes,
          width: width,
          height: height,
          fit: fit,
          errorBuilder: (_, _, _) => _defaultFallback(),
        );
      } catch (_) {
        return _defaultFallback();
      }
    }

    if (source.isEmpty) return _defaultFallback();

    return Image.network(
      source,
      width: width,
      height: height,
      fit: fit,
      errorBuilder: (_, _, _) => _defaultFallback(),
      loadingBuilder: (context, child, loadingProgress) {
        if (loadingProgress == null) return child;
        return Container(
          width: width,
          height: height,
          color: const Color(0xFFF8FAFC),
          child: const Center(
            child: SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                valueColor: AlwaysStoppedAnimation(AppTheme.primary),
              ),
            ),
          ),
        );
      },
    );
  }
}
