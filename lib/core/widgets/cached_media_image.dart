import 'dart:convert';
import 'dart:typed_data';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import '../constants/app_colors.dart';

/// Універсальний віджет для відображення зображень з мережі (з кешуванням
/// через `cached_network_image`) або з локального `data:image/...;base64,...` URI.
class CachedMediaImage extends StatelessWidget {
  final String imageUrl;
  final double? width;
  final double? height;
  final BoxFit fit;
  final Widget? fallback;

  const CachedMediaImage({
    super.key,
    required this.imageUrl,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
    this.fallback,
  });

  Uint8List? _decodeDataUri(String uri) {
    if (!uri.startsWith('data:')) return null;
    final commaIdx = uri.indexOf(',');
    if (commaIdx == -1) return null;
    try {
      return base64Decode(uri.substring(commaIdx + 1));
    } catch (_) {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final defaultFallback = fallback ??
        const Center(
          child: Icon(Icons.image_outlined, color: AppColors.primary, size: 32),
        );

    final bytes = _decodeDataUri(imageUrl);
    if (bytes != null) {
      return Image.memory(
        bytes,
        width: width,
        height: height,
        fit: fit,
        errorBuilder: (_, __, ___) => defaultFallback,
      );
    }

    if (imageUrl.startsWith('http://') || imageUrl.startsWith('https://')) {
      return CachedNetworkImage(
        imageUrl: imageUrl,
        width: width,
        height: height,
        fit: fit,
        placeholder: (_, __) => const Center(
          child: SizedBox(
            width: 22,
            height: 22,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: AppColors.primary,
            ),
          ),
        ),
        errorWidget: (_, __, ___) => defaultFallback,
      );
    }

    return defaultFallback;
  }
}
