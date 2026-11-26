import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/router/route_names.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/date_format.dart';
import '../../../../core/widgets/bottom_action_bar.dart';
import '../../../activities/domain/entities/activity_entity.dart';
import '../../../activities/presentation/providers/activity_providers.dart';
import '../widgets/activity_status_badge.dart';
import '../widgets/proof_photo.dart';

class AgentActivityDetailScreen extends ConsumerWidget {
  const AgentActivityDetailScreen({required this.activityId, super.key});

  final String activityId;

  Future<void> _commencer(BuildContext context, WidgetRef ref) async {
    final ok = await ref
        .read(activityControllerProvider.notifier)
        .startActivity(activityId);
    if (ok && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Tâche commencée. Pensez à la valider une fois terminée.',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.listen<AsyncValue<void>>(activityControllerProvider, (previous, next) {
      if (next.hasError) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(next.error.toString()),
            backgroundColor: Theme.of(context).colorScheme.error,
          ),
        );
      }
    });

    final activityAsync = ref.watch(activityByIdProvider(activityId));
    final isSubmitting = ref.watch(activityControllerProvider).isLoading;

    return Scaffold(
      backgroundColor: AppColors.bgCanvas,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
              child: Row(
                children: [
                  IconButton(
                    onPressed: () => context.pop(),
                    icon: const Icon(
                      Icons.chevron_left,
                      color: AppColors.textPrimary,
                    ),
                    tooltip: 'Retour',
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(
                      minWidth: 44,
                      minHeight: 44,
                    ),
                  ),
                  const SizedBox(width: 4),
                  const Text(
                    "Détail de l'activité",
                    style: AppTextStyles.headingMd,
                  ),
                ],
              ),
            ),
            Expanded(
              child: activityAsync.when(
                data: (activity) => _DetailBody(activity: activity),
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (error, stack) => Center(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Text(
                      '$error',
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: AppColors.textDanger),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: activityAsync.maybeWhen(
        data: (activity) => activity.estClose
            ? null
            : SafeArea(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (activity.status == ActivityStatus.planifiee)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
                        child: SizedBox(
                          width: double.infinity,
                          child: OutlinedButton.icon(
                            onPressed: isSubmitting
                                ? null
                                : () => _commencer(context, ref),
                            icon: const Icon(Icons.play_arrow_rounded),
                            label: Text(
                              activity.dureeMinutes == null
                                  ? 'Commencer'
                                  : 'Commencer (${ActivityEntity.libelleDuree(activity.dureeMinutes!)})',
                            ),
                          ),
                        ),
                      ),
                    BottomActionBar(
                      label: 'Marquer comme réalisée',
                      isLoading: isSubmitting,
                      onPressed: () => context.push(
                        RouteNames.proofCapturePath(activity.id),
                      ),
                    ),
                  ],
                ),
              ),
        orElse: () => null,
      ),
    );
  }
}

class _DetailBody extends StatelessWidget {
  const _DetailBody({required this.activity});

