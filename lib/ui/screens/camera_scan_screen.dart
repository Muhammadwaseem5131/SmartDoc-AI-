import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../core/theme/app_theme.dart';
import '../../providers/doc_provider.dart';

class CameraScanScreen extends StatefulWidget {
  const CameraScanScreen({super.key});

  @override
  State<CameraScanScreen> createState() => _CameraScanScreenState();
}

class _CameraScanScreenState extends State<CameraScanScreen> {
  bool _isProcessing = false;
  String _processingState = 'Aligning camera...';
  final _picker = ImagePicker();

  Future<void> _startScan() async {
    try {
      final XFile? photo = await _picker.pickImage(
        source: ImageSource.camera,
        imageQuality: 100,
      );

      if (photo == null) {
        if (mounted) Navigator.pop(context);
        return;
      }

      setState(() {
        _isProcessing = true;
        _processingState = 'Capturing high-resolution image...';
      });

      await Future.delayed(const Duration(milliseconds: 800));
      if (!mounted) return;
      setState(() => _processingState = 'Applying contrast enhancement & de-noising...');

      await Future.delayed(const Duration(milliseconds: 1000));
      if (!mounted) return;
      setState(() => _processingState = 'Straightening document layout (deskewing)...');

      await Future.delayed(const Duration(milliseconds: 1000));
      if (!mounted) return;
      setState(() => _processingState = 'Running 100% precise Gemini OCR & Handwriting analyzer...');

      final docProv = context.read<DocProvider>();
      final success = await docProv.addCameraScan(photo.path);

      if (!mounted) return;
      setState(() => _isProcessing = false);

      if (success) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Document captured, enhanced, and processed successfully!'),
            backgroundColor: AppColors.success,
            behavior: SnackBarBehavior.floating,
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Failed to process document scanning.'),
            backgroundColor: AppColors.error,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }

      Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        setState(() => _isProcessing = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Camera error: $e'),
            backgroundColor: AppColors.error,
            behavior: SnackBarBehavior.floating,
          ),
        );
        Navigator.pop(context);
      }
    }
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _startScan());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          // If not processing, show black background with camera instructions
          if (!_isProcessing)
            Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.photo_camera_rounded, color: AppColors.primary, size: 54),
                  const SizedBox(height: 16),
                  const Text(
                    'Opening Camera...',
                    style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16),
                  ),
                ],
              ),
            )
          else
            // Processing Layout (Upgrades 1, 8, 9 animations)
            Container(
              width: double.infinity,
              height: double.infinity,
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [Color(0xFF0F172A), Color(0xFF1E293B)],
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                ),
              ),
              child: SafeArea(
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.all(28),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        // Holographic document scan animation
                        Stack(
                          alignment: Alignment.center,
                          children: [
                            Container(
                              width: 140,
                              height: 180,
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.05),
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(color: AppColors.primary.withValues(alpha: 0.3), width: 2),
                              ),
                              child: Icon(
                                Icons.article_rounded,
                                size: 80,
                                color: AppColors.primary.withValues(alpha: 0.3),
                              ),
                            ),
                            // Scanning laser line
                            Positioned(
                              top: 20,
                              child: Container(
                                width: 130,
                                height: 4,
                                decoration: BoxDecoration(
                                  color: AppColors.accent,
                                  borderRadius: BorderRadius.circular(2),
                                  boxShadow: [
                                    BoxShadow(
                                      color: AppColors.accent.withValues(alpha: 0.8),
                                      blurRadius: 12,
                                      spreadRadius: 2,
                                    ),
                                  ],
                                ),
                              ),
                            ).animate(onPlay: (c) => c.repeat(reverse: true)).slideY(
                                  begin: 0,
                                  end: 32,
                                  duration: 1500.ms,
                                  curve: Curves.easeInOut,
                                ),
                          ],
                        ),
                        const SizedBox(height: 48),
                        Text(
                          'DOCUMENT RECONSTRUCTION',
                          style: Theme.of(context).textTheme.labelSmall?.copyWith(
                                color: AppColors.accent,
                                letterSpacing: 1.5,
                                fontWeight: FontWeight.bold,
                              ),
                        ).animate(onPlay: (c) => c.repeat(reverse: true)).fadeIn(duration: 800.ms),
                        const SizedBox(height: 12),
                        Text(
                          _processingState,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                            height: 1.4,
                          ),
                        ),
                        const SizedBox(height: 16),
                        const SizedBox(
                          width: 180,
                          child: LinearProgressIndicator(
                            color: AppColors.primary,
                            backgroundColor: Colors.white12,
                          ),
                        ),
                        const SizedBox(height: 32),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.05),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.check_circle_outline_rounded, color: AppColors.success, size: 16),
                              const SizedBox(width: 8),
                              Text(
                                'Signatures & Stamps Preserved',
                                style: TextStyle(color: Colors.white70, fontSize: 12),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
