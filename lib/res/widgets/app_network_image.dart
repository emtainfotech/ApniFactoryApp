import 'package:apni_factory/res/asset_image.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

/// Disk-and-memory cached network image widget with Flipkart/Amazon-style shimmer placeholder.
class AppNetworkImage extends StatelessWidget {
  final String? imageUrl;
  final double? width;
  final double? height;
  final BoxFit fit;
  final BorderRadius? borderRadius;
  final IconData fallbackIcon;

  const AppNetworkImage({
    super.key,
    required this.imageUrl,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
    this.borderRadius,
    this.fallbackIcon = Icons.image_not_supported_outlined,
  });

  int? _boundedCacheDimension(double? logicalSize) {
    if (logicalSize == null || !logicalSize.isFinite || logicalSize <= 0) {
      return null;
    }
    return (logicalSize * 2).round().clamp(64, 800);
  }

  @override
  Widget build(BuildContext context) {
    final String url = AppAssetImage.buildStorageImageUrl(imageUrl);
    Widget child;

    if (url.isEmpty ||
        (!url.startsWith('http://') && !url.startsWith('https://'))) {
      child = _fallbackBox();
    } else {
      final int? cacheW = _boundedCacheDimension(width);
      final int? cacheH = _boundedCacheDimension(height);

      child = CachedNetworkImage(
        imageUrl: url,
        cacheKey: url,
        width: width,
        height: height,
        fit: fit,
        fadeInDuration: const Duration(milliseconds: 220),
        fadeOutDuration: const Duration(milliseconds: 100),
        memCacheWidth: cacheW,
        memCacheHeight: cacheH,
        maxWidthDiskCache: 900,
        maxHeightDiskCache: 900,
        placeholder: (context, _) => AppShimmerBox(
          width: width,
          height: height,
          borderRadius: borderRadius,
        ),
        errorWidget: (context, _, __) => _fallbackBox(),
      );
    }

    if (borderRadius != null) {
      return ClipRRect(
        borderRadius: borderRadius!,
        child: child,
      );
    }
    return child;
  }

  Widget _fallbackBox() {
    return Container(
      width: width,
      height: height,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFF8FAFC), Color(0xFFF1F5F9)],
        ),
      ),
      alignment: Alignment.center,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            fallbackIcon,
            color: const Color(0xFF94A3B8),
            size: (width != null && width! < 70) ? 20 : 28,
          ),
          if (width != null && width! >= 90) ...[
            const SizedBox(height: 3),
            const Text(
              'APNI FACTORY',
              style: TextStyle(
                fontSize: 7.5,
                fontWeight: FontWeight.w700,
                color: Color(0xFF94A3B8),
                letterSpacing: 0.5,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Lightweight animated shimmer box for lazy image and catalog placeholders.
class AppShimmerBox extends StatefulWidget {
  final double? width;
  final double? height;
  final BorderRadius? borderRadius;

  const AppShimmerBox({
    super.key,
    this.width,
    this.height,
    this.borderRadius,
  });

  @override
  State<AppShimmerBox> createState() => _AppShimmerBoxState();
}

class _AppShimmerBoxState extends State<AppShimmerBox>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final double slide = (_controller.value * 2.4) - 1.2;
        return Container(
          width: widget.width,
          height: widget.height,
          decoration: BoxDecoration(
            borderRadius: widget.borderRadius,
            gradient: LinearGradient(
              begin: Alignment(slide - 0.8, -0.2),
              end: Alignment(slide + 0.8, 0.2),
              colors: const [
                Color(0xFFF1F5F9),
                Color(0xFFE2E8F0),
                Color(0xFFF1F5F9),
              ],
            ),
          ),
        );
      },
    );
  }
}
