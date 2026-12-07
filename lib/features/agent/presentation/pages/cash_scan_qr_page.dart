import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../../../../core/network/api_exception.dart';
import '../../../../core/routing/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimens.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/app_primary_button.dart';
import '../../../../core/widgets/app_snackbar.dart';
import '../../data/models/cash_operation_type.dart';
import '../../data/repositories/agent_repository.dart';
import 'cash_operation_page.dart';

/// Scanner QR caméra pour Cash-in et Cash-out (déchiffrement identique à Crone Marchand).
class CashScanQrPage extends StatefulWidget {
  const CashScanQrPage({super.key, required this.type});

  final CashOperationType type;

  @override
  State<CashScanQrPage> createState() => _CashScanQrPageState();
}

class _CashScanQrPageState extends State<CashScanQrPage>
    with WidgetsBindingObserver {
  late final MobileScannerController _controller;
  bool _isTorchOn = false;
  bool _processing = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _controller = MobileScannerController(autoStart: true);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      if (!_processing) _controller.start();
    } else if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused) {
      _controller.stop();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _controller.dispose();
    super.dispose();
  }

  void _toggleTorch() {
    _controller.toggleTorch();
    setState(() => _isTorchOn = !_isTorchOn);
  }

  Future<void> _openManualPhone() async {
    if (_processing) return;
    setState(() => _processing = true);
    await _controller.stop();
    if (!mounted) return;
    final completed = await Navigator.of(context).push<bool>(
      AppRoutes.slideUp(CashOperationPage(type: widget.type)),
    );
    if (!mounted) return;
    if (completed == true) {
      Navigator.of(context).pop(true);
    } else {
      setState(() => _processing = false);
      await _controller.start();
    }
  }

  Future<void> _onDetect(BarcodeCapture capture) async {
    if (_processing) return;
    final raw = capture.barcodes.firstOrNull?.rawValue?.trim();
    if (raw == null || raw.isEmpty) return;

    setState(() => _processing = true);
    await _controller.stop();

    try {
      if (!mounted) return;
      final qrResult = await context.read<AgentRepository>().scanQrCode(raw);
      if (!mounted) return;

      final completed = await Navigator.of(context).push<bool>(
        AppRoutes.slideUp(
          CashOperationPage(type: widget.type, qrResult: qrResult),
        ),
      );
      if (!mounted) return;
      if (completed == true) {
        Navigator.of(context).pop(true);
      } else {
        setState(() => _processing = false);
        await _controller.start();
      }
    } on ApiException catch (e) {
      if (!mounted) return;
      AppSnackbar.error(context, e);
      setState(() => _processing = false);
      await _controller.start();
    } catch (_) {
      if (!mounted) return;
      AppSnackbar.show(
        context,
        'errors.qr_invalid'.tr(),
        type: SnackType.error,
      );
      setState(() => _processing = false);
      await _controller.start();
    }
  }

  @override
  Widget build(BuildContext context) {
    final prefix = widget.type.i18nPrefix;
    final isCashIn = widget.type == CashOperationType.cashIn;

    return Scaffold(
      backgroundColor: AppColors.black,
      body: Stack(
        fit: StackFit.expand,
        children: [
          MobileScanner(
            controller: _controller,
            onDetect: _onDetect,
          ),

          // Voile sombre léger autour du viseur
          IgnorePointer(
            child: Center(
              child: SizedBox(
                width: AppDimens.scannerFrameSize,
                height: AppDimens.scannerFrameSize,
                child: CustomPaint(
                  painter: _ScannerCornersPainter(
                    color: isCashIn ? AppColors.green : AppColors.white,
                  ),
                ),
              ),
            ),
          ),

          // Header (retour, titre, flash)
          SafeArea(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppDimens.screenPadding,
                    vertical: AppDimens.space12,
                  ),
                  child: Row(
                    children: [
                      _CircleIconButton(
                        icon: Icons.arrow_back,
                        onTap: () => Navigator.of(context).pop(),
                      ),
                      const Spacer(),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppDimens.space14,
                          vertical: AppDimens.space8,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.overlayDark,
                          borderRadius:
                              BorderRadius.circular(AppDimens.radiusPill),
                        ),
                        child: Text(
                          '$prefix.title'.tr(),
                          style: AppTextStyles.headerTitle,
                        ),
                      ),
                      const Spacer(),
                      _CircleIconButton(
                        icon: _isTorchOn
                            ? Icons.flash_on_rounded
                            : Icons.flash_off_rounded,
                        onTap: _toggleTorch,
                      ),
                    ],
                  ),
                ),
                const Spacer(),

                // Carte d'instruction en bas
                Padding(
                  padding: const EdgeInsets.all(AppDimens.pagePadding),
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(AppDimens.space20),
                    decoration: BoxDecoration(
                      color: AppColors.white,
                      borderRadius: BorderRadius.circular(AppDimens.radius20),
                    ),
                    child: _processing
                        ? Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const SizedBox(
                                width: AppDimens.loaderButton,
                                height: AppDimens.loaderButton,
                                child: CircularProgressIndicator(
                                  strokeWidth: AppDimens.strokeLoader,
                                  color: AppColors.primary,
                                ),
                              ),
                              const SizedBox(width: AppDimens.space12),
                              Text(
                                'scanner.decrypting'.tr(),
                                style: AppTextStyles.tileTitle.copyWith(
                                  color: AppColors.primary,
                                ),
                              ),
                            ],
                          )
                        : Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: AppDimens.avatar,
                                height: AppDimens.avatar,
                                decoration: BoxDecoration(
                                  color: isCashIn
                                      ? AppColors.cashInBg
                                      : AppColors.cashOutBg,
                                  shape: BoxShape.circle,
                                ),
                                child: Icon(
                                  Icons.qr_code_scanner_rounded,
                                  color: isCashIn
                                      ? AppColors.cashIn
                                      : AppColors.cashOut,
                                  size: AppDimens.icon24,
                                ),
                              ),
                              const SizedBox(height: AppDimens.space12),
                              Text(
                                'scanner.title'.tr(),
                                textAlign: TextAlign.center,
                                style: AppTextStyles.h3,
                              ),
                              const SizedBox(height: AppDimens.space4),
                              Text(
                                '$prefix.scan_subtitle'.tr(),
                                textAlign: TextAlign.center,
                                style: AppTextStyles.bodySmall,
                              ),
                              const SizedBox(height: AppDimens.space16),
                              AppPrimaryButton(
                                label: 'scanner.manual_phone_btn'.tr(),
                                icon: Icons.dialpad_rounded,
                                variant: AppButtonVariant.outline,
                                onPressed: _openManualPhone,
                              ),
                            ],
                          ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CircleIconButton extends StatelessWidget {
  const _CircleIconButton({required this.icon, required this.onTap});

  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.overlayDark,
      shape: const CircleBorder(),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: SizedBox(
          width: AppDimens.iconButton,
          height: AppDimens.iconButton,
          child: Icon(icon, color: AppColors.white, size: AppDimens.icon20),
        ),
      ),
    );
  }
}

