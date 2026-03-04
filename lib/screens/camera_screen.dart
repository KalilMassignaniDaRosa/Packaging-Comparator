import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../services/camera_service.dart';
import '../services/ai/ai_service.dart';
import '../config/ai_config.dart';
import 'result_screen.dart';
import 'references_screen.dart';
import '../models/capture_step.dart';
import '../services/history_service.dart';
import '../widgets/full_screen_swiper.dart';
import 'history_screen.dart';
import '../services/network_service.dart';

class CameraScreen extends StatefulWidget {
  const CameraScreen({super.key});

  @override
  State<CameraScreen> createState() => _CameraScreenState();
}

class _CameraScreenState extends State<CameraScreen> {
  CaptureStep _currentStep = CaptureStep.reference;
  
  File? _displayReferenceImage;
  File? _displayInspectionImage;
  
  Future<File>? _optimizedReferenceFuture;
  Future<File>? _optimizedInspectionFuture;

  bool _isAnalyzing = false;
  bool _isCapturing = false;
  
  String? _errorMessage;
  String? _retryMessage;

  @override
  void initState() {
    super.initState();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  }

  Future<void> _openReferences() async {
    if (_isCapturing) return;

    final File? selectedReference = await Navigator.push<File>(
      context,
      MaterialPageRoute(builder: (_) => const ReferencesScreen()),
    );

    if (!mounted) return;

    if (selectedReference != null) {
      setState(() {
        _displayReferenceImage = selectedReference;
        _optimizedReferenceFuture = Future.value(selectedReference);
      });
    }
  }

  Future<void> _captureImage() async {
    if (_isCapturing) return;

    final hasPermission = await CameraService.requestCameraPermission();
    if (!hasPermission) {
      if (mounted) {
        setState(() {
          _errorMessage = 'Camera permission denied';
        });
      }
      return;
    }

    setState(() {
      _isCapturing = true;
      _errorMessage = null;
    });

    try {
      final File? rawFile = await CameraService.takePicture();
      
      if (rawFile == null) {
        if (mounted) setState(() => _isCapturing = false);
        return;
      }

      await HapticFeedback.mediumImpact();
      
      final Future<File> optimizationTask = CameraService.optimizeImage(rawFile);

      if (mounted) {
        setState(() {
          if (_currentStep == CaptureStep.reference) {
            _displayReferenceImage = rawFile;
            _optimizedReferenceFuture = optimizationTask;
          } else {
            _displayInspectionImage = rawFile;
            _optimizedInspectionFuture = optimizationTask;
          }
        });
      }
    } catch (e) {
      debugPrint('Capture error: $e');
      if (mounted) {
        setState(() {
          _errorMessage = AIConfig.isDebug ? 'Error: $e' : 'Failed to take photo';
        });
      }
    } finally {
      if (mounted) setState(() => _isCapturing = false);
    }
  }

  void _confirmImage() {
    setState(() {
      if (_currentStep == CaptureStep.reference) {
        _currentStep = CaptureStep.inspection;
      } else {
        _currentStep = CaptureStep.completed;
      }
    });
  }

  void _retakeImage() {
    setState(() {
      if (_currentStep == CaptureStep.reference) {
        _displayReferenceImage = null;
        _optimizedReferenceFuture = null;
      } else {
        _displayInspectionImage = null;
        _optimizedInspectionFuture = null;
      }
    });
  }

  void _backToPreviousStep() {
    setState(() {
      if (_currentStep == CaptureStep.inspection) {
        _currentStep = CaptureStep.reference;
        _displayReferenceImage = null;
        _optimizedReferenceFuture = null;
      }
    });
  }

