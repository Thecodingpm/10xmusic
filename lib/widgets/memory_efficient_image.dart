import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';

/// Optimized memory-efficient image widget
/// Automatically resizes images and manages memory
class MemoryEfficientImage extends StatelessWidget {
  final String? imageUrl;
  final double width;
  final double height;
  final BoxFit fit;
  final Widget? placeholder;
  final Widget? errorWidget;
  final bool isCircle;

  const MemoryEfficientImage({
    Key? key,
    required this.imageUrl,
    required this.width,
    required this.height,
    this.fit = BoxFit.cover,
    this.placeholder,
    this.errorWidget,
    this.isCircle = false,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    if (imageUrl == null || imageUrl!.isEmpty) {
      return _buildPlaceholder();
    }

    return CachedNetworkImage(
      imageUrl: imageUrl!,
      width: width,
      height: height,
      fit: fit,
      memCacheWidth: (width * 2).toInt(), // Limit memory cache size
      memCacheHeight: (height * 2).toInt(),
      maxWidthDiskCache: 800, // Max disk cache resolution
      maxHeightDiskCache: 800,
      placeholder: (context, url) => placeholder ?? _buildPlaceholder(),
      errorWidget: (context, url, error) => errorWidget ?? _buildError(),
    );
  }

  Widget _buildPlaceholder() {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: const Color(0xFF282828),
        shape: isCircle ? BoxShape.circle : BoxShape.rectangle,
      ),
      child: const Center(
        child: Icon(Icons.music_note, color: Colors.white54, size: 32),
      ),
    );
  }

  Widget _buildError() {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: const Color(0xFF282828),
        shape: isCircle ? BoxShape.circle : BoxShape.rectangle,
      ),
      child: const Center(
        child: Icon(Icons.broken_image, color: Colors.white24, size: 32),
      ),
    );
  }
}
