import 'package:flutter/material.dart';

import '../config/app_config.dart';
import '../theme/app_colors.dart';
import '../theme/app_dimens.dart';

class PinDots extends StatelessWidget {
  const PinDots({
    super.key,
    required this.filledCount,
    this.total = AppConfig.pinLength,
  });

  final int filledCount;
  final int total;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(total, (i) {
        return AnimatedContainer(
          duration: AppConfig.switcherDuration,
          margin: const EdgeInsets.symmetric(horizontal: AppDimens.pinDotGap),
          width: AppDimens.pinDot,
          height: AppDimens.pinDot,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: i < filledCount ? AppColors.pinDotFilled : AppColors.pinDotEmpty,
          ),
        );
      }),
    );
  }
}
