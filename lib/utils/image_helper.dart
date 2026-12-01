import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image/image.dart' as img;
import 'package:image_cropper/image_cropper.dart';
import 'package:image_picker/image_picker.dart';
import 'image_file_loader.dart';

class _CompressionArgs {
  final Uint8List bytes;
  final int maxSide;
  final int quality;

  const _CompressionArgs(this.bytes, this.maxSide, this.quality);
}

Uint8List _compressImageWorker(_CompressionArgs args) {
  final decoded = img.decodeImage(args.bytes);
  if (decoded == null) return args.bytes;

  final oriented = img.bakeOrientation(decoded);
  final maxDim = oriented.width > oriented.height ? oriented.width : oriented.height;

  final resized = maxDim > args.maxSide
      ? (oriented.width >= oriented.height
          ? img.copyResize(oriented, width: args.maxSide)
          : img.copyResize(oriented, height: args.maxSide))
      : oriented;

  final jpgBytes = img.encodeJpg(resized, quality: args.quality);
  return Uint8List.fromList(jpgBytes);
}

/// Resizes image to at most [maxSide]px on the longest side and encodes as JPEG at [quality].
Future<Uint8List> compressProfileImageBytes(
  Uint8List bytes, {
  int maxSide = 512,
  int quality = 70,
}) async {
  try {
    return await compute(
      _compressImageWorker,
      _CompressionArgs(bytes, maxSide, quality),
    );
  } catch (e) {
    debugPrint('Image compression fallback: $e');
    return bytes;
  }
}

/// Compresses raw image bytes into a compact `data:image/jpeg;base64,...` data URI.
Future<String> compressProfileImageToDataUri(
  Uint8List bytes, {
  int maxSide = 512,
  int quality = 70,
}) async {
  final compressed = await compressProfileImageBytes(
    bytes,
    maxSide: maxSide,
    quality: quality,
  );
  return 'data:image/jpeg;base64,${base64Encode(compressed)}';
}

/// Re-compresses an existing base64 image data URI if needed (leaves URLs/paths untouched).
Future<String?> compressBase64DataUriIfNeeded(
  String? imagePath, {
  int maxSide = 512,
  int quality = 70,
}) async {
  if (imagePath == null || imagePath.trim().isEmpty) return imagePath;
  final path = imagePath.trim();
  if (path.startsWith('http://') || path.startsWith('https://')) {
    return imagePath;
  }

  if (path.startsWith('data:image') || path.length > 200) {
    try {
      final commaIndex = path.indexOf(',');
      final cleanBase64 = commaIndex != -1 ? path.substring(commaIndex + 1) : path;
      final rawBytes = base64Decode(cleanBase64.replaceAll(RegExp(r'\s+'), ''));
      final compressedBytes = await compressProfileImageBytes(
        rawBytes,
        maxSide: maxSide,
        quality: quality,
      );
      return 'data:image/jpeg;base64,${base64Encode(compressedBytes)}';
    } catch (e) {
      debugPrint('Error compressing base64 image: $e');
    }
  }
  return imagePath;
}

/// Picks a profile photo from gallery, crops it on mobile, and compresses to <=512px JPEG (~50-150 KB).
Future<String?> pickAndCompressProfileImage() async {
  final picker = ImagePicker();
  final pickedFile = await picker.pickImage(
    source: ImageSource.gallery,
    maxWidth: 1024,
    maxHeight: 1024,
    imageQuality: 85,
  );
  if (pickedFile == null) return null;

  if (!kIsWeb) {
    try {
      final croppedFile = await ImageCropper().cropImage(
        sourcePath: pickedFile.path,
        maxWidth: 512,
        maxHeight: 512,
        compressFormat: ImageCompressFormat.jpg,
        compressQuality: 70,
        uiSettings: [
          AndroidUiSettings(
            toolbarTitle: 'Crop Profile Picture',
            toolbarColor: Colors.white,
            toolbarWidgetColor: const Color(0xFFFF6B6B),
            initAspectRatio: CropAspectRatioPreset.square,
            lockAspectRatio: false,
          ),
          IOSUiSettings(title: 'Crop Profile Picture'),
        ],
      );

      if (croppedFile != null) {
        final bytes = await croppedFile.readAsBytes();
        return await compressProfileImageToDataUri(bytes);
      }
    } catch (_) {}
  }

  final bytes = await pickedFile.readAsBytes();
  return await compressProfileImageToDataUri(bytes);
}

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
