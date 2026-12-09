import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimens.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/app_primary_button.dart';
import '../../../../core/widgets/app_snackbar.dart';
import '../../domain/bloc/agent_home_bloc.dart';
import '../../domain/bloc/agent_profile_bloc.dart';

/// Page Informations personnelles (`GET/PUT /auth/users/me` + `GET /agents/me`).
class PersonalInfoPage extends StatefulWidget {
  const PersonalInfoPage({super.key});

  @override
  State<PersonalInfoPage> createState() => _PersonalInfoPageState();
}

class _PersonalInfoPageState extends State<PersonalInfoPage> {
  late final TextEditingController _firstNameCtrl;
  late final TextEditingController _lastNameCtrl;
  late final TextEditingController _emailCtrl;
  late final TextEditingController _dobCtrl;
  late final TextEditingController _addressCtrl;
  late final TextEditingController _countryCtrl;
  String? _gender;

  static const String _genderMale = 'M';
  static const String _genderFemale = 'F';
  static const String _defaultCountry = 'SN';

  @override
  void initState() {
    super.initState();
    final user = context.read<AgentHomeBloc>().state.user;
    _firstNameCtrl = TextEditingController(text: user?.firstName ?? '');
    _lastNameCtrl = TextEditingController(text: user?.lastName ?? '');
    _emailCtrl = TextEditingController(text: user?.email ?? '');
    _dobCtrl = TextEditingController(
      text: Formatters.toIsoDate(user?.dateOfBirth) ?? user?.dateOfBirth ?? '',
    );
    _addressCtrl = TextEditingController(text: user?.address ?? '');
    _countryCtrl = TextEditingController(
      text: (user?.country != null && user!.country!.isNotEmpty)
          ? user.country!
          : _defaultCountry,
    );
    final rawGender = user?.gender?.trim().toUpperCase();
    if (rawGender == _genderMale || rawGender == _genderFemale) {
      _gender = rawGender;
    }
  }

  @override
  void dispose() {
    _firstNameCtrl.dispose();
    _lastNameCtrl.dispose();
    _emailCtrl.dispose();
    _dobCtrl.dispose();
    _addressCtrl.dispose();
    _countryCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickDob() async {
    final now = DateTime.now();
    final iso = Formatters.toIsoDate(_dobCtrl.text);
    final initial = (iso != null ? DateTime.tryParse(iso) : null) ??
        DateTime(now.year - 25, now.month, now.day);
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(1920),
      lastDate: DateTime(now.year - 16, now.month, now.day),
    );
    if (picked != null && mounted) {
      setState(() => _dobCtrl.text = Formatters.apiDate(picked));
    }
  }

