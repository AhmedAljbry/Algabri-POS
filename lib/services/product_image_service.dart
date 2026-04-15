import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

import '../data/remote/supabase_config.dart';

final productImageServiceProvider =
    Provider<ProductImageService>((ref) => ProductImageService());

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
    return p.join(dir.path, filename);
  }

  /// Copies [source] into managed storage and returns the new [filename] (not full path).
  Future<String> saveImage(File source) async {
    final dir = await _imagesDir();
    final ext = p.extension(source.path).toLowerCase();
    final filename = '${const Uuid().v4()}$ext';
    await source.copy(p.join(dir.path, filename));
    return filename;
  }

  /// Deletes the image file identified by [filename] if it exists.
  Future<void> deleteImage(String filename) async {
    final dir = await _imagesDir();
    final file = File(p.join(dir.path, filename));
    if (await file.exists()) {
      await file.delete();
    }
  }

  /// Uploads a local file identified by [filename] to Supabase Storage.
  /// Returns the public URL.
  Future<String> uploadToSupabase(String filename) async {
    if (!SupabaseConfig.isConfigured) return '';
    
    final path = await resolveImagePath(filename);
    final file = File(path);
    if (!await file.exists()) {
      throw Exception('Local file $filename not found for upload');
    }

    final ext = p.extension(filename).toLowerCase();
    final contentType = ext == '.png' ? 'image/png' : (ext == '.webp' ? 'image/webp' : 'image/jpeg');

    await SupabaseConfig.client.storage.from('product-images').upload(
      filename,
      file,
      fileOptions: FileOptions(upsert: true, contentType: contentType),
    );

    return SupabaseConfig.client.storage.from('product-images').getPublicUrl(filename);
  }

  /// Deletes the image from Supabase Storage.
  Future<void> deleteFromSupabase(String filename) async {
    if (!SupabaseConfig.isConfigured) return;
    await SupabaseConfig.client.storage.from('product-images').remove([filename]);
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
