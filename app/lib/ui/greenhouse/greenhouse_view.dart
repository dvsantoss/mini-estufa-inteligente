import 'package:flutter/material.dart';

import '../../core/config/app_theme.dart';

class GreenhouseView extends StatelessWidget {
  const GreenhouseView({super.key});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(22, 8, 22, 24),
        children: [
          Text('estufa', style: AppTextStyles.logo()),
          const SizedBox(height: 4),
          Padding(
            padding: const EdgeInsets.only(left: 4),
            child: Text(
              'DIÁRIO DE CULTIVO',
              style: AppTextStyles.label(color: AppColors.green),
            ),
          ),
        ],
      ),
    );
  }
}
