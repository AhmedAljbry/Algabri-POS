import 'dart:io';
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import '../../../shared/widgets/barcode_scanner_dialog.dart';

import '../../../app/theme.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/models/product_model.dart';
import '../../../data/local/database_provider.dart';
import '../../../services/product_image_service.dart';

// ─── Wrapper used by PosScreen for modal bottom-sheet launching ─────────────

/// Wraps [ProductFormScreen] in a rounded container suitable for a
/// [DraggableScrollableSheet] / modal bottom sheet context.
class ProductFormBottomSheet extends ConsumerWidget {
  final String? initialBarcode;
  const ProductFormBottomSheet({super.key, this.initialBarcode});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ClipRRect(
      borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
      child: ProductFormScreen(initialBarcode: initialBarcode),
    );
  }
}

// ─── Main form screen ────────────────────────────────────────────────────────

class ProductFormScreen extends ConsumerStatefulWidget {
  final Product? product;
  final String? initialBarcode;

  const ProductFormScreen({super.key, this.product, this.initialBarcode});

  @override
  ConsumerState<ProductFormScreen> createState() => _ProductFormScreenState();
}

class _ProductFormScreenState extends ConsumerState<ProductFormScreen> {
  late TextEditingController _nameController;
  late TextEditingController _barcodeController;
  late TextEditingController _priceController;
  late TextEditingController _stockController;
  String _selectedCategory = 'Food';
  bool _isSaving = false;

  // Image state
  String? _imageFilename; // existing filename from DB
  File? _pendingImageFile; // picked but not yet saved
  bool _imageRemoved = false;

  bool get _isEditMode => widget.product != null;

  @override
  void initState() {
    super.initState();
    _nameController =
        TextEditingController(text: widget.product?.name ?? '');
    // Use initialBarcode if provided (from scanner not-found flow)
    _barcodeController = TextEditingController(
      text: widget.product?.barcode ??
          widget.initialBarcode ??
          '',
    );
    _priceController = TextEditingController(
      text: widget.product?.price.toStringAsFixed(2) ?? '',
    );
    _stockController = TextEditingController(
      text: widget.product?.stockQty.toString() ?? '',
    );
    _selectedCategory = widget.product?.category ?? 'Food';
    _imageFilename = widget.product?.imageFilename;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _barcodeController.dispose();
    _priceController.dispose();
    _stockController.dispose();
    super.dispose();
  }

