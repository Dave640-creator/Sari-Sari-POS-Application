import 'dart:io';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';

/// Lets the owner attach a real photo of a product instead of only picking
/// from a fixed emoji set. Copies the picked file into the app's own
/// documents directory (under product_images/) so it survives even if the
/// OS clears temporary picker cache files.
class ImageUtils {
  static final ImagePicker _picker = ImagePicker();

  /// Shows nothing itself — call from a bottom sheet / dialog that lets the
  /// user choose [ImageSource.camera] or [ImageSource.gallery], then pass
  /// the result here.
  static Future<String?> pickAndPersist(ImageSource source) async {
    final XFile? picked = await _picker.pickImage(
      source: source,
      maxWidth: 1080,
      imageQuality: 85,
    );
    if (picked == null) return null;

    final docsDir = await getApplicationDocumentsDirectory();
    final imagesDir = Directory('${docsDir.path}/product_images');
    if (!await imagesDir.exists()) {
      await imagesDir.create(recursive: true);
    }

    final ext = picked.path.contains('.') ? picked.path.split('.').last : 'jpg';
    final fileName = 'product_${DateTime.now().millisecondsSinceEpoch}.$ext';
    final savedPath = '${imagesDir.path}/$fileName';

    await File(picked.path).copy(savedPath);
    return savedPath;
  }

  /// Best-effort delete of a previously-saved product photo (e.g. when the
  /// owner replaces or removes it). Failures are ignored — a stray file in
  /// app storage isn't worth surfacing an error for.
  static Future<void> deleteIfExists(String? path) async {
    if (path == null || path.isEmpty) return;
    try {
      final file = File(path);
      if (await file.exists()) await file.delete();
    } catch (_) {
      // Ignore — non-critical cleanup.
    }
  }
}
