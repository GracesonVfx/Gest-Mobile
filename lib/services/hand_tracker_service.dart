import 'package:camera/camera.dart';
import 'package:hand_landmarker/hand_landmarker.dart';
import 'package:logger/logger.dart';

class HandTrackerService {
  final Logger _logger = Logger();
  late HandLandmarkerPlugin _handLandmarker;
  bool _isProcessing = false;
  bool _isInitialized = false;

  Future<void> init() async {
    try {
      _handLandmarker = HandLandmarkerPlugin.create(numHands: 2);
      _isInitialized = true;
      _logger.i('HandLandmarker initialized successfully.');
    } catch (e) {
      _logger.e('Failed to initialize HandLandmarker: $e');
    }
  }

  /// Because the plugin ignores handedness, we generate combinations of Left Hand / Right Hand assignments.
  /// We also scale the coordinates to mirror the 640x480 aspect ratio of the training JS web client, correcting squashed axes!
  Future<List<List<double>>> processFrameVariations(CameraImage image, int sensorOrientation) async {
    if (!_isInitialized || _isProcessing) return [];

    _isProcessing = true;
    try {
      final hands = _handLandmarker.detect(image, sensorOrientation);
      if (hands.isEmpty) return [];

      double w = image.width.toDouble();
      double h = image.height.toDouble();
      if (sensorOrientation == 90 || sensorOrientation == 270) {
        w = image.height.toDouble();
        h = image.width.toDouble();
      }

      // Map to 640x480 space to fix Aspect Ratio Squashing
      double scaleX = w / 640.0;
      double scaleY = h / 480.0;

      List<List<double>> extractedHands = [];
      for (int idx = 0; idx < hands.length; idx++) {
        if (idx > 1) break;
        final hand = hands[idx];
        List<double> pts = List.filled(63, 0.0);
        
        if (hand.landmarks.isNotEmpty) {
          final wrist = hand.landmarks.first;
          for (int i = 0; i < 21; i++) {
            if (i < hand.landmarks.length) {
               pts[i * 3]     = (hand.landmarks[i].x - wrist.x) * scaleX;
               pts[i * 3 + 1] = (hand.landmarks[i].y - wrist.y) * scaleY;
               pts[i * 3 + 2] = (hand.landmarks[i].z - wrist.z);
            }
          }
        }
        extractedHands.add(pts);
      }

      List<List<double>> permutations = [];
      if (extractedHands.length == 1) {
        // Option A: Left Hand
        List<double> f1 = List.filled(126, 0.0);
        for(int i=0; i<63; i++) f1[i] = extractedHands[0][i];
        permutations.add(f1);
        
        // Option B: Right Hand
        List<double> f2 = List.filled(126, 0.0);
        for(int i=0; i<63; i++) f2[63+i] = extractedHands[0][i];
        permutations.add(f2);
      } else if (extractedHands.length == 2) {
        // Option A: H0=Left, H1=Right
        List<double> f1 = List.filled(126, 0.0);
        for(int i=0; i<63; i++) {
           f1[i] = extractedHands[0][i];
           f1[63+i] = extractedHands[1][i];
        }
        permutations.add(f1);

        // Option B: H1=Left, H0=Right
        List<double> f2 = List.filled(126, 0.0);
        for(int i=0; i<63; i++) {
           f2[i] = extractedHands[1][i];
           f2[63+i] = extractedHands[0][i];
        }
        permutations.add(f2);
      }

      return permutations;

    } catch (e) {
      _logger.e('Error processing frame: $e');
      return [];
    } finally {
      _isProcessing = false;
    }
  }
}