class _ScannerCornersPainter extends CustomPainter {
  const _ScannerCornersPainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = AppDimens.scannerCornerStroke
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    const len = AppDimens.scannerCornerLength;
    const r = AppDimens.radius16;
    final w = size.width;
    final h = size.height;

    // Haut-gauche
    canvas.drawPath(
      Path()
        ..moveTo(0, len)
        ..lineTo(0, r)
        ..quadraticBezierTo(0, 0, r, 0)
        ..lineTo(len, 0),
      paint,
    );
    // Haut-droite
    canvas.drawPath(
      Path()
        ..moveTo(w - len, 0)
        ..lineTo(w - r, 0)
        ..quadraticBezierTo(w, 0, w, r)
        ..lineTo(w, len),
      paint,
    );
    // Bas-gauche
    canvas.drawPath(
      Path()
        ..moveTo(0, h - len)
        ..lineTo(0, h - r)
        ..quadraticBezierTo(0, h, r, h)
        ..lineTo(len, h),
      paint,
    );
    // Bas-droite
    canvas.drawPath(
      Path()
        ..moveTo(w - len, h)
        ..lineTo(w - r, h)
        ..quadraticBezierTo(w, h, w, h - r)
        ..lineTo(w, h - len),
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant _ScannerCornersPainter oldDelegate) =>
      oldDelegate.color != color;
}
