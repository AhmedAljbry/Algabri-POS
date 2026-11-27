import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../services/product_image_service.dart';

final _imagePathProvider = FutureProvider.autoDispose.family<String, String>(
  (ref, name) => ref.watch(productImageServiceProvider).resolveImagePath(name),
);

class LocalProductImage extends ConsumerWidget {
  const LocalProductImage({
    super.key,
    required this.filename,
    required this.fallback,
  });

  final String? filename;
  final Widget fallback;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final name = filename;
    if (name == null) return fallback;
    final path = ref.watch(_imagePathProvider(name)).valueOrNull;
    if (path == null) return fallback;
    return Image.file(
      File(path),
      fit: BoxFit.cover,
      cacheWidth: 640,
      errorBuilder: (_, _, _) => fallback,
    );
  }
}
