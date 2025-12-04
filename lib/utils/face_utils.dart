// lib/utils/face_utils.dart
import 'dart:io';
import 'dart:math';
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';

class FaceUtils {
  // Create ML Kit face detector
  static final FaceDetector faceDetector = FaceDetector(
    options: FaceDetectorOptions(
      performanceMode: FaceDetectorMode.accurate,
      enableContours: true,
      enableLandmarks: true,
    ),
  );

  /// Extract normalized landmark-based embedding from an image file.
  /// Returns null when no face detected or error.
  static Future<List<double>?> extractEmbedding(File imageFile) async {
    try {
      final inputImage = InputImage.fromFile(imageFile);
      final faces = await faceDetector.processImage(inputImage);

      if (faces.isEmpty) return null;
      final face = faces.first;

      // Landmark list used to build embedding
      final List<FaceLandmarkType> points = [
        FaceLandmarkType.leftEye,
        FaceLandmarkType.rightEye,
        FaceLandmarkType.noseBase,
        FaceLandmarkType.leftMouth,
        FaceLandmarkType.rightMouth,
      ];

      final List<double> embedding = [];

      for (var point in points) {
        final landmark = face.landmarks[point];
        if (landmark != null) {
          // convert to double explicitly
          final dx = landmark.position.x.toDouble();
          final dy = landmark.position.y.toDouble();
          embedding.add(dx);
          embedding.add(dy);
        } else {
          // placeholders if landmark missing
          embedding.add(0.0);
          embedding.add(0.0);
        }
      }

      // Normalize vector (important for cosine similarity)
      final double norm = sqrt(embedding.fold(0.0, (p, c) => p + c * c));
      if (norm != 0.0) {
        return embedding.map((e) => e / norm).toList();
      } else {
        return embedding; // all zero case
      }
    } catch (e) {
      // swallow and return null on errors
      return null;
    }
  }

  /// Euclidean distance (kept for reference — not used by cosine matcher)
  static double calculateDistance(List<double> e1, List<double> e2) {
    double sum = 0.0;
    for (int i = 0; i < e1.length; i++) {
      sum += pow(e1[i] - e2[i], 2).toDouble();
    }
    return sqrt(sum);
  }
}