  void _save() {
    if (_firstNameCtrl.text.trim().isEmpty ||
        _lastNameCtrl.text.trim().isEmpty) {
      AppSnackbar.show(
        context,
        'errors.bad_request'.tr(),
        type: SnackType.error,
      );
      return;
    }
    context.read<AgentProfileBloc>().add(
          AgentPersonalInfoSaved(
            firstName: _firstNameCtrl.text.trim(),
            lastName: _lastNameCtrl.text.trim(),
            email: _emailCtrl.text.trim(),
            gender: _gender,
            dateOfBirth: _dobCtrl.text.trim(),
            address: _addressCtrl.text.trim(),
            country: _countryCtrl.text.trim(),
            preferredLanguage: context.locale.languageCode,
          ),
        );
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<AgentProfileBloc, AgentProfileState>(
      listenWhen: (prev, curr) => prev.status != curr.status,
      listener: (context, state) {
        if (state.status == AgentProfileStatus.success &&
            state.successMessageKey != null) {
          final homeBloc = context.read<AgentHomeBloc>();
          if (state.updatedUser != null) {
            homeBloc.add(AgentHomeUserUpdated(state.updatedUser!));
          }
          homeBloc.add(const AgentHomeLoaded(silent: true));
          AppSnackbar.show(
            context,
            state.successMessageKey!.tr(),
            type: SnackType.success,
          );
        } else if (state.status == AgentProfileStatus.failure &&
            state.error != null) {
          AppSnackbar.error(context, state.error!);
        }
      },
      builder: (context, profileState) {
        final homeState = context.watch<AgentHomeBloc>().state;
        final agent = homeState.agentProfile;
        final user = homeState.user;
        final isVerified = homeState.isVerified;

        return Scaffold(
          backgroundColor: AppColors.background,
          appBar: AppBar(title: Text('profile.personal_info_section'.tr())),
          body: SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(AppDimens.screenPadding),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // ── Informations modifiables (PUT /auth/users/me) ──────
                  Text(
                    'profile.edit_info_title'.tr(),
                    style: AppTextStyles.sectionTitle,
                  ),
                  const SizedBox(height: AppDimens.space12),
                  Container(
                    padding: const EdgeInsets.all(AppDimens.space16),
                    decoration: BoxDecoration(
                      color: AppColors.white,
                      borderRadius: BorderRadius.circular(AppDimens.radius16),
                      border: Border.all(
                        color: AppColors.dividerLight,
                        width: AppDimens.borderThin,
                      ),
                    ),
                    child: Column(
                      children: [
                        _EditField(
                          controller: _firstNameCtrl,
                          label: 'profile.field_first_name'.tr(),
                          icon: Icons.person_outline_rounded,
                        ),
                        const SizedBox(height: AppDimens.space14),
                        _EditField(
                          controller: _lastNameCtrl,
                          label: 'profile.field_last_name'.tr(),
                          icon: Icons.badge_outlined,
                        ),
                        const SizedBox(height: AppDimens.space14),
                        _EditField(
                          controller: _emailCtrl,
                          label: 'profile.field_email'.tr(),
                          icon: Icons.email_outlined,
                          keyboardType: TextInputType.emailAddress,
                        ),
                        const SizedBox(height: AppDimens.space14),
                        DropdownButtonFormField<String>(
                          initialValue: _gender,
                          decoration: InputDecoration(
                            labelText: 'profile.field_gender'.tr(),
                            labelStyle: AppTextStyles.bodySmall,
                            prefixIcon: const Icon(
                              Icons.wc_outlined,
                              color: AppColors.textHint,
                              size: AppDimens.icon20,
                            ),
                            filled: true,
                            fillColor: AppColors.cardLight,
                            border: OutlineInputBorder(
                              borderRadius:
                                  BorderRadius.circular(AppDimens.radius12),
                              borderSide:
                                  const BorderSide(color: AppColors.pinBorder),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius:
                                  BorderRadius.circular(AppDimens.radius12),
                              borderSide: const BorderSide(
                                color: AppColors.dividerLight,
                              ),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius:
                                  BorderRadius.circular(AppDimens.radius12),
                              borderSide:
                                  const BorderSide(color: AppColors.primary),
                            ),
                          ),
                          dropdownColor: AppColors.white,
                          style: AppTextStyles.body,
                          items: [
                            DropdownMenuItem(
                              value: _genderMale,
                              child: Text('profile.gender_male'.tr()),
                            ),
                            DropdownMenuItem(
                              value: _genderFemale,
                              child: Text('profile.gender_female'.tr()),
                            ),
                          ],
                          onChanged: (val) => setState(() => _gender = val),
                        ),
                        const SizedBox(height: AppDimens.space14),
                        _EditField(
                          controller: _dobCtrl,
                          label: 'profile.field_dob'.tr(),
                          icon: Icons.cake_outlined,
                          readOnly: true,
                          onTap: _pickDob,
                        ),
                        const SizedBox(height: AppDimens.space14),
                        _EditField(
                          controller: _addressCtrl,
                          label: 'profile.field_address'.tr(),
                          icon: Icons.location_on_outlined,
                        ),
                        const SizedBox(height: AppDimens.space14),
                        _EditField(
                          controller: _countryCtrl,
                          label: 'profile.field_country'.tr(),
                          icon: Icons.flag_outlined,
                        ),
                        const SizedBox(height: AppDimens.space20),
                        AppPrimaryButton(
                          label: 'common.save'.tr(),
                          isLoading: profileState.isBusy,
                          onPressed: _save,
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: AppDimens.space24),

                  // ── Informations Agent & KYC (lecture seule) ───────────
                  Text(
                    'profile.agent_info_section'.tr(),
                    style: AppTextStyles.sectionTitle,
                  ),
                  const SizedBox(height: AppDimens.space12),
                  Container(
                    padding: const EdgeInsets.all(AppDimens.space16),
                    decoration: BoxDecoration(
                      color: AppColors.white,
                      borderRadius: BorderRadius.circular(AppDimens.radius16),
                      border: Border.all(
                        color: AppColors.dividerLight,
                        width: AppDimens.borderThin,
                      ),
                    ),
                    child: Column(
                      children: [
                        _ReadOnlyRow(
                          label: 'profile.field_phone'.tr(),
                          value: homeState.displayPhone.isNotEmpty
                              ? homeState.displayPhone
                              : 'profile.not_provided'.tr(),
                        ),
                        if (agent != null) ...[
                          const Divider(
                            height: AppDimens.space20,
                            color: AppColors.divider,
                          ),
                          _ReadOnlyRow(
                            label: 'profile.field_agent_code'.tr(),
                            value: agent.agentCode,
                          ),
                          const Divider(
                            height: AppDimens.space20,
                            color: AppColors.divider,
                          ),
                          _ReadOnlyRow(
                            label: 'profile.field_commercial_name'.tr(),
                            value: agent.commercialName.isNotEmpty
                                ? agent.commercialName
                                : 'profile.not_provided'.tr(),
                          ),
                          const Divider(
                            height: AppDimens.space20,
                            color: AppColors.divider,
                          ),
                          _ReadOnlyRow(
                            label: 'profile.field_commission_rate'.tr(),
                            value: agent.formattedCommissionRate,
                          ),
                        ],
                        const Divider(
                          height: AppDimens.space20,
                          color: AppColors.divider,
                        ),
                        _ReadOnlyRow(
                          label: 'profile.field_kyc_status'.tr(),
                          value: isVerified
                              ? 'profile.verified'.tr()
                              : 'profile.unverified'.tr(),
                          valueColor: isVerified
                              ? AppColors.greenDark
                              : AppColors.textMuted,
                        ),
                        if (user?.kycLevel != null &&
                            user!.kycLevel!.isNotEmpty) ...[
                          const Divider(
                            height: AppDimens.space20,
                            color: AppColors.divider,
                          ),
                          _ReadOnlyRow(
                            label: 'profile.field_kyc_level'.tr(),
                            value: user.kycLevel!,
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _EditField extends StatelessWidget {
  const _EditField({
    required this.controller,
    required this.label,
    required this.icon,
    this.keyboardType = TextInputType.text,
    this.readOnly = false,
    this.onTap,
  });

  final TextEditingController controller;
  final String label;
  final IconData icon;
  final TextInputType keyboardType;
  final bool readOnly;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      keyboardType: keyboardType,
      readOnly: readOnly,
      onTap: onTap,
      style: AppTextStyles.body,
      decoration: InputDecoration(
        labelText: label,
        labelStyle: AppTextStyles.bodySmall,
        prefixIcon: Icon(icon, color: AppColors.textHint, size: AppDimens.icon20),
        filled: true,
        fillColor: AppColors.cardLight,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppDimens.radius12),
          borderSide: const BorderSide(color: AppColors.pinBorder),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppDimens.radius12),
          borderSide: const BorderSide(color: AppColors.dividerLight),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppDimens.radius12),
          borderSide: const BorderSide(color: AppColors.primary),
        ),
      ),
    );
  }
}

class _ReadOnlyRow extends StatelessWidget {
  const _ReadOnlyRow({
    required this.label,
    required this.value,
    this.valueColor,
  });

  final String label;
  final String value;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          textAlign: TextAlign.left,
          style: AppTextStyles.bodySmall.copyWith(color: AppColors.textMuted),
        ),
        const SizedBox(width: AppDimens.space16),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.right,
            style: AppTextStyles.tileTitle.copyWith(
              color: valueColor ?? AppColors.textPrimary,
            ),
          ),
        ),
      ],
    );
  }
}
