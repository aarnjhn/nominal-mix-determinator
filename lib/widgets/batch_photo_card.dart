import 'dart:io';

import 'package:material_ui/material_ui.dart';

import '../models/mix_models.dart';

class BatchPhotoCard extends StatelessWidget {
  const BatchPhotoCard({
    super.key,
    required this.photoPath,
    required this.onCamera,
    required this.onGallery,
    required this.onRemove,
    required this.onPreview,
  });

  final String? photoPath;
  final VoidCallback onCamera;
  final VoidCallback onGallery;
  final VoidCallback onRemove;
  final VoidCallback onPreview;

  @override
  Widget build(BuildContext context) {
    final hasPhoto =
        photoPath != null && photoPath!.isNotEmpty && File(photoPath!).existsSync();

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: hasPhoto
              ? const Color(0xFF059669).withValues(alpha: 0.45)
              : const Color(0xFFD8E2EE),
          width: hasPhoto ? 1.5 : 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0F172A).withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(7),
                decoration: BoxDecoration(
                  color: hasPhoto
                      ? const Color(0xFFECFDF5)
                      : const Color(0xFFEFF6FF),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  hasPhoto
                      ? Icons.check_circle_rounded
                      : Icons.photo_camera_outlined,
                  size: 18,
                  color: hasPhoto
                      ? const Color(0xFF059669)
                      : const Color(0xFF0B4F9C),
                ),
              ),
              const SizedBox(width: 10),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Site Concrete Photo',
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w900,
                        color: Color(0xFF0F172A),
                      ),
                    ),
                    Text(
                      'Snap fresh mix, slump, or pour to record with batch',
                      style: TextStyle(
                        fontSize: 11.2,
                        color: Color(0xFF64748B),
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
              if (hasPhoto)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFECFDF5),
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(
                      color: const Color(0xFF059669).withValues(alpha: 0.35),
                    ),
                  ),
                  child: const Text(
                    'ATTACHED',
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 0.5,
                      color: Color(0xFF059669),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          if (!hasPhoto)
            Row(
              children: [
                Expanded(
                  flex: 3,
                  child: SizedBox(
                    height: 46,
                    child: FilledButton.icon(
                      onPressed: onCamera,
                      style: FilledButton.styleFrom(
                        backgroundColor: const Color(0xFF0B4F9C),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      icon: const Icon(Icons.camera_alt_rounded, size: 18),
                      label: const Text(
                        'Take Photo',
                        style: TextStyle(fontWeight: FontWeight.w800),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  flex: 2,
                  child: SizedBox(
                    height: 46,
                    child: OutlinedButton.icon(
                      onPressed: onGallery,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: const Color(0xFF0B4F9C),
                        side: const BorderSide(color: Color(0xFFBFDBFE)),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      icon: const Icon(Icons.photo_library_outlined, size: 18),
                      label: const Text(
                        'Gallery',
                        style: TextStyle(fontWeight: FontWeight.w800),
                      ),
                    ),
                  ),
                ),
              ],
            )
          else
            Column(
              children: [
                GestureDetector(
                  onTap: onPreview,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(14),
                    child: Stack(
                      alignment: Alignment.bottomRight,
                      children: [
                        Image.file(
                          File(photoPath!),
                          width: double.infinity,
                          height: 170,
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stack) => Container(
                            height: 120,
                            color: const Color(0xFFF1F5F9),
                            alignment: Alignment.center,
                            child: const Text('Could not load photo'),
                          ),
                        ),
                        Container(
                          margin: const EdgeInsets.all(8),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.65),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.zoom_in_rounded,
                                size: 14,
                                color: Colors.white,
                              ),
                              SizedBox(width: 4),
                              Text(
                                'Tap to zoom',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: onCamera,
                        style: OutlinedButton.styleFrom(
                          visualDensity: VisualDensity.compact,
                          foregroundColor: const Color(0xFF0B4F9C),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        icon: const Icon(Icons.camera_alt_outlined, size: 16),
                        label: const Text(
                          'Retake',
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: onGallery,
                        style: OutlinedButton.styleFrom(
                          visualDensity: VisualDensity.compact,
                          foregroundColor: const Color(0xFF334155),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        icon: const Icon(Icons.photo_library_outlined, size: 16),
                        label: const Text(
                          'Replace',
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 4),
                    IconButton(
                      onPressed: onRemove,
                      tooltip: 'Remove photo',
                      visualDensity: VisualDensity.compact,
                      color: const Color(0xFFDC2626),
                      icon: const Icon(Icons.delete_outline_rounded, size: 20),
                    ),
                  ],
                ),
              ],
            ),
        ],
      ),
    );
  }
}

/// Full-screen zoomable viewer for inspecting concrete site photos.
class PhotoViewerDialog extends StatelessWidget {
  const PhotoViewerDialog({
    super.key,
    required this.photoPath,
    required this.title,
    this.subtitle,
    this.record,
    this.onShare,
  });

  final String photoPath;
  final String title;
  final String? subtitle;
  final MixRecord? record;
  final VoidCallback? onShare;

  static Future<void> show(
    BuildContext context, {
    required String photoPath,
    required String title,
    String? subtitle,
    MixRecord? record,
    VoidCallback? onShare,
  }) {
    return showDialog<void>(
      context: context,
      barrierColor: Colors.black.withValues(alpha: 0.92),
      builder: (_) => PhotoViewerDialog(
        photoPath: photoPath,
        title: title,
        subtitle: subtitle,
        record: record,
        onShare: onShare,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final exists = File(photoPath).existsSync();
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
            ),
            if (subtitle != null)
              Text(
                subtitle!,
                style: TextStyle(
                  fontSize: 11.5,
                  color: Colors.white.withValues(alpha: 0.78),
                ),
              ),
          ],
        ),
        actions: [
          if (onShare != null)
            IconButton(
              onPressed: onShare,
              tooltip: 'Share photo & report',
              icon: const Icon(Icons.share_rounded),
            ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: exists
                ? InteractiveViewer(
                    minScale: 0.8,
                    maxScale: 4.5,
                    child: Center(
                      child: Image.file(
                        File(photoPath),
                        fit: BoxFit.contain,
                      ),
                    ),
                  )
                : const Center(
                    child: Text(
                      'Photo file not found on device.',
                      style: TextStyle(color: Colors.white70),
                    ),
                  ),
          ),
          if (record != null)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
              color: Colors.black.withValues(alpha: 0.82),
              child: Text(
                '${record!.grade} (${record!.mix})  •  W/C ${record!.wc.toStringAsFixed(2)}\n'
                'Cement: ${formatMixNumber(record!.cementBags)} bag (${formatMixNumber(record!.cementEquivPans)} pans)  •  '
                'Sand: ${formatMixNumber(record!.sandPans)}p  •  Agg: ${formatMixNumber(record!.aggPans)}p\n'
                'Water: ${formatMixNumber(record!.waterVolume)} ${record!.waterUnit} (${record!.waterKg.toStringAsFixed(0)} kg)  •  '
                '1 bag = ${formatMixNumber(record!.pansPerBag)} pans',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.9),
                  fontSize: 12,
                  height: 1.45,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
