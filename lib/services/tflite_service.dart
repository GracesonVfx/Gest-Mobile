import 'package:flutter/services.dart';
import 'package:tflite_flutter/tflite_flutter.dart';
import 'package:logger/logger.dart';

class PredictionResult {
  final String label;
  final double prob;
  PredictionResult(this.label, this.prob);
}

class TFLiteService {
  final Logger _logger = Logger();
  Interpreter? _interpreter;
  List<String> _labels = [];

  bool get isLoaded => _interpreter != null && _labels.isNotEmpty;

  Future<void> init() async {
    try {
      // Load Labels
      final labelsData = await rootBundle.loadString('assets/labels.txt');
      _labels = labelsData.split('\n').where((s) => s.trim().isNotEmpty).toList();
      _logger.i('Loaded ${_labels.length} labels');

      // Load Model
      _interpreter = await Interpreter.fromAsset('assets/model.tflite');
      _logger.i('Model loaded successfully');
      
      final inputShape = _interpreter!.getInputTensor(0).shape;
      final outputShape = _interpreter!.getOutputTensor(0).shape;
      _logger.i('Input Shape: $inputShape, Output Shape: $outputShape');

    } catch (e) {
      _logger.e('Failed to load model or labels: $e');
    }
  }

  PredictionResult predict(List<double> features) {
    if (!isLoaded) return PredictionResult("?", 0.0);
    
    // Ensure 126 features
    if (features.length != 126) {
      _logger.w('Expected 126 features, got ${features.length}');
      return PredictionResult("?", 0.0);
    }

    // Input shape is typically [1, 126]
    var input = [features];
    
    // Output shape is typically [1, N] where N length
    var output = List.filled(_labels.length, 0.0).reshape([1, _labels.length]);

    try {
      _interpreter!.run(input, output);
      
      final List<double> results = output[0].cast<double>();
      
      double maxProb = -1.0;
      int maxIdx = -1;
      
      for (int i = 0; i < results.length; i++) {
        if (results[i] > maxProb) {
          maxProb = results[i];
          maxIdx = i;
        }
      }

      if (maxIdx >= 0 && maxIdx < _labels.length) {
        return PredictionResult(_labels[maxIdx], maxProb);
      }
    } catch (e) {
      _logger.e('Error running inference: $e');
    }

    return PredictionResult("?", 0.0);
  }

  void dispose() {
    _interpreter?.close();
  }
}
