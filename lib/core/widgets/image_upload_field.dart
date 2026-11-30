import 'dart:io';

import 'package:flutter/material.dart';

import '../../models/photo_source.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';

/// Photo thumbnails with an add tile. The parent owns the list of paths.
class ImageUploadField extends StatelessWidget {
  const ImageUploadField({
    super.key,
    required this.imagePaths,
    required this.maxImages,
    required this.onPick,
    required this.onRemove,
    this.enabled = true,
    this.errorText,
    this.title = 'Photos (optional)',
  });

  static const double _tile = 88;

  final String title;
  final List<String> imagePaths;
  final int maxImages;
  final ValueChanged<PhotoSource> onPick;
  final ValueChanged<int> onRemove;
  final bool enabled;
  final String? errorText;

  Future<void> _chooseSource(BuildContext context) async {
    final source = await showModalBottomSheet<PhotoSource>(
      context: context,
      backgroundColor: AppColors.surface,
      elevation: 0,
      shape: const RoundedRectangleBorder(
        borderRadius:
            BorderRadius.vertical(top: Radius.circular(AppTheme.radius)),
      ),
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_camera_outlined),
              title: const Text('Take a photo'),
              onTap: () => Navigator.of(sheetContext).pop(PhotoSource.camera),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('Choose from gallery'),
              onTap: () => Navigator.of(sheetContext).pop(PhotoSource.gallery),
            ),
          ],
        ),
      ),
    );
    if (source != null) onPick(source);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: theme.textTheme.titleMedium),
        const SizedBox(height: 4),
        Text('${imagePaths.length} of $maxImages added',
            style: theme.textTheme.bodyMedium),
        const SizedBox(height: 12),
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            for (var i = 0; i < imagePaths.length; i++)
              _Thumbnail(
                path: imagePaths[i],
                onRemove: enabled ? () => onRemove(i) : null,
              ),
            if (imagePaths.length < maxImages)
              _AddTile(onTap: enabled ? () => _chooseSource(context) : null),
          ],
        ),
        if (errorText != null) ...[
          const SizedBox(height: 8),
          Text(errorText!,
              style: theme.textTheme.bodyMedium
                  ?.copyWith(color: AppColors.error)),
        ],
      ],
    );
  }
}

class _Thumbnail extends StatelessWidget {
  const _Thumbnail({required this.path, required this.onRemove});

  final String path;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    const size = ImageUploadField._tile;
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        children: [
          Positioned.fill(
            child: ClipRRect(
              borderRadius: AppTheme.borderRadius,
              child: Image.file(
                File(path),
                fit: BoxFit.cover,
                cacheWidth: 264,
                errorBuilder: (_, __, ___) => Container(
                  color: AppColors.secondary,
                  child: const Icon(Icons.broken_image_outlined),
                ),
              ),
            ),
          ),
          Positioned(
            top: 0,
            right: 0,
            child: Material(
              color: AppColors.textPrimary,
              borderRadius: AppTheme.borderRadius,
              child: InkWell(
                onTap: onRemove,
                child: const Padding(
                  padding: EdgeInsets.all(8),
                  child:
                      Icon(Icons.close, size: 16, color: AppColors.surface),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _AddTile extends StatelessWidget {
  const _AddTile({required this.onTap});

  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    const size = ImageUploadField._tile;
    return InkWell(
      onTap: onTap,
      borderRadius: AppTheme.borderRadius,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: AppTheme.borderRadius,
          border: Border.all(color: AppColors.border),
        ),
        child: const Icon(Icons.add_a_photo_outlined,
            color: AppColors.textSecondary),
      ),
    );
  }
}