  Future<void> _saveProduct() async {
    final name = _nameController.text.trim();
    if (name.isEmpty) {
      _showError('Product name is required');
      return;
    }

    final price = double.tryParse(_priceController.text.trim());
    if (price == null || price <= 0) {
      _showError('Please enter a valid price');
      return;
    }

    final stock = int.tryParse(_stockController.text.trim());
    if (stock == null || stock < 0) {
      _showError('Please enter a valid stock quantity');
      return;
    }

    setState(() => _isSaving = true);

    try {
      final imageService = ref.read(productImageServiceProvider);

      // Handle image changes
      String? newFilename = _imageFilename;
      if (_imageRemoved && _imageFilename != null) {
        await imageService.deleteImage(_imageFilename!);
        newFilename = null;
      } else if (_pendingImageFile != null) {
        if (_imageFilename != null) {
          await imageService.deleteImage(_imageFilename!);
        }
        newFilename = await imageService.saveImage(_pendingImageFile!);
      }

      final id = widget.product?.id ?? const Uuid().v4();
      Product product = Product(
        id: id,
        name: name,
        barcode: _barcodeController.text.trim().isEmpty
            ? null
            : _barcodeController.text.trim(),
        price: price,
        category: _selectedCategory,
        stockQty: stock,
        imageFilename: newFilename,
        imageUrl: _imageRemoved ? null : widget.product?.imageUrl,
      );

      final repo = ref.read(productRepositoryProvider);
      if (_isEditMode) {
        await repo.updateProduct(product);
      } else {
        await repo.createProduct(product);
      }

      if (newFilename != null && (_pendingImageFile != null || product.imageUrl == null)) {
        try {
          final imageUrl = await imageService.uploadToSupabase(newFilename);
          product = product.copyWith(imageUrl: imageUrl);
          await repo.updateProduct(product);
        } catch (e) {
          debugPrint('Upload failed: $e');
        }
      }
      if (!mounted) return;
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
              _isEditMode ? 'Product updated' : 'Product created'),
          behavior: SnackBarBehavior.floating,
          backgroundColor: NexusTheme.accentGreen,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _isSaving = false);
      _showError(e.toString());
    }
  }

  Future<void> _deleteProduct() async {
    setState(() => _isSaving = true);
    try {
      // Delete local image if present
      if (_imageFilename != null) {
        final imageService = ref.read(productImageServiceProvider);
        await imageService.deleteImage(_imageFilename!);
        try {
          await imageService.deleteFromSupabase(_imageFilename!);
        } catch (e) {
          debugPrint('Failed to delete from Supabase: $e');
        }
      }
      await ref
          .read(productRepositoryProvider)
          .deleteProduct(widget.product!.id);
      if (!mounted) return;
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Product deleted'),
          behavior: SnackBarBehavior.floating,
          backgroundColor: NexusTheme.errorRed,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _isSaving = false);
      _showError(e.toString());
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
        backgroundColor: NexusTheme.errorRed,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  Future<void> _scanBarcode() async {
    final result = await showBarcodeScannerDialog(context);
    if (result != null && mounted) {
      setState(() => _barcodeController.text = result);
    }
  }

  Future<void> _pickImageFromCamera() async {
    final imageService = ref.read(productImageServiceProvider);
    final file = await imageService.pickFromCamera();
    if (file != null && mounted) {
      setState(() {
        _pendingImageFile = file;
        _imageRemoved = false;
      });
    }
  }

  Future<void> _pickImageFromGallery() async {
    final imageService = ref.read(productImageServiceProvider);
    final file = await imageService.pickFromGallery();
    if (file != null && mounted) {
      setState(() {
        _pendingImageFile = file;
        _imageRemoved = false;
      });
    }
  }

  void _removeImage() {
    setState(() {
      _pendingImageFile = null;
      _imageRemoved = true;
    });
  }

  Future<File?> _resolveCurrentImageFile() async {
    if (_pendingImageFile != null) return _pendingImageFile;
    if (_imageFilename != null && !_imageRemoved) {
      final imageService = ref.read(productImageServiceProvider);
      final path = await imageService.resolveImagePath(_imageFilename!);
      final f = File(path);
      if (await f.exists()) return f;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: Container(
        width: 400,
        height: double.infinity,
        decoration: BoxDecoration(
          color: NexusTheme.surfaceWhite.withValues(alpha: 0.92),
          border: Border(
            left: BorderSide(
              color: NexusTheme.textSecondary.withValues(alpha: 0.08),
            ),
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.08),
              blurRadius: 40,
              offset: const Offset(-10, 0),
            ),
          ],
        ),
        child: ClipRRect(
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
            child: Column(
              children: [
                // Header
                Container(
                  padding: const EdgeInsets.fromLTRB(24, 20, 16, 16),
                  decoration: BoxDecoration(
                    border: Border(
                      bottom: BorderSide(
                        color: NexusTheme.textSecondary
                            .withValues(alpha: 0.06),
                      ),
                    ),
                  ),
                  child: Row(
                    children: [
                      Text(
                        _isEditMode ? 'Edit Product' : 'Add Product',
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                          color: NexusTheme.textPrimary,
                          letterSpacing: -0.3,
                        ),
                      ),
                      const Spacer(),
                      IconButton(
                        onPressed: () => Navigator.of(context).pop(),
                        icon: Container(
                          padding: const EdgeInsets.all(6),
                          decoration: BoxDecoration(
                            color: NexusTheme.backgroundOffWhite,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Icon(
                            Icons.close_rounded,
                            size: 18,
                            color: NexusTheme.textSecondary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                // Form fields
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildField(
                          label: 'Product Name',
                          controller: _nameController,
                          hint: 'Enter product name',
                          isRequired: true,
                        ),
                        const SizedBox(height: 20),

                        _buildField(
                          label: 'Barcode',
                          controller: _barcodeController,
                          hint: 'Scan or enter barcode',
                          suffixIcon: Container(
                            margin: const EdgeInsets.all(4),
                            decoration: BoxDecoration(
                              color: NexusTheme.primaryBlue
                                  .withValues(alpha: 0.08),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: IconButton(
                              icon: const Icon(
                                Icons.qr_code_scanner_rounded,
                                size: 18,
                                color: NexusTheme.primaryBlue,
                              ),
                              onPressed: _scanBarcode,
                            ),
                          ),
                        ),
                        const SizedBox(height: 20),

                        _buildField(
                          label: 'Price (SAR)',
                          controller: _priceController,
                          hint: '0.00',
                          isRequired: true,
                          keyboardType:
                              const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                        ),
                        const SizedBox(height: 20),

                        // Category dropdown
                        _buildLabel('Category', isRequired: true),
                        const SizedBox(height: 8),
                        Container(
                          decoration: BoxDecoration(
                            color: NexusTheme.surfaceWhite,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: NexusTheme.textSecondary
                                  .withValues(alpha: 0.12),
                            ),
                            boxShadow: [
                              BoxShadow(
                                color:
                                    Colors.black.withValues(alpha: 0.02),
                                blurRadius: 8,
                                offset: const Offset(0, 2),
                              ),
                            ],
                          ),
                          child: DropdownButtonFormField<String>(
                            initialValue: _selectedCategory,
                            decoration: InputDecoration(
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 14,
                              ),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(14),
                                borderSide: BorderSide.none,
                              ),
                            ),
                            items: ASSIGNABLE_CATEGORIES
                                .map((c) => DropdownMenuItem(
                                      value: c,
                                      child: Text(c,
                                          style: const TextStyle(
                                              fontSize: 14)),
                                    ))
                                .toList(),
                            onChanged: (v) {
                              if (v != null) {
                                setState(() => _selectedCategory = v);
                              }
                            },
                          ),
                        ),
                        const SizedBox(height: 20),

                        _buildField(
                          label: 'Stock Quantity',
                          controller: _stockController,
                          hint: '0',
                          isRequired: true,
                          keyboardType: TextInputType.number,
                        ),
                        const SizedBox(height: 20),

                        // Image picker section
                        _buildLabel('Image', isRequired: false),
                        const SizedBox(height: 8),
                        _buildImagePicker(),
                      ],
                    ),
                  ),
                ),

                // Action buttons
                Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    border: Border(
                      top: BorderSide(
                        color: NexusTheme.textSecondary
                            .withValues(alpha: 0.06),
                      ),
                    ),
                  ),
                  child: Column(
                    children: [
                      // Save button
                      SizedBox(
                        width: double.infinity,
                        height: 52,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [
                                NexusTheme.primaryBlue,
                                NexusTheme.primaryBlue
                                    .withValues(alpha: 0.85),
                              ],
                            ),
                            borderRadius: BorderRadius.circular(14),
                            boxShadow: [
                              BoxShadow(
                                color: NexusTheme.primaryBlue
                                    .withValues(alpha: 0.3),
                                blurRadius: 14,
                                offset: const Offset(0, 5),
                              ),
                            ],
                          ),
                          child: ElevatedButton(
                            onPressed: _isSaving ? null : _saveProduct,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.transparent,
                              foregroundColor: Colors.white,
                              shadowColor: Colors.transparent,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                            child: _isSaving
                                ? const SizedBox(
                                    width: 20,
                                    height: 20,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.white,
                                    ),
                                  )
                                : Text(
                                    _isEditMode
                                        ? 'Update Product'
                                        : 'Save Product',
                                    style: const TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w700,
                                      letterSpacing: 0.3,
                                    ),
                                  ),
                          ),
                        ),
                      ),

                      // Delete button (edit mode only)
                      if (_isEditMode) ...[
                        const SizedBox(height: 10),
                        SizedBox(
                          width: double.infinity,
                          height: 48,
                          child: OutlinedButton.icon(
                            onPressed: _isSaving ? null : _deleteProduct,
                            icon: const Icon(
                                Icons.delete_outline_rounded,
                                size: 18),
                            label: const Text(
                              'Delete Product',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: NexusTheme.errorRed,
                              side: BorderSide(
                                color: NexusTheme.errorRed
                                    .withValues(alpha: 0.2),
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildImagePicker() {
    return FutureBuilder<File?>(
      future: _resolveCurrentImageFile(),
      builder: (context, snapshot) {
        final imageFile = snapshot.data;
        final hasImage = imageFile != null;

        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Preview box
            GestureDetector(
              onTap: _pickImageFromGallery,
              child: Container(
                height: 100,
                width: 100,
                decoration: BoxDecoration(
                  color: NexusTheme.backgroundOffWhite,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: NexusTheme.textSecondary.withValues(alpha: 0.12),
                  ),
                  image: hasImage
                      ? DecorationImage(
                          image: FileImage(imageFile),
                          fit: BoxFit.cover,
                        )
                      : null,
                ),
                child: hasImage
                    ? null
                    : Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.add_a_photo_rounded,
                            size: 28,
                            color: NexusTheme.textSecondary
                                .withValues(alpha: 0.4),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Add Photo',
                            style: TextStyle(
                              fontSize: 11,
                              color: NexusTheme.textSecondary
                                  .withValues(alpha: 0.5),
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
              ),
            ),
            const SizedBox(width: 14),

            // Action buttons column
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildSmallButton(
                  icon: Icons.photo_camera_rounded,
                  label: 'Camera',
                  onTap: _pickImageFromCamera,
                ),
                const SizedBox(height: 8),
                _buildSmallButton(
                  icon: Icons.photo_library_rounded,
                  label: 'Gallery',
                  onTap: _pickImageFromGallery,
                ),
                if (hasImage) ...[
                  const SizedBox(height: 8),
                  _buildSmallButton(
                    icon: Icons.delete_outline_rounded,
                    label: 'Remove',
                    onTap: _removeImage,
                    color: NexusTheme.errorRed,
                  ),
                ],
              ],
            ),
          ],
        );
      },
    );
  }

  Widget _buildSmallButton({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
    Color? color,
  }) {
    final c = color ?? NexusTheme.primaryBlue;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: c.withValues(alpha: 0.06),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: c.withValues(alpha: 0.15)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 16, color: c),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: c,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLabel(String label, {bool isRequired = false}) {
    return Row(
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: NexusTheme.textPrimary,
            letterSpacing: 0.3,
          ),
        ),
        if (isRequired)
          const Text(
            ' *',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: NexusTheme.errorRed,
            ),
          ),
      ],
    );
  }

  Widget _buildField({
    required String label,
    required TextEditingController controller,
    required String hint,
    bool isRequired = false,
    TextInputType? keyboardType,
    Widget? suffixIcon,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildLabel(label, isRequired: isRequired),
        const SizedBox(height: 8),
        Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.02),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: TextField(
            controller: controller,
            keyboardType: keyboardType,
            style: const TextStyle(
              fontSize: 14,
              color: NexusTheme.textPrimary,
            ),
            decoration: InputDecoration(
              hintText: hint,
              hintStyle: TextStyle(
                color: NexusTheme.textSecondary.withValues(alpha: 0.4),
                fontSize: 14,
              ),
              suffixIcon: suffixIcon,
              filled: true,
              fillColor: NexusTheme.surfaceWhite,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 14,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide(
                  color:
                      NexusTheme.textSecondary.withValues(alpha: 0.12),
                ),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide(
                  color:
                      NexusTheme.textSecondary.withValues(alpha: 0.12),
                ),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: const BorderSide(
                  color: NexusTheme.primaryBlue,
                  width: 1.5,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
