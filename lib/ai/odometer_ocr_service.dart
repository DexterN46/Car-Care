
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';

class OdometerOcrService {
  final TextRecognizer _textRecognizer =
      TextRecognizer(script: TextRecognitionScript.latin);

  Future<String?> readOdometer(String imagePath) async {
    final inputImage = InputImage.fromFilePath(imagePath);

    final RecognizedText recognizedText =
        await _textRecognizer.processImage(inputImage);

    final RegExp numberPattern = RegExp(r'\b\d{3,7}\b');

    for (final block in recognizedText.blocks) {
      for (final line in block.lines) {
        final match = numberPattern.firstMatch(line.text);

        if (match != null) {
          return match.group(0);
        }
      }
    }

    return null;
  }

  void close() {
    _textRecognizer.close();
  }
}
