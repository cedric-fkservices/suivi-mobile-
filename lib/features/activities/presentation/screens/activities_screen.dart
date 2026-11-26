import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/date_format.dart';
import '../../../agent/presentation/widgets/activity_status_badge.dart';
import '../../domain/entities/activity_entity.dart';
import '../providers/activity_providers.dart';
import 'activity_detail_screen.dart';
import 'activity_templates_screen.dart';
import 'create_activity_screen.dart';
import 'saisie_faite_screen.dart';

enum _PeriodeFilter { aujourdhui, semaine, toutes }

enum _StatutFilter {
  tous('Tous statuts'),
  enRetard('En retard'),
  aVerifier('Preuves à vérifier'),
  aRefaire('À refaire'),
  enCours('En cours'),
  planifiees('Planifiées'),
  realisees('Réalisées'),
  annulees('Annulées');

  const _StatutFilter(this.label);

  final String label;

  bool matches(ActivityEntity a) => switch (this) {
    _StatutFilter.tous => a.status != ActivityStatus.annulee,
    _StatutFilter.enRetard => a.estEnRetard,
    _StatutFilter.aVerifier => a.preuveAVerifier,
    _StatutFilter.aRefaire => a.estARefaire,
    _StatutFilter.enCours => a.status == ActivityStatus.enCours,
    _StatutFilter.planifiees =>
      a.status == ActivityStatus.planifiee && !a.estEnRetard,
    _StatutFilter.realisees => a.status == ActivityStatus.realisee,
    _StatutFilter.annulees => a.status == ActivityStatus.annulee,
  };
}

class ActivitiesScreen extends ConsumerStatefulWidget {
  const ActivitiesScreen({super.key});

  @override
  ConsumerState<ActivitiesScreen> createState() => _ActivitiesScreenState();
}

class _ActivitiesScreenState extends ConsumerState<ActivitiesScreen> {
  _PeriodeFilter _periode = _PeriodeFilter.toutes;
  _StatutFilter _statut = _StatutFilter.tous;
  bool _recherche = false;
  String _texte = '';

  bool _matchPeriode(ActivityEntity activity) {
    final now = DateTime.now();
    switch (_periode) {
      case _PeriodeFilter.aujourdhui:
        return DateFr.debutDuJour(activity.heurePrevue) ==
            DateFr.debutDuJour(now);
      case _PeriodeFilter.semaine:
        final startOfWeek = DateFr.debutDuJour(now)
            .subtract(Duration(days: now.weekday - 1));
        final endOfWeek = startOfWeek.add(const Duration(days: 7));
        return !activity.heurePrevue.isBefore(startOfWeek) &&
            activity.heurePrevue.isBefore(endOfWeek);
      case _PeriodeFilter.toutes:
        return true;
    }
  }

  bool _matchTexte(ActivityEntity a) {
    if (_texte.isEmpty) return true;
    final t = _texte.toLowerCase();
    return a.titre.toLowerCase().contains(t) ||
        a.agentNom.toLowerCase().contains(t) ||
        a.lieu.toLowerCase().contains(t) ||
        a.type.toLowerCase().contains(t);
  }

