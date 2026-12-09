import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';

import '../../../../core/constants/app_assets.dart';
import '../../../../core/routing/app_routes.dart';
import '../../../../core/storage/session_storage.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimens.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/app_snackbar.dart';
import '../../../auth/data/models/user_profile_model.dart';
import '../../domain/bloc/kyc_bloc.dart';
import 'kyc_success_page.dart';

/// Page récapitulative et soumission KYC (OCR MLKit + 3 cartes validées,
/// design identique à Crone Marchand).
class KycVerificationPage extends StatefulWidget {
  const KycVerificationPage({
    super.key,
    required this.rectoPath,
    required this.versoPath,
    required this.selfiePath,
    this.user,
  });

  final String rectoPath;
  final String versoPath;
  final String selfiePath;
  final UserProfileModel? user;

  @override
  State<KycVerificationPage> createState() => _KycVerificationPageState();
}

class _KycVerificationPageState extends State<KycVerificationPage> {
  static const int _totalSteps = 3;
  static const double _backBtnSize = 36;
  static const double _stepHeight = 6;

  String _firstName = '';
  String _lastName = '';
  String _dateOfBirth = '';
  String _documentNumber = '';
  bool _extracting = true;

  @override
  void initState() {
    super.initState();
    _extractFromRecto();
  }

  Future<void> _extractFromRecto() async {
    String firstName = widget.user?.firstName ?? '';
    String lastName = widget.user?.lastName ?? '';
    String dateOfBirth =
        Formatters.toIsoDate(widget.user?.dateOfBirth) ?? '';
    String documentNumber = '';

    try {
      final inputImage = InputImage.fromFilePath(widget.rectoPath);
      final recognizer = TextRecognizer(script: TextRecognitionScript.latin);
      final result = await recognizer.processImage(inputImage);
      await recognizer.close();

      final blocks = result.blocks;
      for (var i = 0; i < blocks.length; i++) {
        final blockText = blocks[i].text.trim();
        final normalized = _normalize(blockText);
        final lines = blocks[i].lines;

        if (normalized.contains('prenoms') || normalized.contains('prenom')) {
          final parsed = lines.length >= 2
              ? lines[1].text.trim()
              : (i + 1 < blocks.length ? blocks[i + 1].text.trim() : '');
          if (parsed.isNotEmpty) firstName = parsed;
        }
        if (normalized == 'nom' && i + 1 < blocks.length) {
          final parsed = blocks[i + 1].text.trim();
          if (parsed.isNotEmpty) lastName = parsed;
        }
        if (normalized.contains('date de naissance')) {
          final parsed = lines.length >= 2
              ? lines[1].text.trim()
              : (i + 1 < blocks.length ? blocks[i + 1].text.trim() : '');
          final iso = Formatters.toIsoDate(parsed);
          if (iso != null) dateOfBirth = iso;
        }
        if (documentNumber.isEmpty) {
          final match = RegExp(r'\b\d{7,15}\b').firstMatch(blockText);
          if (match != null) documentNumber = match.group(0)!;
        }
      }
    } catch (_) {}

    if (mounted) {
      setState(() {
        _firstName = firstName;
        _lastName = lastName;
        _dateOfBirth = dateOfBirth;
        _documentNumber = documentNumber;
        _extracting = false;
      });
    }
  }

  String _normalize(String s) {
    return s
        .toLowerCase()
        .replaceAll(RegExp(r'[àáâãäå]'), 'a')
        .replaceAll(RegExp(r'[èéêë]'), 'e')
        .replaceAll(RegExp(r'[ìíîï]'), 'i')
        .replaceAll(RegExp(r'[òóôõö]'), 'o')
        .replaceAll(RegExp(r'[ùúûü]'), 'u')
        .trim();
  }

  Future<void> _submit(BuildContext context) async {
    final userId =
        widget.user?.id ?? await context.read<SessionStorage>().getUserId() ?? '';
    if (!context.mounted) return;
    context.read<KycBloc>().add(
          KycSubmitted(
            externalUserId: userId,
            firstName: _firstName,
            lastName: _lastName,
            dateOfBirth: _dateOfBirth,
            documentNumber: _documentNumber,
            rectoPath: widget.rectoPath,
            versoPath: widget.versoPath,
            selfiePath: widget.selfiePath,
          ),
        );
  }

