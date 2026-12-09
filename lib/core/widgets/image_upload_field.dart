import 'dart:io';

import 'package:flutter/material.dart';

import '../../models/photo_source.dart';
import '../theme/app_colors.dart';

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
              borderRadius: BorderRadius.circular(16),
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
            top: 4,
            right: 4,
            child: Material(
              color: const Color(0x99000000),
              shape: const CircleBorder(),
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: onRemove,
                child: const Padding(
                  padding: EdgeInsets.all(6),
                  child: Icon(Icons.close, size: 14, color: Colors.white),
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
    return Material(
      color: AppColors.secondary,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.accentLight, width: 1.4),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.add_a_photo_outlined,
                  color: AppColors.accent, size: 24),
              const SizedBox(height: 4),
              Text(
                'Add',
                style: Theme.of(context)
                    .textTheme
                    .labelMedium
                    ?.copyWith(color: AppColors.accent),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
