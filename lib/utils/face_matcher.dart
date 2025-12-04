// lib/utils/face_matcher.dart
import 'dart:math';

class FaceMatcher {
  /// Cosine similarity (range: -1 to 1)
  static double _cosineSimilarity(List<double> e1, List<double> e2) {
    if (e1.length != e2.length) return -1;

    double dot = 0.0;
    double norm1 = 0.0;
    double norm2 = 0.0;

    for (int i = 0; i < e1.length; i++) {
      dot += e1[i] * e2[i];
      norm1 += e1[i] * e1[i];
      norm2 += e2[i] * e2[i];
    }

    if (norm1 == 0 || norm2 == 0) return -1;
    return dot / (sqrt(norm1) * sqrt(norm2));
  }

  /// Match score in [ -1 .. 1 ] (higher is better). For normalized vectors,
  /// this is equivalent to cosine similarity.
  static double matchScore(List<double> e1, List<double> e2) {
    return _cosineSimilarity(e1, e2);
  }

  /// Find best match among db embeddings
  /// dbEmbeddings: List<Map<String, dynamic>> where entry has 'roll' and 'embedding'
  /// Returns map { 'roll': String, 'score': double } or null if no match
  static Map<String, dynamic>? findBestMatch({
    required List<Map<String, dynamic>> dbEmbeddings,
    required List<double> inputEmbedding,
    double threshold = 0.80, // >= 0.80 is considered match (tune as needed)
  }) {
    double bestScore = -2.0;
    String? bestRoll;

    for (final entry in dbEmbeddings) {
      final stored = (entry['embedding'] as List).map((e) => (e as num).toDouble()).toList();
      if (stored.length != inputEmbedding.length) continue;
      final score = matchScore(stored, inputEmbedding);
      if (score > bestScore) {
        bestScore = score;
        bestRoll = entry['roll']?.toString();
      }
    }

    if (bestScore >= threshold && bestRoll != null) {
      return {'roll': bestRoll, 'score': bestScore};
    }
    return null;
  }
}
