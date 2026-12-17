import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:image_picker/image_picker.dart';

/// Reads the text on a paper document from a photo.
abstract class TextScanner {
  /// Takes a photo (or picks one from the gallery) and returns its text,
  /// one paragraph per block separated by blank lines.
  /// Null if the user cancelled; empty if no text was found.
  Future<String?> scan({required bool camera});
}

/// Camera + Google ML Kit text recognition, all on the phone.
class MlKitScanner implements TextScanner {
  final _picker = ImagePicker();

  @override
  Future<String?> scan({required bool camera}) async {
    final photo = await _picker.pickImage(
      source: camera ? ImageSource.camera : ImageSource.gallery,
      maxWidth: 2400,
      imageQuality: 90,
    );
    if (photo == null) return null;
    final recognizer = TextRecognizer(script: TextRecognitionScript.latin);
    try {
      final result = await recognizer.processImage(InputImage.fromFilePath(photo.path));
      // OCR breaks lines mid-sentence; joining each block's lines gives the
      // translator whole sentences.
      return [for (final block in result.blocks) block.lines.map((l) => l.text.trim()).join(' ')]
          .where((p) => p.isNotEmpty)
          .join('\n\n');
    } finally {
      await recognizer.close();
    }
  }
}
