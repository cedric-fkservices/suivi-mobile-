import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/date_format.dart';
import '../../../agent/presentation/widgets/activity_status_badge.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../domain/entities/activity_template_entity.dart';
import '../providers/activity_providers.dart';

class ActivityTemplatesScreen extends ConsumerWidget {
  const ActivityTemplatesScreen({super.key});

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

    final templatesAsync = ref.watch(activityTemplatesStreamProvider);

    return Scaffold(
      backgroundColor: AppColors.bgCanvas,
      appBar: AppBar(
        title: const Text('Répétitions'),
        backgroundColor: AppColors.bgCanvas,
        surfaceTintColor: Colors.transparent,
      ),
      body: templatesAsync.when(
        data: (templates) => templates.isEmpty
            ? const Center(
                child: Padding(
                  padding: EdgeInsets.all(32),
                  child: Text(
                    'Aucune activité répétée.\nActivez « Répéter cette activité » en créant une activité.',
                    textAlign: TextAlign.center,
                    style: AppTextStyles.bodySm,
                  ),
                ),
              )
            : ListView(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
                children: [
                  const Padding(
                    padding: EdgeInsets.only(bottom: 12),
                    child: Text(
                      "Les activités sont créées d'avance (7 jours glissants, ou "
                      "jusqu'à la date de fin) et les changements valent pour celles "
                      "à venir. Une activité supprimée est recréée dans l'heure : "
                      'pour sauter un jour, annulez-la. Une répétition terminée se '
                      'désactive seule.',
                      style: AppTextStyles.bodySm,
                    ),
                  ),
                  for (final t in templates) ...[
                    _TemplateCard(template: t),
                    const SizedBox(height: 10),
                  ],
                ],
              ),
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(
          child: Text(
            '$e',
            style: const TextStyle(color: AppColors.textDanger),
          ),
        ),
      ),
    );
  }
}

class _TemplateCard extends ConsumerWidget {
  const _TemplateCard({required this.template});

  final ActivityTemplateEntity template;

