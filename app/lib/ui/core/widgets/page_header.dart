import 'package:flutter/material.dart';

import '../../../core/config/app_theme.dart';

class PageHeader extends StatelessWidget {
  const PageHeader({super.key, required this.title, required this.subtitle});

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: AppTextStyles.display()),
        const SizedBox(height: 4),
        Text(
          subtitle.toUpperCase(),
          style: AppTextStyles.label(color: AppColors.green),
        ),
      ],
    );
  }
}
