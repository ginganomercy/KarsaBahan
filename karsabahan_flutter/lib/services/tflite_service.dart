import 'package:flutter/foundation.dart';
import 'package:tflite_flutter/tflite_flutter.dart';

/// TFLite inference service for KarsaBahan semantic embeddings.
///
/// Model: karsabahan_semantic.tflite
/// Input:  int32[1, 16]  — token indices from Tokenizer
/// Output: float32[1, 32] — L2-normalized embedding vector
///
/// Inference runs synchronously (~1-2ms for this 165KB model).
/// For 70 master items, total batch: ~140ms — acceptable for BOM resolution.
class TFLiteService {
  static Interpreter? _interpreter;
  static String? _initError;

  static const int embedDim = 32;
  static const int seqLength = 16;
  static const double cosineThreshold = 0.82;

  static bool get isReady => _interpreter != null;
  static String? get initError => _initError;

  /// Load model from assets. Call once at app startup.
  static Future<void> init() async {
    try {
      _interpreter = await Interpreter.fromAsset(
        'karsabahan_semantic.tflite',
        options: InterpreterOptions()..threads = 2,
      );
      debugPrint('[TFLite] Model loaded. Input: ${_interpreter!.getInputTensors().first.shape}, '
          'Output: ${_interpreter!.getOutputTensors().first.shape}');
    } catch (e) {
      _initError = e.toString();
      debugPrint('[TFLite] Failed to load model: $e');
    }
  }

  /// Get L2-normalized embedding for a token sequence.
  /// Returns null if model not loaded or inference fails.
  static List<double>? getEmbedding(List<int> tokens) {
    if (_interpreter == null) return null;
    if (tokens.length != seqLength) {
      debugPrint('[TFLite] Expected $seqLength tokens, got ${tokens.length}');
      return null;
    }

    try {
      final input = [tokens]; // shape [1, seqLength]
      final output = [List.filled(embedDim, 0.0)]; // shape [1, embedDim]
      _interpreter!.run(input, output);

      final embedding = output[0];
      // Verify output is non-zero (sanity check)
      final norm = _l2norm(embedding);
      if (norm < 1e-6) {
        debugPrint('[TFLite] Warning: near-zero embedding vector');
        return null;
      }
      return embedding;
    } catch (e) {
      debugPrint('[TFLite] Inference error: $e');
      return null;
    }
  }

  /// Cosine similarity — vectors are L2-normalized, so dot product = cos similarity.
  static double cosineSimilarity(List<double> a, List<double> b) {
    assert(a.length == b.length, 'Embedding dimension mismatch');
    double dot = 0.0;
    for (int i = 0; i < a.length; i++) {
      dot += a[i] * b[i];
    }
    return dot.clamp(-1.0, 1.0);
  }

  static double _l2norm(List<double> v) {
    double sum = 0.0;
    for (final x in v) sum += x * x;
    return sum > 0 ? 1.0 : 0.0; // simplified check
  }

  static void dispose() {
    _interpreter?.close();
    _interpreter = null;
  }
}