  Future<void> _action(
    BuildContext context,
    WidgetRef ref,
    String action,
  ) async {
    final controller = ref.read(activityControllerProvider.notifier);
    final t = template;
    switch (action) {
      case 'pause':
        if (t.actif) {
          final ok = await showDialog<bool>(
            context: context,
            builder: (context) => AlertDialog(
              title: const Text('Mettre en pause'),
              content: const Text(
                'Les activités à venir seront annulées, puis rétablies à la reprise.',
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(false),
                  child: const Text('Retour'),
                ),
                TextButton(
                  onPressed: () => Navigator.of(context).pop(true),
                  child: const Text('Mettre en pause'),
                ),
              ],
            ),
          );
          if (ok != true) return;
        }
        final fait = await controller.updateTemplate(id: t.id, actif: !t.actif);
        if (fait && context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                t.actif
                    ? 'Répétition en pause : les activités à venir sont annulées.'
                    : 'Répétition reprise : les activités à venir sont rétablies.',
              ),
            ),
          );
        }
      case 'fin':
        final date = await showDatePicker(
          context: context,
          helpText: 'Dernier jour de la répétition',
          initialDate: t.estTerminee
              ? DateTime.now()
              : t.dateFin ?? DateTime.now().add(const Duration(days: 30)),
          firstDate: t.dateDebut,
          lastDate: DateTime.now().add(const Duration(days: 365 * 3)),
        );
        if (date != null) {
          await controller.updateTemplate(id: t.id, dateFin: date);
        }
      case 'sansFin':
        await controller.updateTemplate(id: t.id, clearDateFin: true);
      case 'heure':
        final parts = t.heure.split(':');
        final heure = await showTimePicker(
          context: context,
          initialTime: TimeOfDay(
            hour: int.parse(parts[0]),
            minute: int.parse(parts[1]),
          ),
        );
        if (heure != null) {
          await controller.updateTemplate(
            id: t.id,
            heure:
                '${heure.hour.toString().padLeft(2, '0')}:${heure.minute.toString().padLeft(2, '0')}',
          );
        }
      case 'agent':
        if (!context.mounted) return;
        final agents = (ref.read(usersStreamProvider).value ?? const [])
            .where((u) => u.isAgent && u.actif)
            .toList();
        final agentId = await showModalBottomSheet<String>(
          context: context,
          builder: (context) => SafeArea(
            child: ListView(
              shrinkWrap: true,
              children: [
                const Padding(
                  padding: EdgeInsets.fromLTRB(16, 16, 16, 8),
                  child: Text('Réattribuer à', style: AppTextStyles.headingMd),
                ),
                for (final a in agents)
                  ListTile(
                    title: Text(a.nom),
                    subtitle: Text(a.telephone),
                    selected: a.uid == t.agentId,
                    onTap: () => Navigator.of(context).pop(a.uid),
                  ),
              ],
            ),
          ),
        );
        if (agentId != null && agentId != t.agentId) {
          await controller.updateTemplate(id: t.id, agentId: agentId);
        }
      case 'supprimer':
        final ok = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Supprimer la répétition'),
            content: const Text(
              'Les activités à venir pas encore commencées sont supprimées ; '
              'les activités passées sont conservées.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(false),
                child: const Text('Retour'),
              ),
              TextButton(
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.textDanger,
                ),
                onPressed: () => Navigator.of(context).pop(true),
                child: const Text('Supprimer'),
              ),
            ],
          ),
        );
        if (ok == true) await controller.deleteTemplate(t.id);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = template;
    final (etat, fond, couleur) = t.estTerminee
        ? ('Terminée', AppColors.bgNeutralSubtle, AppColors.textSecondary)
        : t.actif
        ? ('Active', AppColors.bgSuccessSubtle, AppColors.textSuccess)
        : ('En pause', AppColors.bgWarningSubtle, AppColors.textWarning);

    return Opacity(
      opacity: t.actif && !t.estTerminee ? 1 : 0.7,
      child: Container(
        padding: const EdgeInsets.fromLTRB(14, 12, 4, 12),
        decoration: BoxDecoration(
          color: AppColors.bgSurface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.borderDefault),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(t.titre, style: AppTextStyles.bodyMdMedium),
                  const SizedBox(height: 2),
                  Text(
                    t.libelleFrequence,
                    style: AppTextStyles.bodySm.copyWith(
                      color: AppColors.textAccent,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    [t.agentNom, t.lot, t.emplacement]
                        .whereType<String>()
                        .where((s) => s.isNotEmpty)
                        .join(' · '),
                    style: AppTextStyles.bodySm,
                  ),
                  Text(
                    'Depuis le ${DateFr.date(t.dateDebut)}'
                    '${t.dateFin == null ? ' · sans fin' : " · jusqu'au ${DateFr.date(t.dateFin!)}"}'
                    ' · ${t.nbOccurrences} créée(s)',
                    style: AppTextStyles.bodySm,
                  ),
                  const SizedBox(height: 6),
                  InfoChip(
                    icon: t.estTerminee
                        ? Icons.flag_outlined
                        : t.actif
                        ? Icons.play_arrow_rounded
                        : Icons.pause_rounded,
                    label: etat,
                    color: couleur,
                    background: fond,
                  ),
                ],
              ),
            ),
            PopupMenuButton<String>(
              tooltip: 'Actions',
              onSelected: (action) => _action(context, ref, action),
              itemBuilder: (_) => [
                if (!t.estTerminee)
                  PopupMenuItem(
                    value: 'pause',
                    child: ListTile(
                      leading: Icon(t.actif ? Icons.pause : Icons.play_arrow),
                      title: Text(t.actif ? 'Mettre en pause' : 'Reprendre'),
                    ),
                  ),
                const PopupMenuItem(
                  value: 'heure',
                  child: ListTile(
                    leading: Icon(Icons.schedule),
                    title: Text("Changer l'heure"),
                  ),
                ),
                const PopupMenuItem(
                  value: 'agent',
                  child: ListTile(
                    leading: Icon(Icons.person_outline),
                    title: Text('Réattribuer'),
                  ),
                ),
                PopupMenuItem(
                  value: 'fin',
                  child: ListTile(
                    leading: const Icon(Icons.event_busy_outlined),
                    title: Text(t.estTerminee ? 'Prolonger' : 'Date de fin'),
                  ),
                ),
                if (t.dateFin != null)
                  const PopupMenuItem(
                    value: 'sansFin',
                    child: ListTile(
                      leading: Icon(Icons.all_inclusive),
                      title: Text('Sans date de fin'),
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
    );
  }
}
