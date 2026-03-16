import 'dart:collection';
import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import '../../services/tflite_service.dart';
import '../../services/hand_tracker_service.dart';
import '../widgets/siri_wave_animation.dart';
import '../widgets/prediction_overlay.dart';
import '../widgets/glass_card.dart';

class HomeScreen extends StatefulWidget {
  final List<CameraDescription> cameras;

  const HomeScreen({super.key, required this.cameras});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  CameraController? _cameraController;
  final TFLiteService _tfliteService = TFLiteService();
  final HandTrackerService _handTracker = HandTrackerService();
  
  String _currentPrediction = "";
  bool _isPredicting = false;
  bool _showPrediction = false;

  // Prediction smoothing properties
  final Queue<String> _predictionQueue = Queue<String>();
  final int _queueLength = 5;

  @override
  void initState() {
    super.initState();
    _initServices();
  }

  Future<void> _initServices() async {
    await _tfliteService.init();
    await _handTracker.init();
    
    if (widget.cameras.isNotEmpty) {
      // Use front camera if available, otherwise first camera
      final camera = widget.cameras.firstWhere(
        (c) => c.lensDirection == CameraLensDirection.front,
        orElse: () => widget.cameras.first,
      );

      _cameraController = CameraController(
        camera,
        ResolutionPreset.medium,
        enableAudio: false,
        imageFormatGroup: ImageFormatGroup.yuv420,
      );

      await _cameraController!.initialize();
      if (!mounted) return;
      setState(() {});

      _startCameraStream();
    }
  }

  void _startCameraStream() {
    _cameraController!.startImageStream((CameraImage image) async {
      if (_isPredicting) return;
      _isPredicting = true;

      try {
        final sensorOrientation = _cameraController!.description.sensorOrientation;
        final variations = await _handTracker.processFrameVariations(image, sensorOrientation);

        if (variations.isNotEmpty && mounted) {
          String bestPrediction = "?";
          double bestProb = -1.0;

          // Test all permutations against the neural network and pick the one that makes sense
          for (var features in variations) {
            final res = _tfliteService.predict(features);
            if (res.prob > bestProb) {
              bestProb = res.prob;
              bestPrediction = res.label;
            }
          }

          if (bestPrediction != "?" && bestProb > 0.40) {
            _predictionQueue.addLast(bestPrediction);
            if (_predictionQueue.length > _queueLength) {
              _predictionQueue.removeFirst();
            }

            // Check if all recent predictions map to the same char
            bool isStable = _predictionQueue.length == _queueLength && 
                            _predictionQueue.every((p) => p == bestPrediction);

            if (isStable && _currentPrediction != bestPrediction) {
              setState(() {
                _currentPrediction = bestPrediction;
                _showPrediction = true;
              });
              // Hide after 2 seconds
              Future.delayed(const Duration(seconds: 2), () {
                if (mounted && _currentPrediction == bestPrediction) {
                  setState(() {
                    _showPrediction = false;
                    _predictionQueue.clear();
                  });
                }
              });
            }
          }
        }
      } catch (e) {
        debugPrint('Error in camera stream loop: $e');
      } finally {
        _isPredicting = false;
      }
    });
  }

  @override
  void dispose() {
    _cameraController?.dispose();
    _tfliteService.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_cameraController == null || !_cameraController!.value.isInitialized) {
      return const Scaffold(
        body: Center(
          child: CircularProgressIndicator(color: Color(0xFF06b6d4)),
        ),
      );
    }

    final size = MediaQuery.of(context).size;
    
    // Fallback simple scaling if needed, but FittedBox with AspectRatio works best
    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          // 1. Camera Background (Aspect Ratio fixed)
          SizedBox(
            width: size.width,
            height: size.height,
            child: FittedBox(
              fit: BoxFit.cover,
              child: SizedBox(
                width: size.width,
                height: size.width * _cameraController!.value.aspectRatio,
                child: CameraPreview(_cameraController!),
              ),
            ),
          ),
          
          // 2. Dark Gradient Overlay for better contrast
          Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Colors.black.withOpacity(0.4),
                  Colors.transparent,
                  Colors.black.withOpacity(0.8),
                ],
                stops: const [0.0, 0.5, 1.0],
              ),
            ),
          ),

          // 3. Header
          SafeArea(
            child: Align(
              alignment: Alignment.topCenter,
              child: Padding(
                padding: const EdgeInsets.only(top: 16.0),
                child: GlassCard(
                  padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 12.0),
                  borderRadius: BorderRadius.circular(30.0),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 8,
                        height: 8,
                        decoration: const BoxDecoration(
                          color: Color(0xFF10b981), // Green dot
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 12),
                      const Text(
                        'AI ACTIVE',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          letterSpacing: 2.0,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),

          // 4. Prediction Overlay (Center)
          Center(
            child: PredictionOverlay(
              prediction: _currentPrediction,
              animateIn: _showPrediction,
            ),
          ),

          // 5. Siri Wave Animation (Bottom)
          Align(
            alignment: Alignment.bottomCenter,
            child: Padding(
              padding: const EdgeInsets.only(bottom: 40.0),
              child: SiriWaveAnimation(
                isActive: true, // Always pulsing while camera is active
                size: 150.0,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
