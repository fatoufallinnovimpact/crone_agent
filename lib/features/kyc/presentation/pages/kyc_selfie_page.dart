import 'dart:io';

import 'package:camera/camera.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimens.dart';
import '../../../../core/theme/app_text_styles.dart';

/// Écran de capture selfie KYC (cadre ovale caméra frontale, design Crone Marchand).
class KycSelfiePage extends StatefulWidget {
  const KycSelfiePage({super.key, required this.onConfirm});

  final ValueChanged<String> onConfirm;

  @override
  State<KycSelfiePage> createState() => _KycSelfiePageState();
}

class _KycSelfiePageState extends State<KycSelfiePage> {
  static const double _ovalWidth = 300;
  static const double _ovalHeight = 396;
  static const double _ovalRadius = 150;
  static const double _frameBorderWidth = 3;
  static const double _shutterOuter = 72;
  static const double _shutterMid = 56;
  static const double _shutterInner = 44;
  static const double _closeBtnSize = 40;

  CameraController? _controller;
  bool _isInitialized = false;
  String? _capturedPath;

  @override
  void initState() {
    super.initState();
    _initCamera();
  }

  Future<void> _initCamera() async {
    try {
      final cameras = await availableCameras();
      if (cameras.isEmpty) return;
      final front = cameras.firstWhere(
        (c) => c.lensDirection == CameraLensDirection.front,
        orElse: () => cameras.first,
      );
      _controller = CameraController(
        front,
        ResolutionPreset.high,
        enableAudio: false,
      );
      await _controller!.initialize();
      if (mounted) setState(() => _isInitialized = true);
    } catch (_) {}
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  Future<void> _takePicture() async {
    if (_controller == null || !_isInitialized) return;
    try {
      final file = await _controller!.takePicture();
      if (mounted) setState(() => _capturedPath = file.path);
    } catch (_) {}
  }

  void _retake() => setState(() => _capturedPath = null);

  void _confirm() {
    if (_capturedPath != null) {
      widget.onConfirm(_capturedPath!);
    }
  }

  @override
  Widget build(BuildContext context) {
    return _capturedPath != null ? _buildPreview() : _buildScanner();
  }

  Widget _buildScanner() {
    return Scaffold(
      backgroundColor: AppColors.kycScannerBg,
      body: SafeArea(
        child: Column(
          children: [
            _buildCloseButton(),
            const SizedBox(height: AppDimens.space24),
            Text(
              'kyc.selfie_instruction'.tr(),
              textAlign: TextAlign.center,
              style: AppTextStyles.h3.copyWith(color: AppColors.background),
            ),
            const SizedBox(height: AppDimens.space24),
            Center(
              child: SizedBox(
                width: _ovalWidth,
                height: _ovalHeight,
                child: Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(_ovalRadius),
                    border: Border.all(
                      color: AppColors.grey,
                      width: _frameBorderWidth,
                    ),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(_ovalRadius - 3),
                    child: _isInitialized &&
                            _controller != null &&
                            _controller!.value.previewSize != null
                        ? OverflowBox(
                            alignment: Alignment.center,
                            child: FittedBox(
                              fit: BoxFit.cover,
                              child: SizedBox(
                                width: _controller!.value.previewSize!.height,
                                height: _controller!.value.previewSize!.width,
                                child: CameraPreview(_controller!),
                              ),
                            ),
                          )
                        : const Center(
                            child: CircularProgressIndicator(
                              color: AppColors.white,
                            ),
                          ),
                  ),
                ),
              ),
            ),
            const Spacer(),
            GestureDetector(
              onTap: _takePicture,
              child: Container(
                width: _shutterOuter,
                height: _shutterOuter,
                decoration: const BoxDecoration(
                  color: AppColors.greyLight,
                  shape: BoxShape.circle,
                ),
                child: Center(
                  child: Container(
                    width: _shutterMid,
                    height: _shutterMid,
                    decoration: const BoxDecoration(
                      color: AppColors.kycCaptureInner,
                      shape: BoxShape.circle,
                    ),
                    child: Center(
                      child: Container(
                        width: _shutterInner,
                        height: _shutterInner,
                        decoration: const BoxDecoration(
                          color: AppColors.white,
                          shape: BoxShape.circle,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: AppDimens.space24),
          ],
        ),
      ),
    );
  }

  Widget _buildPreview() {
    return Scaffold(
      backgroundColor: AppColors.kycScannerBg,
      body: SafeArea(
        child: Column(
          children: [
            _buildCloseButton(),
            const SizedBox(height: AppDimens.space16),
            Expanded(
              child: Image.file(
                File(_capturedPath!),
                width: double.infinity,
                fit: BoxFit.cover,
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppDimens.pagePadding,
                AppDimens.space20,
                AppDimens.pagePadding,
                AppDimens.space20,
              ),
              child: Column(
                children: [
                  SizedBox(
                    width: double.infinity,
                    height: AppDimens.buttonHeight,
                    child: ElevatedButton(
                      onPressed: _confirm,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.green,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius:
                              BorderRadius.circular(AppDimens.radiusFull),
                        ),
                      ),
                      child: Text(
                        'kyc.confirm_photo'.tr(),
                        style: AppTextStyles.body.copyWith(
                          color: AppColors.primary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: AppDimens.space16),
                  GestureDetector(
                    onTap: _retake,
                    child: Text(
                      'kyc.retake_photo'.tr(),
                      style: AppTextStyles.body.copyWith(
                        color: AppColors.background,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCloseButton() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppDimens.space16,
        AppDimens.space16,
        AppDimens.space16,
        0,
      ),
      child: Align(
        alignment: Alignment.centerLeft,
        child: GestureDetector(
          onTap: () => Navigator.of(context).pop(),
          child: Container(
            width: _closeBtnSize,
            height: _closeBtnSize,
            decoration: const BoxDecoration(
              color: AppColors.greyLight,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.close,
              color: AppColors.textPrimary,
              size: AppDimens.icon20,
            ),
          ),
        ),
      ),
    );
  }
}