  @override
  Widget build(BuildContext context) {
    final topPadding = MediaQuery.of(context).padding.top;
    final bottomPadding = MediaQuery.of(context).viewPadding.bottom;

    return BlocConsumer<KycBloc, KycState>(
      listenWhen: (prev, curr) => prev.status != curr.status,
      listener: (context, state) {
        if (state.status == KycFlowStatus.success) {
          Navigator.of(context).pushReplacement(
            AppRoutes.slide(const KycSuccessPage()),
          );
        } else if (state.status == KycFlowStatus.failure &&
            state.error != null) {
          AppSnackbar.error(context, state.error!);
        }
      },
      builder: (context, state) {
        return Scaffold(
          backgroundColor: AppColors.background,
          body: Column(
            children: [
              _buildHeader(context, topPadding),
              Expanded(
                child: _extracting
                    ? const Center(
                        child: CircularProgressIndicator(
                          color: AppColors.primary,
                        ),
                      )
                    : SingleChildScrollView(
                        padding: const EdgeInsets.fromLTRB(
                          AppDimens.space16,
                          AppDimens.space24,
                          AppDimens.space16,
                          AppDimens.space16,
                        ),
                        child: Column(
                          children: [
                            _DocCheckCard(
                              title: 'kyc.recto_label'.tr(),
                              subtitle: 'kyc.doc_subtitle'.tr(),
                            ),
                            const SizedBox(height: AppDimens.space12),
                            _DocCheckCard(
                              title: 'kyc.verso_label'.tr(),
                              subtitle: 'kyc.doc_subtitle'.tr(),
                            ),
                            const SizedBox(height: AppDimens.space12),
                            _DocCheckCard(
                              title: 'kyc.selfie_label'.tr(),
                              subtitle: 'kyc.doc_subtitle'.tr(),
                            ),
                            const SizedBox(height: AppDimens.space12),
                            RichText(
                              textAlign: TextAlign.center,
                              text: TextSpan(
                                children: [
                                  const TextSpan(
                                    text: '* ',
                                    style: TextStyle(
                                      color: AppColors.danger,
                                      fontSize: AppDimens.font12,
                                    ),
                                  ),
                                  TextSpan(
                                    text: 'kyc.required_docs'.tr(),
                                    style: AppTextStyles.caption.copyWith(
                                      color: AppColors.textHint,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
              ),
              Padding(
                padding: EdgeInsets.fromLTRB(
                  AppDimens.space16,
                  AppDimens.space8,
                  AppDimens.space16,
                  bottomPadding + AppDimens.space16,
                ),
                child: SizedBox(
                  width: double.infinity,
                  height: AppDimens.buttonHeight,
                  child: ElevatedButton(
                    onPressed: (state.isSubmitting || _extracting)
                        ? null
                        : () => _submit(context),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.green,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius:
                            BorderRadius.circular(AppDimens.radius12),
                      ),
                    ),
                    child: state.isSubmitting
                        ? const SizedBox(
                            width: AppDimens.loaderButton,
                            height: AppDimens.loaderButton,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: AppColors.primary,
                            ),
                          )
                        : Text(
                            'kyc.submit'.tr(),
                            style: AppTextStyles.button.copyWith(
                              color: AppColors.primary,
                            ),
                          ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildHeader(BuildContext context, double topPadding) {
    return Container(
      width: double.infinity,
      color: AppColors.primary,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned(
            right: 0,
            top: 0,
            child: Image.asset(AppAssets.intersect, fit: BoxFit.contain),
          ),
          Padding(
            padding: EdgeInsets.only(
              top: topPadding + AppDimens.space12,
              left: AppDimens.space16,
              right: AppDimens.space16,
              bottom: AppDimens.space20,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    GestureDetector(
                      onTap: () => Navigator.of(context).pop(),
                      child: Container(
                        width: _backBtnSize,
                        height: _backBtnSize,
                        decoration: BoxDecoration(
                          color: AppColors.whiteBg10,
                          borderRadius:
                              BorderRadius.circular(AppDimens.radius10),
                        ),
                        child: const Icon(
                          Icons.arrow_back,
                          color: AppColors.white,
                          size: AppDimens.icon20,
                        ),
                      ),
                    ),
                    const SizedBox(width: AppDimens.space12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'kyc.upload_title'.tr(),
                            style: AppTextStyles.tileTitle.copyWith(
                              color: AppColors.white,
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Text(
                            'kyc.upload_subtitle'.tr(),
                            style: AppTextStyles.caption.copyWith(
                              color: AppColors.grey,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppDimens.space16),
                Row(
                  children: List.generate(_totalSteps, (i) {
                    return Expanded(
                      child: Padding(
                        padding: EdgeInsets.only(
                          right: i < _totalSteps - 1 ? AppDimens.space8 : 0,
                        ),
                        child: Container(
                          height: _stepHeight,
                          decoration: BoxDecoration(
                            color: AppColors.green,
                            borderRadius:
                                BorderRadius.circular(AppDimens.radiusFull),
                          ),
                        ),
                      ),
                    );
                  }),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _DocCheckCard extends StatelessWidget {
  const _DocCheckCard({required this.title, required this.subtitle});

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppDimens.space16,
        vertical: AppDimens.space14,
      ),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(AppDimens.radius12),
        border: Border.all(
          color: AppColors.dividerLight,
          width: AppDimens.borderThin,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: AppDimens.iconButton,
            height: AppDimens.iconButton,
            decoration: BoxDecoration(
              color: AppColors.green,
              borderRadius: BorderRadius.circular(AppDimens.radius10),
            ),
            child: const Icon(
              Icons.check,
              color: AppColors.primary,
              size: AppDimens.icon22,
            ),
          ),
          const SizedBox(width: AppDimens.space14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      title,
                      style: AppTextStyles.tileTitle.copyWith(
                        color: AppColors.primary,
                      ),
                    ),
                    const Text(
                      ' *',
                      style: TextStyle(
                        color: AppColors.danger,
                        fontSize: AppDimens.font14,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppDimens.space2),
                Text(
                  subtitle,
                  style: AppTextStyles.caption.copyWith(
                    color: AppColors.greyMedium,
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
