import 'package:flutter/material.dart';

import '../../theme/app_theme.dart';

class FeatureHeader extends StatelessWidget {
  final String title;
  final String subtitle;
  final String? actionLabel;
  final IconData? actionIcon;
  final VoidCallback? onActionPressed;
  final VoidCallback? onExportPressed;
  final bool showAction;
  final Widget? secondaryAction;

  const FeatureHeader({
    super.key,
    required this.title,
    required this.subtitle,
    this.actionLabel,
    this.actionIcon,
    this.onActionPressed,
    this.onExportPressed,
    this.showAction = true,
    this.secondaryAction,
  });

  @override
  Widget build(BuildContext context) {
    final typography = Theme.of(context).textTheme;
    final heading = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: typography.headlineMedium),
        const SizedBox(height: 4),
        Text(
          subtitle,
          style: typography.bodyMedium?.copyWith(color: AppTheme.textSecondary),
        ),
      ],
    );
    final actions = <Widget>[
      if (secondaryAction != null) secondaryAction!,
      if (showAction && onActionPressed != null && actionLabel != null)
        ElevatedButton.icon(
          onPressed: onActionPressed,
          icon: Icon(actionIcon, size: 18),
          label: Text(actionLabel!),
        ),
    ];

    if (actions.isEmpty) return heading;

    return LayoutBuilder(
      builder: (context, constraints) {
        final stacked = constraints.maxWidth < AppLayoutMetrics.stackedHeader;
        final actionGroup = Wrap(
          spacing: AppLayoutMetrics.actionGap,
          runSpacing: AppLayoutMetrics.actionGap,
          crossAxisAlignment: WrapCrossAlignment.center,
          alignment: stacked ? WrapAlignment.start : WrapAlignment.end,
          children: actions,
        );
        if (stacked || !constraints.hasBoundedWidth) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              heading,
              const SizedBox(height: AppLayoutMetrics.sectionGap),
              actionGroup,
            ],
          );
        }
        return Row(
          children: [
            Expanded(child: heading),
            const SizedBox(width: AppLayoutMetrics.sectionGap),
            Expanded(child: actionGroup),
          ],
        );
      },
    );
  }
}
