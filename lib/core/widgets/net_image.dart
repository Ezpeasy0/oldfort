import 'package:cached_network_image/cached_network_image.dart';
import 'package:material_ui/material_ui.dart';

class NetImage extends StatefulWidget {
  const NetImage({
    super.key,
    required this.url,
    this.fit = BoxFit.cover,
    this.width,
    this.height,
    this.placeholder,
    this.fallback,
    this.showRetry = true,
  });

  final String url;
  final BoxFit fit;
  final double? width;
  final double? height;

  final Widget? placeholder;

  final Widget? fallback;
  final bool showRetry;

  @override
  State<NetImage> createState() => _NetImageState();
}

class _NetImageState extends State<NetImage> {
  int _attempt = 0;

  Future<void> _retry() async {
    await CachedNetworkImage.evictFromCache(widget.url);
    if (mounted) setState(() => _attempt++);
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return CachedNetworkImage(
      key: ValueKey('${widget.url}#$_attempt'),
      imageUrl: widget.url,
      fit: widget.fit,
      width: widget.width,
      height: widget.height,
      fadeInDuration: const Duration(milliseconds: 150),
      placeholder: (context, url) =>
          widget.placeholder ??
          ColoredBox(
            color: scheme.surfaceContainerHigh,
            child: const Center(child: CircularProgressIndicator()),
          ),
      errorWidget: (context, url, error) {
        if (!widget.showRetry) return widget.fallback ?? const SizedBox.shrink();
        return GestureDetector(
          onTap: _retry,
          child: ColoredBox(
            color: scheme.surfaceContainerHigh,
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.refresh_rounded, size: 40, color: scheme.onSurfaceVariant),
                  Text(
                    'แตะเพื่อโหลดใหม่',
                    style: TextStyle(fontSize: 15, color: scheme.onSurfaceVariant),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