  Future<void> _analyzeImages() async {
    if (_optimizedReferenceFuture == null || _optimizedInspectionFuture == null) {
      setState(() => _errorMessage = 'Missing images to compare');
      return;
    }

    final bool hasConnection = await NetworkService.isConnected();
    if (!hasConnection) {
      setState(() {
        _errorMessage = 'No internet connection! Check your Wi-Fi or mobile data';
      });
      return;
    }

    setState(() {
      _isAnalyzing = true;
      _errorMessage = null;
      _retryMessage = null;
    });

    try {
      final File finalRefImage = await _optimizedReferenceFuture!;
      final File finalInspImage = await _optimizedInspectionFuture!;

      const int maxRetries = 10;
      int retryCount = 0;

      while (retryCount < maxRetries) {
        try {
          final aiService = AIService();
          final result = await aiService.compareImages(
            finalRefImage,
            finalInspImage,
          );

          await HistoryService().saveResult(
            result,
            finalRefImage,
            finalInspImage,
          );

          if (!mounted) return;

          Navigator.pushReplacement(
            context,
            MaterialPageRoute(
              builder: (_) => ResultScreen(
                result: result,
                referenceImage: finalRefImage,
                inspectionImage: finalInspImage,
              ),
            ),
          );
          return;
        } catch (e) {
          final errorStr = e.toString();
          if (errorStr.contains('503') || errorStr.contains('overloaded') || errorStr.contains('SocketException')) {
            retryCount++;
            if (retryCount < maxRetries) {
              if (mounted) {
                setState(() => _retryMessage = 'Unstable network! Attempt $retryCount...');
              }
              await Future.delayed(const Duration(seconds: 2));
              continue;
            }
          }
          throw e;
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage = AIConfig.isDebug
              ? 'AI Error: $e'
              : 'Could not complete analysis! Check your connection and try again';
        });
      }
    } finally {
      if (mounted) setState(() => _isAnalyzing = false);
    }
  }

  @override
  void dispose() {
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.manual, overlays: SystemUiOverlay.values);
    super.dispose();
  }

  bool _hasCurrentImage() {
    return _currentStep == CaptureStep.reference
        ? _displayReferenceImage != null
        : _displayInspectionImage != null;
  }

  Future<bool> _onWillPop() async {
    if (_currentStep == CaptureStep.inspection) {
      _backToPreviousStep();
      return false;
    }
    return true;
  }

  @override
  Widget build(BuildContext context) {
    return WillPopScope(
      onWillPop: _onWillPop,
      child: Scaffold(
        backgroundColor: Colors.black,
        body: Stack(
          children: [
            _buildMainContent(),
            Positioned(top: 0, left: 0, right: 0, child: _buildHeader()),
            Positioned(bottom: 0, left: 0, right: 0, child: _buildControls()),
            if (_isAnalyzing) _buildAnalyzingOverlay(),
            if (_errorMessage != null) _buildErrorBanner(),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    final bool showHistory = _currentStep == CaptureStep.reference || _currentStep == CaptureStep.inspection;

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.only(top: 16, left: 16, right: 16),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: Colors.black.withOpacity(0.6),
            borderRadius: BorderRadius.circular(24),
          ),
          child: Row(
            children: [
              const SizedBox(width: 48),

              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _buildStepIndicator(),
                    const SizedBox(height: 4),
                    Text(
                      _getStepTitle(),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        shadows: [Shadow(color: Colors.black, blurRadius: 2)],
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),

              if (showHistory)
                IconButton(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => HistoryScreen()),
                    );
                  },
                  icon: const Icon(Icons.history, color: Colors.white),
                )
              else
                const SizedBox(width: 48),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStepIndicator() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: CaptureStep.values.map((step) {
        final isActive = step == _currentStep;
        final isCompleted = step.index < _currentStep.index;

        return Container(
          margin: const EdgeInsets.symmetric(horizontal: 4),
          width: 10,
          height: 10,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: isCompleted || isActive ? Colors.blue : Colors.grey[800],
            border: Border.all(
              color: isActive ? Colors.white : Colors.transparent,
              width: 1.5,
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildMainContent() {
    if (_hasCurrentImage()) return _buildImagePreview();
    return _buildCameraPlaceholder();
  }

  Widget _buildCameraPlaceholder() {
  final bool isReference = _currentStep == CaptureStep.reference;
  
  return Container(
    color: Colors.black,
    child: Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
            decoration: BoxDecoration(
              color: isReference ? Colors.blue.withOpacity(0.2) : Colors.orange.withOpacity(0.2),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: isReference ? Colors.blue : Colors.orange,
                width: 2,
              ),
            ),
            child: Text(
              isReference ? 'STEP 1' : 'STEP 2',
              style: TextStyle(
                color: isReference ? Colors.blue : Colors.orange,
                fontSize: 24,
                fontWeight: FontWeight.bold,
                letterSpacing: 2,
              ),
            ),
          ),
          
          const SizedBox(height: 16),
          
          Text(
            isReference ? 'Reference Photo' : 'Inspection Photo',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 28,
              fontWeight: FontWeight.bold,
            ),
          ),
          
          const SizedBox(height: 8),
          
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 40),
            child: Text(
              isReference 
                  ? 'Take a photo of the standard packaging (correct model)'
                  : 'Take a photo of the packaging to be inspected',
              style: const TextStyle(
                color: Colors.white70,
                fontSize: 14,
              ),
              textAlign: TextAlign.center,
            ),
          ),
          
          const SizedBox(height: 48),
          
          Icon(
            isReference ? Icons.image : Icons.search,
            size: 64,
            color: isReference ? Colors.blue.withOpacity(0.7) : Colors.orange.withOpacity(0.7),
          ),
          
          const SizedBox(height: 32),
          
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.touch_app, color: Colors.white54, size: 20),
              const SizedBox(width: 8),
              const Text(
                'Tap the button below to open the camera',
                style: TextStyle(color: Colors.white54, fontSize: 14),
              ),
            ],
          ),
        ],
      ),
    ),
  );
}

  Widget _buildImagePreview() {
    final image = _currentStep == CaptureStep.reference
        ? _displayReferenceImage!
        : _displayInspectionImage!;

    return SizedBox.expand(
      child: Image.file(image, fit: BoxFit.cover),
    );
  }

  Widget _buildControls() {
    if (_currentStep == CaptureStep.completed) {
      return _buildAnalyzeControls();
    }

    if (_hasCurrentImage()) {
      return Container(
        padding: const EdgeInsets.all(24),
        color: Colors.black54,
        child: _buildConfirmationControls(),
      );
    }

    return Container(
      padding: const EdgeInsets.fromLTRB(24, 0, 24, 40),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          if (_currentStep == CaptureStep.reference)
            FloatingActionButton(
              heroTag: 'btnRef',
              onPressed: _isCapturing ? null : _openReferences,
              backgroundColor: Colors.white24,
              elevation: 0,
              child: const Icon(Icons.photo_library, color: Colors.white),
            )
          else if (_currentStep == CaptureStep.inspection)
            FloatingActionButton(
              heroTag: 'btnBack',
              onPressed: _isCapturing ? null : _backToPreviousStep,
              backgroundColor: Colors.white24,
              elevation: 0,
              child: const Icon(Icons.arrow_back, color: Colors.white),
            )
          else
            const SizedBox(width: 56),

          FloatingActionButton.large(
            heroTag: 'btnCapture',
            onPressed: _isCapturing ? null : _captureImage,
            backgroundColor: _isCapturing ? Colors.grey : Colors.white,
            child: _isCapturing
                ? const CircularProgressIndicator(color: Colors.black38)
                : const Icon(Icons.camera_alt, size: 40, color: Colors.black),
          ),

          const SizedBox(width: 56),
        ],
      ),
    );
  }

  Widget _buildConfirmationControls() {
    return Row(
      children: [
        Expanded(
          child: OutlinedButton(
            style: OutlinedButton.styleFrom(
              side: const BorderSide(color: Colors.white),
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 12),
            ),
            onPressed: _retakeImage,
            child: const Text('Retake'),
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.blue,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 12),
            ),
            onPressed: _confirmImage,
            child: const Text('Confirm'),
          ),
        ),
      ],
    );
  }

  Widget _buildAnalyzeControls() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: const BoxDecoration(
        color: Colors.black87,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Expanded(
                child: _buildPreviewCard(
                  image: _displayReferenceImage!,
                  label: 'Reference',
                  color: Colors.blue,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildPreviewCard(
                  image: _displayInspectionImage!,
                  label: 'Inspection',
                  color: Colors.orange,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          const Text(
            'Tap the image to enlarge',
            style: TextStyle(color: Colors.white54, fontSize: 12),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 24),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: Colors.grey),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                  ),
                  onPressed: () {
                    setState(() {
                      _currentStep = CaptureStep.reference;
                      _displayReferenceImage = null;
                      _displayInspectionImage = null;
                      _optimizedReferenceFuture = null;
                      _optimizedInspectionFuture = null;
                    });
                  },
                  child: const Text('Cancel', style: TextStyle(fontSize: 16)),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                flex: 2,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.blue,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                  ),
                  onPressed: _isAnalyzing ? null : _analyzeImages,
                  child: const Text('Analyze',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildPreviewCard({required File image, required String label, required Color color}) {
    return Column(
      children: [
        Text(
          label,
          style: TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.bold, letterSpacing: 1.0),
        ),
        const SizedBox(height: 6),
        GestureDetector(
          onTap: () => _showFullImageWithSwipe(label == 'Reference' ? 0 : 1),
          child: Container(
            height: 150,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: color.withOpacity(0.5), width: 2),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: Image.file(image, fit: BoxFit.cover, width: double.infinity),
            ),
          ),
        ),
      ],
    );
  }

  void _showFullImageWithSwipe(int initialPage) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => FullScreenImageSwiper(
          images: [_displayReferenceImage!, _displayInspectionImage!],
          titles: const ['Reference', 'Inspection'],
          initialPage: initialPage,
        ),
      ),
    );
  }

  Widget _buildAnalyzingOverlay() {
    return Container(
      color: Colors.black87,
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const SizedBox(width: 50, height: 50, child: CircularProgressIndicator(color: Colors.blue, strokeWidth: 4)),
            if (_retryMessage != null) ...[
              const SizedBox(height: 24),
              Text(_retryMessage!, style: const TextStyle(color: Colors.white, fontSize: 16), textAlign: TextAlign.center),
            ] else ...[
              const SizedBox(height: 24),
              const Text('Analyzing differences...', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w500)),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildErrorBanner() {
    return Positioned(
      top: 0,
      left: 0,
      right: 0,
      child: SafeArea(
        child: Container(
          margin: const EdgeInsets.all(16),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.red.withOpacity(0.95),
            borderRadius: BorderRadius.circular(12),
            boxShadow: [const BoxShadow(color: Colors.black26, blurRadius: 10, offset: Offset(0, 4))],
          ),
          child: Row(
            children: [
              const Icon(Icons.error_outline, color: Colors.white),
              const SizedBox(width: 12),
              Expanded(
                child: Text(_errorMessage!, style: const TextStyle(color: Colors.white)),
              ),
              IconButton(
                icon: const Icon(Icons.close, color: Colors.white),
                onPressed: () => setState(() => _errorMessage = null),
              )
            ],
          ),
        ),
      ),
    );
  }

  String _getStepTitle() {
    switch (_currentStep) {
      case CaptureStep.reference: return 'Step 1: Reference Photo';
      case CaptureStep.inspection: return 'Step 2: Inspection Photo';
      case CaptureStep.completed: return 'Step 3: Comparison';
    }
  }
}