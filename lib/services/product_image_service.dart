import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:uuid/uuid.dart';

final productImageServiceProvider = Provider<ProductImageService>(
  (ref) => ProductImageService(),
);

class ProductImageService {
  final _picker = ImagePicker();

  /// Returns the `product_images/` directory inside the app documents dir.
  Future<Directory> _imagesDir() async {
    final base = await getApplicationDocumentsDirectory();
    final dir = Directory(p.join(base.path, 'product_images'));
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    return dir;
  }

  /// Resolves a [filename] to its absolute path. Does NOT guarantee the file exists.
  Future<String> resolveImagePath(String filename) async {
    final dir = await _imagesDir();
    if (p.basename(filename) != filename ||
        !RegExp(
          r'^[A-Za-z0-9_-]+\.(?:jpg|jpeg|png|webp|heic)$',
          caseSensitive: false,
        ).hasMatch(filename)) {
      throw const FormatException('Invalid product image filename.');
    }
    return p.join(dir.path, filename);
  }

  /// Copies [source] into managed storage and returns the new [filename] (not full path).
  Future<String> saveImage(File source) async {
    final ext = p.extension(source.path).toLowerCase();
    final filename = '${const Uuid().v4()}$ext';
    await source.copy(await resolveImagePath(filename));
    return filename;
  }

  /// Deletes the image file identified by [filename] if it exists.
  Future<void> deleteImage(String filename) async {
    final file = File(await resolveImagePath(filename));
    if (await file.exists()) {
      await file.delete();
    }
  }

  /// Picks an image from the device camera.
  /// Returns a [File] of the picked image, or null if cancelled.
  Future<File?> pickFromCamera() async {
    final xFile = await _picker.pickImage(
      source: ImageSource.camera,
      maxWidth: 1024,
      maxHeight: 1024,
      imageQuality: 85,
    );
    return xFile == null ? null : File(xFile.path);
  }

  /// Picks an image from the device gallery.
  /// Returns a [File] of the picked image, or null if cancelled.
  Future<File?> pickFromGallery() async {
    final xFile = await _picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 1024,
      maxHeight: 1024,
      imageQuality: 85,
    );
    return xFile == null ? null : File(xFile.path);
  }
}
