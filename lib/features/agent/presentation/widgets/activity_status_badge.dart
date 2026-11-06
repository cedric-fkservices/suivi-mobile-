import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../activities/domain/entities/activity_entity.dart';

class ActivityStatusBadge extends StatelessWidget {
  const ActivityStatusBadge({required this.activity, super.key});

  final ActivityEntity activity;

  (String, Color, Color) get _style {
    if (activity.enAttenteEnvoi) {
      return ("En attente d'envoi", AppColors.bgInfoSubtle, AppColors.textInfo);
    }
    if (activity.status == ActivityStatus.annulee) {
      return ('Annulée', AppColors.bgNeutralSubtle, AppColors.textSecondary);
    }
    if (activity.estEnRetard) {
      return ('En retard', AppColors.bgDangerSubtle, AppColors.textDanger);
    }
    if (activity.estARefaire) {
      return ('À refaire', AppColors.bgWarningSubtle, AppColors.textWarning);
    }
    switch (activity.status) {
      case ActivityStatus.enCours:
        return ('En cours', AppColors.bgWarningSubtle, AppColors.textWarning);
      case ActivityStatus.realisee:
        return ('Réalisée', AppColors.bgSuccessSubtle, AppColors.textSuccess);
      case ActivityStatus.planifiee:
      case ActivityStatus.annulee:
        return (
          'Planifiée',
          AppColors.bgNeutralSubtle,
          AppColors.textSecondary,
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final (label, bg, fg) = _style;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(color: fg, shape: BoxShape.circle),
          ),
          const SizedBox(width: 4),
          Text(
            label,
            style: AppTextStyles.labelSm.copyWith(color: fg, letterSpacing: 0),
          ),
        ],
      ),
    );
  }
}

class InfoChip extends StatelessWidget {
  const InfoChip({
    required this.icon,
    required this.label,
    this.color = AppColors.textSecondary,
    this.background = AppColors.bgNeutralSubtle,
    super.key,
  });

  final IconData icon;
  final String label;
  final Color color;
  final Color background;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: color),
          const SizedBox(width: 4),
          Text(
            label,
            style: AppTextStyles.labelSm.copyWith(
              color: color,
              letterSpacing: 0,
            ),
          ),
        ],
      ),
    );
  }
}
