import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/widgets/required_label.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/date_format.dart';
import '../../../agent/presentation/widgets/activity_status_badge.dart';
import '../../../agent/presentation/widgets/proof_photo.dart';
import '../../domain/entities/activity_entity.dart';
import '../providers/activity_providers.dart';
import '../widgets/edit_activity_sheet.dart';
import '../widgets/resultat_activite_card.dart';

class ActivityDetailScreen extends ConsumerWidget {
  const ActivityDetailScreen({required this.activityId, super.key});

  final String activityId;

  void _snack(BuildContext context, String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: AppColors.textSuccess),
    );
  }

  Future<bool> _confirmer(
    BuildContext context, {
    required String titre,
    required String message,
    required String action,
    bool danger = false,
  }) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(titre),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Retour'),
          ),
          TextButton(
            style: danger
                ? TextButton.styleFrom(foregroundColor: AppColors.textDanger)
                : null,
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(action),
          ),
        ],
      ),
    );
    return ok == true;
  }

  Future<void> _supprimer(
    BuildContext context,
    WidgetRef ref,
    ActivityEntity activity,
  ) async {
    final templates = ref.read(activityTemplatesStreamProvider).value;
    final template = templates
        ?.where((t) => t.id == activity.activityTemplateId)
        .firstOrNull;
    final recreee =
        activity.activityTemplateId != null &&
        activity.heurePrevue.isAfter(DateTime.now()) &&
        (templates == null ||
            (template != null && template.actif && !template.estTerminee));
    final ok = await _confirmer(
      context,
      titre: "Supprimer l'activité",
      message: recreee
          ? "Cette activité fait partie d'une répétition active : elle sera "
                'recréée dans l\'heure. Pour sauter ce jour, utilisez plutôt '
                '« Annuler l\'activité ». Supprimer quand même ?'
          : 'Supprimer définitivement cette activité ? Cette action est irréversible.',
      action: 'Supprimer',
      danger: true,
    );
    if (!ok || !context.mounted) return;

    final success = await ref
        .read(activityControllerProvider.notifier)
        .deleteActivity(activityId);
    if (success && context.mounted) {
      _snack(context, 'Activité supprimée.');
      Navigator.of(context).pop();
    }
  }

  Future<void> _annuler(BuildContext context, WidgetRef ref) async {
    final ok = await _confirmer(
      context,
      titre: "Annuler l'activité",
      message: "L'agent n'aura plus à la faire, et elle ne comptera plus dans les retards.",
      action: "Annuler l'activité",
    );
    if (!ok || !context.mounted) return;
    if (await ref
            .read(activityControllerProvider.notifier)
            .cancelActivity(activityId) &&
        context.mounted) {
      _snack(context, 'Activité annulée.');
    }
  }

  Future<void> _retablir(BuildContext context, WidgetRef ref) async {
    if (await ref
            .read(activityControllerProvider.notifier)
            .restoreActivity(activityId) &&
        context.mounted) {
      _snack(context, 'Activité rétablie.');
    }
  }

  Future<void> _modifier(BuildContext context, ActivityEntity activity) async {
    final modifiee = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => EditActivitySheet(activity: activity),
    );
    if (modifiee == true && context.mounted) {
      _snack(context, 'Activité modifiée.');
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
    final activity = activityAsync.value;

    return Scaffold(
      backgroundColor: AppColors.bgCanvas,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 8, 16),
              child: Row(
                children: [
                  IconButton(
                    onPressed: () => Navigator.of(context).maybePop(),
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
                  const Expanded(
                    child: Text(
                      "Détail de l'activité",
                      style: TextStyle(
                        fontFamily: AppTextStyles.fontFamily,
                        fontSize: 17,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                  if (activity != null)
                    PopupMenuButton<String>(
                      tooltip: 'Actions',
                      onSelected: (action) => switch (action) {
                        'modifier' => _modifier(context, activity),
                        'annuler' => _annuler(context, ref),
                        'retablir' => _retablir(context, ref),
                        _ => _supprimer(context, ref, activity),
                      },
                      itemBuilder: (_) => [
                        if (activity.status != ActivityStatus.realisee &&
                            activity.status != ActivityStatus.annulee)
                          const PopupMenuItem(
                            value: 'modifier',
                            child: ListTile(
                              leading: Icon(Icons.edit_outlined),
                              title: Text('Modifier / réattribuer'),
                            ),
                          ),
                        if (activity.status == ActivityStatus.annulee)
                          const PopupMenuItem(
                            value: 'retablir',
                            child: ListTile(
                              leading: Icon(Icons.undo),
                              title: Text('Rétablir'),
                            ),
                          )
                        else if (activity.status != ActivityStatus.realisee)
                          const PopupMenuItem(
                            value: 'annuler',
                            child: ListTile(
                              leading: Icon(Icons.block),
                              title: Text("Annuler l'activité"),
                            ),
                          ),
                        const PopupMenuItem(
                          value: 'supprimer',
                          child: ListTile(
                            leading: Icon(
                              Icons.delete_outline,
                              color: AppColors.textDanger,
                            ),
                            title: Text(
                              'Supprimer',
                              style: TextStyle(color: AppColors.textDanger),
                            ),
                          ),
                        ),
                      ],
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
    );
  }
}

class _DetailBody extends ConsumerWidget {
  const _DetailBody({required this.activity});

  final ActivityEntity activity;

  Future<void> _refuser(BuildContext context, WidgetRef ref) async {
    final motif = await showDialog<String>(
      context: context,
      builder: (_) => const _MotifRefusDialog(),
    );
    if (motif == null || !context.mounted) return;

    final ok = await ref
        .read(activityControllerProvider.notifier)
        .rejectProof(activity.id, motif);
    if (ok && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Preuve refusée : l'activité est renvoyée à l'agent."),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isLoading = ref.watch(activityControllerProvider).isLoading;

    int? retardMinutes;
    if (activity.dateRealisation != null) {
      final diff = activity.dateRealisation!.difference(activity.heurePrevue);
      if (diff.inMinutes > 0) retardMinutes = diff.inMinutes;
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            activity.type,
            style: const TextStyle(
              fontFamily: AppTextStyles.fontFamily,
              fontSize: 12,
              color: AppColors.textSecondary,
            ),
          ),
          Row(
            children: [
              Expanded(
                child: Text(
                  activity.titre,
                  style: const TextStyle(
                    fontFamily: AppTextStyles.fontFamily,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              ActivityStatusBadge(activity: activity),
            ],
          ),
          const SizedBox(height: 12),
          DecoratedBox(
            decoration: BoxDecoration(
              color: AppColors.bgSurface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.borderDefault),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: Column(
                children: [
                  _InfoRow(
                    icon: Icons.person_outline,
                    label: 'Agent',
                    value: activity.agentNom,
                  ),
                  const Divider(height: 1, color: AppColors.borderDefault),
                  _InfoRow(
                    icon: Icons.place_outlined,
                    label: 'Cycle / Emplacement',
                    value: activity.lieu.isEmpty ? '—' : activity.lieu,
                  ),
                  const Divider(height: 1, color: AppColors.borderDefault),
                  _InfoRow(
                    icon: Icons.schedule_outlined,
                    label: 'Prévue / Réalisée',
                    value: activity.dateRealisation == null
                        ? DateFr.quandEtHeure(activity.heurePrevue)
                        : '${DateFr.quandEtHeure(activity.heurePrevue)} → ${DateFr.heure(activity.dateRealisation!)}',
                    trailing: retardMinutes == null
                        ? null
                        : InfoChip(
                            icon: Icons.timer_outlined,
                            label: '+$retardMinutes min',
                            color: AppColors.textDanger,
                            background: AppColors.bgDangerSubtle,
                          ),
                  ),
                  if (activity.instructions.isNotEmpty) ...[
                    const Divider(height: 1, color: AppColors.borderDefault),
                    _InfoRow(
                      icon: Icons.notes_outlined,
                      label: 'Instructions',
                      value: activity.instructions,
                    ),
                  ],
                  const Divider(height: 1, color: AppColors.borderDefault),
                  _InfoRow(
                    icon: Icons.repeat,
                    label: 'Répétition',
                    value: activity.repetitionActive
                        ? 'Oui (voir « Répétitions »)'
                        : 'Non',
                  ),
                ],
              ),
            ),
          ),
          ResultatActiviteCard(
            activityId: activity.id,
            etat: '${activity.status.name}|${activity.preuveValideeLe}',
          ),
          const SizedBox(height: 16),
          const Text(
            "Preuve d'exécution",
            style: TextStyle(
              fontFamily: AppTextStyles.fontFamily,
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          if (activity.estARefaire)
            Container(
              width: double.infinity,
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.bgWarningSubtle,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                'Preuve refusée${activity.nbRefus > 1 ? ' ${activity.nbRefus} fois' : ''} — motif : ${activity.motifRefus}',
                style: AppTextStyles.bodySm.copyWith(
                  color: AppColors.textWarning,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          if (activity.preuvePhotoUrl != null)
            ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: ProofPhoto(url: activity.preuvePhotoUrl!, height: 220),
            )
          else
            Container(
              height: 80,
              width: double.infinity,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: AppColors.bgSurface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.borderDefault),
              ),
              child: Text(
                activity.status == ActivityStatus.annulee
                    ? 'Activité annulée : aucune preuve attendue.'
                    : activity.status == ActivityStatus.realisee
                    ? 'Réalisée sans photo.'
                    : "Aucune preuve soumise pour l'instant.",
                style: const TextStyle(
                  fontFamily: AppTextStyles.fontFamily,
                  fontSize: 13,
                  color: AppColors.textSecondary,
                ),
              ),
            ),
          if (activity.commentaireAgent != null) ...[
            const SizedBox(height: 16),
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
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Commentaire de ${activity.agentNom.split(' ').first}',
                      style: const TextStyle(
                        fontFamily: AppTextStyles.fontFamily,
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      activity.commentaireAgent!,
                      style: const TextStyle(
                        fontFamily: AppTextStyles.fontFamily,
                        fontSize: 13,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
          if (activity.status == ActivityStatus.realisee) ...[
            const SizedBox(height: 16),
            if (activity.preuveValideeLe != null)
              Row(
                children: [
                  const Icon(
                    Icons.done_all,
                    color: AppColors.textSuccess,
                    size: 18,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    'Preuve validée ${DateFr.quandEtHeure(activity.preuveValideeLe!).toLowerCase()}',
                    style: AppTextStyles.bodyMdMedium.copyWith(
                      color: AppColors.textSuccess,
                    ),
                  ),
                ],
              )
            else
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: isLoading
                          ? null
                          : () async {
                              final ok = await ref
                                  .read(activityControllerProvider.notifier)
                                  .validateProof(activity.id);
                              if (ok && context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text('Preuve validée.'),
                                  ),
                                );
                              }
                            },
                      icon: const Icon(Icons.check),
                      label: const Text('Valider'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: isLoading
                          ? null
                          : () => _refuser(context, ref),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.textWarning,
                      ),
                      icon: const Icon(Icons.replay),
                      label: const Text('À refaire'),
                    ),
                  ),
                ],
              ),
          ],
        ],
      ),
    );
  }
}

class _MotifRefusDialog extends StatefulWidget {
  const _MotifRefusDialog();

  @override
  State<_MotifRefusDialog> createState() => _MotifRefusDialogState();
}

class _MotifRefusDialogState extends State<_MotifRefusDialog> {
  final _controller = TextEditingController();
  String? _erreur;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Renvoyer à l\'agent'),
      content: TextField(
        controller: _controller,
        autofocus: true,
        maxLines: 3,
        decoration: InputDecoration(
          label: const RequiredLabel('Motif du refus (envoyé à l\'agent)'),
          hintText: 'Ex. : ce n\'est pas le bon bac',
          errorText: _erreur,
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Retour'),
        ),
        TextButton(
          onPressed: () {
            final motif = _controller.text.trim();
            if (motif.isEmpty) {
              setState(() => _erreur = "Expliquez à l'agent ce qui ne va pas.");
              return;
            }
            Navigator.of(context).pop(motif);
          },
          child: const Text('Renvoyer'),
        ),
      ],
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
    this.trailing,
  });

  final IconData icon;
  final String label;
  final String value;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 9),
      child: Row(
        children: [
          Icon(icon, size: 16, color: AppColors.textSecondary),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    fontFamily: AppTextStyles.fontFamily,
                    fontSize: 11,
                    color: AppColors.textSecondary,
                  ),
                ),
                Text(
                  value,
                  style: const TextStyle(
                    fontFamily: AppTextStyles.fontFamily,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
              ],
            ),
          ),
          ?trailing,
        ],
      ),
    );
  }
}
