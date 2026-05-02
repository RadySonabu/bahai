import 'package:flutter/painting.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';

class OcrResult {
  final String? detectedText;
  final double confidence;
  final List<String> rawBlocks;
  final Rect? boundingBox;

  const OcrResult({
    this.detectedText,
    this.confidence = 0.0,
    this.rawBlocks = const [],
    this.boundingBox,
  });

  bool get hasResult => detectedText != null && detectedText!.isNotEmpty;
  bool get isLowConfidence => confidence < 0.7;
}

class OcrService {
  OcrService._();
  static final OcrService instance = OcrService._();

  // Matches numeric sequences of 4–8 digits, optionally with one decimal point.
  static final _numericPattern =
      RegExp(r'\b\d{4,8}(\.\d{1,3})?\b');

  Future<OcrResult> extractMeterReading(String imagePath) async {
    final inputImage = InputImage.fromFilePath(imagePath);
    final recognizer = TextRecognizer(script: TextRecognitionScript.latin);
    try {
      final recognized = await recognizer.processImage(inputImage);

      final rawBlocks = <String>[];
      final candidates = <_Candidate>[];

      for (final block in recognized.blocks) {
        rawBlocks.add(block.text);
        for (final line in block.lines) {
          for (final element in line.elements) {
            final match = _numericPattern.firstMatch(element.text);
            if (match != null) {
              final numStr = match.group(0)!;
              final bbox = element.boundingBox;
              // Prominence = area of bounding box (larger = more prominent)
              final area = bbox.width * bbox.height;
              candidates.add(_Candidate(
                text: numStr,
                area: area,
                boundingBox: Rect.fromLTRB(
                  bbox.left,
                  bbox.top,
                  bbox.right,
                  bbox.bottom,
                ),
                confidence: element.confidence ?? 0.8,
              ));
            }
          }
        }
      }

      if (candidates.isEmpty) {
        return OcrResult(rawBlocks: rawBlocks);
      }

      // Pick the most prominent (largest bounding box) candidate
      candidates.sort((a, b) => b.area.compareTo(a.area));
      final best = candidates.first;

      return OcrResult(
        detectedText: best.text,
        confidence: best.confidence,
        rawBlocks: rawBlocks,
        boundingBox: best.boundingBox,
      );
    } finally {
      recognizer.close();
    }
  }
}

class _Candidate {
  final String text;
  final double area;
  final Rect boundingBox;
  final double confidence;
  _Candidate({
    required this.text,
    required this.area,
    required this.boundingBox,
    required this.confidence,
  });
}