  final ActivityEntity activity;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (activity.status == ActivityStatus.annulee)
            const _Bandeau(
              icon: Icons.block,
              texte:
                  'Cette activité a été annulée par le patron : rien à faire.',
              fond: AppColors.bgNeutralSubtle,
              couleur: AppColors.textSecondary,
            )
          else if (activity.estARefaire)
            _Bandeau(
              icon: Icons.replay,
              texte:
                  'À refaire — le patron a refusé la preuve précédente.\nMotif : ${activity.motifRefus}',
              fond: AppColors.bgWarningSubtle,
              couleur: AppColors.textWarning,
            )
          else if (activity.estEnRetard)
            _Bandeau(
              icon: Icons.warning_amber_rounded,
              texte:
                  'En retard de ${_duree(DateTime.now().difference(activity.heurePrevue))}',
              fond: AppColors.bgDangerSubtle,
              couleur: AppColors.textDanger,
            ),
          if (activity.enAttenteEnvoi)
            const _Bandeau(
              icon: Icons.cloud_upload_outlined,
              texte: "Preuve enregistrée sur le téléphone : elle sera envoyée automatiquement au retour du réseau.",
              fond: AppColors.bgInfoSubtle,
              couleur: AppColors.textInfo,
            ),
          if (activity.dureeMinutes != null &&
              activity.status == ActivityStatus.enCours &&
              activity.limiteLe != null)
            _Minuteur(limite: activity.limiteLe!),
          Text(activity.titre, style: AppTextStyles.headingLg),
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              ActivityStatusBadge(activity: activity),
              if (activity.photoPreuveObligatoire && !activity.estClose)
                const InfoChip(
                  icon: Icons.camera_alt_outlined,
                  label: 'Photo obligatoire',
                  color: AppColors.textInfo,
                  background: AppColors.bgInfoSubtle,
                ),
              if (activity.preuveAVerifier)
                const InfoChip(
                  icon: Icons.hourglass_top,
                  label: 'En attente de validation du patron',
                  color: AppColors.textWarning,
                  background: AppColors.bgWarningSubtle,
                ),
              if (activity.preuveValideeLe != null)
                const InfoChip(
                  icon: Icons.done_all,
                  label: 'Preuve validée',
                  color: AppColors.textSuccess,
                  background: AppColors.bgSuccessSubtle,
                ),
            ],
          ),
          const SizedBox(height: 20),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: BoxDecoration(
              color: AppColors.bgPrimarySubtle,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('INSTRUCTIONS', style: AppTextStyles.labelSm),
                const SizedBox(height: 6),
                Text(
                  activity.instructions.isEmpty ? '—' : activity.instructions,
                  style: AppTextStyles.bodyMd,
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          DecoratedBox(
            decoration: BoxDecoration(
              color: AppColors.bgSurface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.borderDefault),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Column(
                children: [
                  _InfoRow(
                    icon: Icons.place_outlined,
                    label: 'Cycle / Emplacement',
                    value: activity.lieu.isEmpty ? '—' : activity.lieu,
                  ),
                  const Divider(height: 1, color: AppColors.borderDefault),
                  _InfoRow(
                    icon: Icons.schedule_outlined,
                    label: 'Heure prévue',
                    value: DateFr.quandEtHeure(activity.heurePrevue),
                  ),
                  if (activity.dureeMinutes != null) ...[
                    const Divider(height: 1, color: AppColors.borderDefault),
                    _InfoRow(
                      icon: Icons.timer_outlined,
                      label: 'Temps accordé',
                      value: ActivityEntity.libelleDuree(activity.dureeMinutes!),
                    ),
                  ],
                  if (activity.dateRealisation != null) ...[
                    const Divider(height: 1, color: AppColors.borderDefault),
                    _InfoRow(
                      icon: Icons.check_circle_outline,
                      label: 'Réalisée',
                      value: DateFr.quandEtHeure(activity.dateRealisation!),
                    ),
                  ],
                ],
              ),
            ),
          ),
          if (activity.preuvePhotoUrl != null ||
              activity.commentaireAgent != null) ...[
            const SizedBox(height: 20),
            Text("Preuve d'exécution", style: AppTextStyles.headingMd),
            const SizedBox(height: 10),
            if (activity.preuvePhotoUrl != null)
              ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: ProofPhoto(url: activity.preuvePhotoUrl!),
              ),
            if (activity.commentaireAgent != null) ...[
              const SizedBox(height: 12),
              DecoratedBox(
                decoration: BoxDecoration(
                  color: AppColors.bgSurface,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AppColors.borderDefault),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  child: Text(
                    activity.commentaireAgent!,
                    style: AppTextStyles.bodyMd,
                  ),
                ),
              ),
            ],
          ],
        ],
      ),
    );
  }

  static String _duree(Duration d) {
    if (d.inMinutes < 60) return '${d.inMinutes} min';
    if (d.inHours < 24) {
      return '${d.inHours} h ${(d.inMinutes % 60).toString().padLeft(2, '0')}';
    }
    return '${d.inDays} j';
  }
}

/// Compte à rebours : vert, orange à moins de 5 minutes, rouge une fois le temps dépassé.
class _Minuteur extends StatefulWidget {
  const _Minuteur({required this.limite});

  final DateTime limite;

  @override
  State<_Minuteur> createState() => _MinuteurState();
}

class _MinuteurState extends State<_Minuteur> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  static String _texte(int secondes) {
    final s = secondes.abs();
    final h = s ~/ 3600;
    final m = (s % 3600) ~/ 60;
    final r = s % 60;
    String deux(int n) => n.toString().padLeft(2, '0');
    return '${secondes < 0 ? '+' : ''}${h > 0 ? '$h:' : ''}${deux(m)}:${deux(r)}';
  }

  @override
  Widget build(BuildContext context) {
    final reste = widget.limite.difference(DateTime.now()).inSeconds;
    final depasse = reste < 0;
    final bientot = !depasse && reste <= 300;
    final couleur = depasse
        ? AppColors.textDanger
        : bientot
        ? AppColors.textWarning
        : AppColors.textSuccess;
    final fond = depasse
        ? AppColors.bgDangerSubtle
        : bientot
        ? AppColors.bgWarningSubtle
        : AppColors.bgSuccessSubtle;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: fond,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          Text(
            depasse ? 'Temps dépassé' : 'Temps restant',
            style: TextStyle(
              fontFamily: AppTextStyles.fontFamily,
              fontSize: 13,
              color: couleur,
            ),
          ),
          Text(
            _texte(reste),
            style: TextStyle(
              fontFamily: AppTextStyles.fontFamily,
              fontSize: 40,
              fontWeight: FontWeight.w700,
              color: couleur,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}

class _Bandeau extends StatelessWidget {
  const _Bandeau({
    required this.icon,
    required this.texte,
    required this.fond,
    required this.couleur,
  });

  final IconData icon;
  final String texte;
  final Color fond;
  final Color couleur;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: fond,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: couleur),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              texte,
              style: AppTextStyles.bodyMdMedium.copyWith(color: couleur),
            ),
          ),
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        children: [
          Container(
            width: 32,
            height: 32,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: AppColors.bgSurface,
              shape: BoxShape.circle,
              border: Border.all(color: AppColors.borderDefault),
            ),
            child: Icon(icon, size: 16, color: AppColors.textSecondary),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: AppTextStyles.bodySm),
                Text(value, style: AppTextStyles.bodyMdMedium),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
