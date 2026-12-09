import 'dart:io';

import 'package:camera/camera.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../../core/constants/app_assets.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimens.dart';
import '../../../../core/theme/app_text_styles.dart';

enum KycScanSide { recto, verso }

/// Écran de capture caméra CNI recto / verso (design identique à Crone Marchand).
class KycScanPage extends StatefulWidget {
  const KycScanPage({
    super.key,
    required this.side,
    required this.onConfirm,
  });

  final KycScanSide side;
  final ValueChanged<String> onConfirm;

  @override
  State<KycScanPage> createState() => _KycScanPageState();
}

class _KycScanPageState extends State<KycScanPage> {
  static const double _sampleWidth = 160;
  static const double _sampleHeight = 100;
  static const double _frameWidth = 334;
  static const double _frameHeight = 250;
  static const double _frameBorderWidth = 3;
  static const double _shutterOuter = 72;
  static const double _shutterMid = 56;
  static const double _shutterInner = 44;
  static const double _torchSize = 48;
  static const double _closeBtnSize = 40;

  CameraController? _controller;
  bool _isInitialized = false;
  bool _torchOn = false;
  String? _capturedPath;

  bool get _isRecto => widget.side == KycScanSide.recto;

  @override
  void initState() {
    super.initState();
    _initCamera();
  }

  Future<void> _initCamera() async {
    try {
      final cameras = await availableCameras();
      if (cameras.isEmpty) return;
      final back = cameras.firstWhere(
        (c) => c.lensDirection == CameraLensDirection.back,
        orElse: () => cameras.first,
      );
      _controller = CameraController(
        back,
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

  Future<void> _toggleTorch() async {
    if (_controller == null || !_isInitialized) return;
    try {
      final next = !_torchOn;
      await _controller!.setFlashMode(next ? FlashMode.torch : FlashMode.off);
      if (mounted) setState(() => _torchOn = next);
    } catch (_) {}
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
            const SizedBox(height: AppDimens.space20),
            _isRecto
                ? Image.asset(
                    AppAssets.cniRecto,
                    width: _sampleWidth,
                    height: _sampleHeight,
                    fit: BoxFit.contain,
                  )
                : SvgPicture.asset(
                    AppAssets.cniVerso,
                    width: _sampleWidth,
                    height: _sampleHeight,
                    fit: BoxFit.contain,
                  ),
            const SizedBox(height: AppDimens.space16),
            Padding(
              padding:
                  const EdgeInsets.symmetric(horizontal: AppDimens.space32),
              child: Text(
                _isRecto
                    ? 'kyc.scan_recto_instruction'.tr()
                    : 'kyc.scan_verso_instruction'.tr(),
                textAlign: TextAlign.center,
                style: AppTextStyles.tileTitle.copyWith(
                  color: AppColors.background,
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            const SizedBox(height: AppDimens.space24),
            Padding(
              padding:
                  const EdgeInsets.symmetric(horizontal: AppDimens.pagePadding),
              child: SizedBox(
                width: _frameWidth,
                height: _frameHeight,
                child: Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(AppDimens.radius24),
                    border: Border.all(
                      color: AppColors.grey,
                      width: _frameBorderWidth,
                    ),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(AppDimens.radius20),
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
            SizedBox(
              height: 80,
              child: Stack(
                children: [
                  Center(
                    child: GestureDetector(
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
                  ),
                  Positioned(
                    right: AppDimens.pagePadding,
                    top: 0,
                    bottom: 0,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        GestureDetector(
                          onTap: _toggleTorch,
                          child: Container(
                            width: _torchSize,
                            height: _torchSize,
                            decoration: const BoxDecoration(
                              color: AppColors.greyLight,
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              _torchOn
                                  ? Icons.flashlight_on
                                  : Icons.flashlight_off,
                              color: AppColors.textPrimary,
                              size: AppDimens.icon22,
                            ),
                          ),
                        ),
                        const SizedBox(height: AppDimens.space4),
                        Text(
                          _torchOn
                              ? 'kyc.torch_off'.tr()
                              : 'kyc.torch_on'.tr(),
                          style: AppTextStyles.caption.copyWith(
                            color: AppColors.background,
                            fontSize: 10,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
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
