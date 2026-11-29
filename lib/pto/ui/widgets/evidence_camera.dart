import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:mdeps_flutter/core/l10n/l10n.dart';
import 'package:mdeps_flutter/core/theme/vx_colors.dart';

/// Evidence camera retaining the existing visual shell while delegating the
/// actual rear-camera capture to the platform picker.
class EvidenceCameraScreen extends StatefulWidget {
  const EvidenceCameraScreen({super.key});

  @override
  State<EvidenceCameraScreen> createState() => _EvidenceCameraScreenState();
}

class _EvidenceCameraScreenState extends State<EvidenceCameraScreen> {
  final _picker = ImagePicker();
  bool _capturing = false;

  Future<void> _capture() async {
    if (_capturing) return;
    setState(() => _capturing = true);
    try {
      final photo = await _picker.pickImage(
        source: ImageSource.camera,
        preferredCameraDevice: CameraDevice.rear,
        imageQuality: 92,
      );
      if (photo != null && mounted) Navigator.pop(context, photo.path);
    } on Object {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(context.tr('pto_camera_permission_denied'))),
        );
      }
    } finally {
      if (mounted) setState(() => _capturing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Stack(
          children: [
            Positioned.fill(
              child: Container(
                margin: const EdgeInsets.fromLTRB(16, 64, 16, 140),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(20),
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [Color(0xFF1A1F2B), Color(0xFF0B1A33)],
                  ),
                  border: Border.all(color: Colors.white24),
                ),
                child: const Center(
                  child: Icon(
                    Icons.center_focus_weak,
                    size: 96,
                    color: Colors.white38,
                  ),
                ),
              ),
            ),
            Positioned(
              top: 8,
              left: 8,
              right: 8,
              child: Row(
                children: [
                  IconButton(
                    tooltip: context.tr('pto_a11y_close_camera'),
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close, color: Colors.white),
                  ),
                  const SizedBox(width: 4),
                  Text(
                    context.tr('pto_camera_title'),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
            Positioned(
              bottom: 40,
              left: 0,
              right: 0,
              child: Center(
                child: Semantics(
                  button: true,
                  label: context.tr('pto_a11y_capture_evidence_photo'),
                  child: GestureDetector(
                    onTap: _capture,
                    child: Container(
                      width: 76,
                      height: 76,
                      padding: const EdgeInsets.all(5),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 3),
                      ),
                      child: DecoratedBox(
                        decoration: const BoxDecoration(
                          color: Colors.white,
                          shape: BoxShape.circle,
                        ),
                        child: _capturing
                            ? const Padding(
                                padding: EdgeInsets.all(20),
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const Icon(Icons.camera_alt, color: Vx.blue),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class EvidenceThumbnail extends StatelessWidget {
  const EvidenceThumbnail({
    super.key,
    required this.path,
    required this.semanticLabel,
  });

  final String path;
  final String semanticLabel;

  @override
  Widget build(BuildContext context) {
    final file = File(path);
    return Semantics(
      image: true,
      label: semanticLabel,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: SizedBox(
          width: 52,
          height: 52,
          child: file.existsSync()
              ? Image.file(
                  file,
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => const _EvidenceFallback(),
                )
              : const _EvidenceFallback(),
        ),
      ),
    );
  }
}

class _EvidenceFallback extends StatelessWidget {
  const _EvidenceFallback();

  @override
  Widget build(BuildContext context) => const DecoratedBox(
    decoration: BoxDecoration(
      gradient: LinearGradient(colors: [Color(0xFF2F7BF5), Color(0xFF0B47B0)]),
    ),
    child: Icon(Icons.photo, color: Colors.white),
  );
}
