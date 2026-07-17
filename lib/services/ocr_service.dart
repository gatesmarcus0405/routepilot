import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';

class OCRService {
  final TextRecognizer _textRecognizer = TextRecognizer(
    script: TextRecognitionScript.latin,
  );

  Future<String> recognizeText(String imagePath) async {
    if (imagePath.trim().isEmpty) {
      throw ArgumentError('The image path cannot be empty.');
    }

    final InputImage inputImage = InputImage.fromFilePath(imagePath);

    final RecognizedText recognizedText = await _textRecognizer.processImage(
      inputImage,
    );

    return recognizedText.text.trim();
  }

  Future<void> dispose() async {
    await _textRecognizer.close();
  }
}
