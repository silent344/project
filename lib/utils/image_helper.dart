import 'dart:convert';
import 'package:flutter/material.dart';
import 'image_file_loader.dart';

/// Helper to provide an ImageProvider regardless of whether the path is:
/// - A Base64 data URI (`data:image/...;base64,...` or raw base64)
/// - A network URL (`http://` or `https://`)
/// - A local file path on mobile/desktop (`/path/to/file`)
ImageProvider? getProfileImageProvider(String? imagePath) {
  if (imagePath == null || imagePath.trim().isEmpty) return null;
  final path = imagePath.trim();

  // Network URL
  if (path.startsWith('http://') || path.startsWith('https://')) {
    return NetworkImage(path);
  }

  // Base64 Data URI or raw base64 string
  if (path.startsWith('data:image') || path.length > 200) {
    try {
      final commaIndex = path.indexOf(',');
      final cleanBase64 = commaIndex != -1 ? path.substring(commaIndex + 1) : path;
      final bytes = base64Decode(cleanBase64.replaceAll(RegExp(r'\s+'), ''));
      return MemoryImage(bytes);
    } catch (e) {
      debugPrint('Error decoding base64 image: $e');
    }
  }

  // Local file path on native platforms (handled safely via conditional import for Web)
  return getLocalFileImageProvider(path);
}

/// Show full screen preview dialog for profile image
void showFullScreenProfileImage(BuildContext context, String? imagePath, String memberName) {
  final imageProvider = getProfileImageProvider(imagePath);
  if (imageProvider == null) return;

  showDialog(
    context: context,
    builder: (context) => Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.all(16),
      child: Stack(
        alignment: Alignment.topRight,
        children: [
          Center(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: InteractiveViewer(
                panEnabled: true,
                minScale: 0.5,
                maxScale: 4.0,
                child: Image(
                  image: imageProvider,
                  fit: BoxFit.contain,
                ),
              ),
            ),
          ),
          Positioned(
            top: 10,
            right: 10,
            child: Container(
              decoration: const BoxDecoration(
                color: Colors.black54,
                shape: BoxShape.circle,
              ),
              child: IconButton(
                icon: const Icon(Icons.close, color: Colors.white, size: 24),
                onPressed: () => Navigator.of(context).pop(),
              ),
            ),
          ),
        ],
      ),
    ),
  );
}