  @override
  Widget build(BuildContext context) {
    final activitiesAsync = ref.watch(getActivitiesStreamProvider);
    final toutes = activitiesAsync.value ?? const <ActivityEntity>[];
    int compte(_StatutFilter f) => toutes.where(f.matches).length;

    return Scaffold(
      backgroundColor: AppColors.bgCanvas,
      floatingActionButton: FloatingActionButton(
        backgroundColor: AppColors.bgPrimary,
        shape: const CircleBorder(),
        onPressed: () async {
          final choix = await showModalBottomSheet<Widget>(
            context: context,
            builder: (context) => SafeArea(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ListTile(
                    leading: const Icon(Icons.event_note_outlined),
                    title: const Text('Planifier une activité'),
                    subtitle: const Text('Pour un agent, à une heure prévue'),
                    onTap: () =>
                        Navigator.of(context).pop(const CreateActivityScreen()),
                  ),
                  ListTile(
                    leading: const Icon(Icons.edit_note_outlined),
                    title: const Text('Saisir une intervention faite'),
                    subtitle: const Text(
                      'Ce que vous avez fait vous-même, à sa date réelle',
                    ),
                    onTap: () =>
                        Navigator.of(context).pop(const SaisieFaiteScreen()),
                  ),
                ],
              ),
            ),
          );
          if (choix == null || !context.mounted) return;
          Navigator.of(context)
              .push(MaterialPageRoute(builder: (context) => choix));
        },
        child: const Icon(Icons.add, color: AppColors.textInverse),
      ),
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 12, 10),
              child: Row(
                children: [
                  Expanded(
                    child: _recherche
                        ? TextField(
                            autofocus: true,
                            decoration: const InputDecoration(
                              hintText: 'Titre, agent, cycle…',
                              isDense: true,
                            ),
                            onChanged: (v) => setState(() => _texte = v.trim()),
                          )
                        : const Text(
                            'Activités',
                            style: TextStyle(
                              fontFamily: AppTextStyles.fontFamily,
                              fontSize: 22,
                              fontWeight: FontWeight.bold,
                              color: AppColors.textPrimary,
                            ),
                          ),
                  ),
                  IconButton(
                    tooltip: _recherche ? 'Fermer la recherche' : 'Rechercher',
                    icon: Icon(
                      _recherche ? Icons.close : Icons.search,
                      size: 22,
                    ),
                    onPressed: () => setState(() {
                      _recherche = !_recherche;
                      _texte = '';
                    }),
                  ),
                  IconButton(
                    tooltip: 'Répétitions',
                    icon: const Icon(Icons.repeat, size: 22),
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => const ActivityTemplatesScreen(),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(
                children: [
                  _Chip(
                    label: "Aujourd'hui",
                    isActive: _periode == _PeriodeFilter.aujourdhui,
                    onTap: () =>
                        setState(() => _periode = _PeriodeFilter.aujourdhui),
                  ),
                  const SizedBox(width: 8),
                  _Chip(
                    label: 'Cette semaine',
                    isActive: _periode == _PeriodeFilter.semaine,
                    onTap: () =>
                        setState(() => _periode = _PeriodeFilter.semaine),
                  ),
                  const SizedBox(width: 8),
                  _Chip(
                    label: 'Toutes',
                    isActive: _periode == _PeriodeFilter.toutes,
                    onTap: () =>
                        setState(() => _periode = _PeriodeFilter.toutes),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  for (final filtre in _StatutFilter.values) ...[
                    _Chip(
                      label: filtre == _StatutFilter.tous || compte(filtre) == 0
                          ? filtre.label
                          : '${filtre.label} (${compte(filtre)})',
                      isActive: _statut == filtre,
                      alerte:
                          (filtre == _StatutFilter.enRetard ||
                              filtre == _StatutFilter.aVerifier) &&
                          compte(filtre) > 0,
                      onTap: () => setState(() => _statut = filtre),
                    ),
                    const SizedBox(width: 8),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 4),
            Expanded(
              child: activitiesAsync.when(
                data: (activities) {
                  final visible =
                      activities
                          .where(
                            (a) =>
                                _matchPeriode(a) &&
                                _statut.matches(a) &&
                                _matchTexte(a),
                          )
                          .toList()
                        ..sort(
                          (a, b) => _periode == _PeriodeFilter.toutes
                              ? b.heurePrevue.compareTo(a.heurePrevue)
                              : a.heurePrevue.compareTo(b.heurePrevue),
                        );

                  if (visible.isEmpty) {
                    return const Center(
                      child: Text(
                        'Aucune activité trouvée.',
                        style: TextStyle(
                          fontFamily: AppTextStyles.fontFamily,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    );
                  }

                  return RefreshIndicator(
                    onRefresh: () async =>
                        ref.invalidate(getActivitiesStreamProvider),
                    child: ListView.separated(
                      padding: const EdgeInsets.fromLTRB(20, 0, 20, 90),
                      itemCount: visible.length,
                      separatorBuilder: (context, index) =>
                          const SizedBox(height: 10),
                      itemBuilder: (context, index) =>
                          _ActivityCard(activity: visible[index]),
                    ),
                  );
                },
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

class _Chip extends StatelessWidget {
  const _Chip({
    required this.label,
    required this.isActive,
    required this.onTap,
    this.alerte = false,
  });

  final String label;
  final bool isActive;
  final VoidCallback onTap;

  final bool alerte;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(999),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: isActive ? AppColors.bgPrimary : AppColors.bgSurface,
          borderRadius: BorderRadius.circular(999),
          border: isActive
              ? null
              : Border.all(
                  color: alerte
                      ? AppColors.textDanger
                      : AppColors.borderDefault,
                ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontFamily: AppTextStyles.fontFamily,
            fontSize: 12,
            fontWeight: FontWeight.w500,
            color: isActive
                ? AppColors.textInverse
                : alerte
                ? AppColors.textDanger
                : AppColors.textSecondary,
          ),
        ),
      ),
    );
  }
}

class _ActivityCard extends StatelessWidget {
  const _ActivityCard({required this.activity});

  final ActivityEntity activity;

  @override
  Widget build(BuildContext context) {
    final annulee = activity.status == ActivityStatus.annulee;

    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: () {
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (context) => ActivityDetailScreen(activityId: activity.id),
          ),
        );
      },
      child: Opacity(
        opacity: annulee ? 0.6 : 1,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: AppColors.bgSurface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.borderDefault),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: 62,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        DateFr.quand(activity.heurePrevue),
                        style: const TextStyle(
                          fontFamily: AppTextStyles.fontFamily,
                          fontSize: 11,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      Text(
                        DateFr.heure(activity.heurePrevue),
                        style: const TextStyle(
                          fontFamily: AppTextStyles.fontFamily,
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              activity.titre,
                              style: TextStyle(
                                fontFamily: AppTextStyles.fontFamily,
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: AppColors.textPrimary,
                                decoration: annulee
                                    ? TextDecoration.lineThrough
                                    : null,
                              ),
                            ),
                          ),
                          if (activity.preuvePhotoUrl != null) ...[
                            const SizedBox(width: 4),
                            const Icon(
                              Icons.camera_alt_outlined,
                              size: 14,
                              color: AppColors.textAccent,
                            ),
                          ],
                          if (activity.commentaireAgent != null) ...[
                            const SizedBox(width: 4),
                            const Icon(
                              Icons.chat_bubble_outline,
                              size: 13,
                              color: AppColors.textSecondary,
                            ),
                          ],
                          if (activity.preuveValideeLe != null) ...[
                            const SizedBox(width: 4),
                            const Icon(
                              Icons.done_all,
                              size: 14,
                              color: AppColors.textSuccess,
                            ),
                          ],
                          if (activity.repetitionActive) ...[
                            const SizedBox(width: 4),
                            const Icon(
                              Icons.repeat,
                              size: 13,
                              color: AppColors.textSecondary,
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 3),
                      Text(
                        [
                          activity.agentNom,
                          activity.lieu,
                        ].where((s) => s.isNotEmpty).join(' · '),
                        style: const TextStyle(
                          fontFamily: AppTextStyles.fontFamily,
                          fontSize: 11,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 6),
                ActivityStatusBadge(activity: activity),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
