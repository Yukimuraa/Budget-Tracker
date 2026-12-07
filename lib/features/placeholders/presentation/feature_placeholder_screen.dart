import 'package:flutter/material.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/app_state_views.dart';

class FeaturePlaceholderScreen extends StatelessWidget {
  const FeaturePlaceholderScreen({
    super.key,
    required this.title,
    required this.subtitle,
    required this.icon,
  });

  final String title;
  final String subtitle;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: SafeArea(
        child: Padding(
          padding: AppSpacing.pagePadding,
          child: Center(
            child: AppEmptyState(
              icon: icon,
              title: '$title — Planned in Steps 5–6',
              message: subtitle,
            ),
          ),
        ),
      ),
    );
  }
}
