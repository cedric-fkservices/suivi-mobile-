import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/router/route_names.dart';
import '../../../../core/site/site_providers.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/date_format.dart';
import '../../../activities/domain/entities/activity_entity.dart';
import '../../../activities/presentation/providers/activity_providers.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../widgets/activity_status_badge.dart';

enum _Tab { aujourdhui, enRetard, aRefaire, aVenir, historique }

extension on _Tab {
  String get label => switch (this) {
    _Tab.aujourdhui => "Aujourd'hui",
    _Tab.enRetard => 'En retard',
    _Tab.aRefaire => 'À refaire',
    _Tab.aVenir => 'À venir',
    _Tab.historique => 'Historique',
  };

  bool matches(ActivityEntity a) {
    final aujourdhui = DateFr.debutDuJour(DateTime.now());
    final jour = DateFr.debutDuJour(a.heurePrevue);
    return switch (this) {
      _Tab.aujourdhui => jour == aujourdhui,
      _Tab.enRetard => a.estEnRetard,
      _Tab.aRefaire => a.estARefaire,
      _Tab.aVenir => jour.isAfter(aujourdhui),
      _Tab.historique => a.status == ActivityStatus.realisee,
    };
  }

  int? compteur(List<ActivityEntity> activites) => switch (this) {
    _Tab.historique => null,
    _Tab.aujourdhui => activites.where((a) => matches(a) && !a.estClose).length,
    _ => activites.where(matches).length,
  };

  String get vide => switch (this) {
    _Tab.aujourdhui => "Rien de prévu aujourd'hui.",
    _Tab.enRetard => 'Aucune tâche en retard, bravo !',
    _Tab.aRefaire => 'Aucune tâche à refaire.',
    _Tab.aVenir => 'Aucune tâche prévue pour les prochains jours.',
    _Tab.historique => 'Aucune tâche réalisée pour le moment.',
  };
}

class AgentHomeScreen extends ConsumerStatefulWidget {
  const AgentHomeScreen({super.key});

  @override
  ConsumerState<AgentHomeScreen> createState() => _AgentHomeScreenState();
}

class _AgentHomeScreenState extends ConsumerState<AgentHomeScreen> {
  _Tab _tab = _Tab.aujourdhui;

  @override
  Widget build(BuildContext context) {
    ref.watch(selectedSiteProvider);
    final user = ref.watch(authStateChangesProvider).value;
    final activitiesAsync = ref.watch(myActivitiesStreamProvider);
    final activities = (activitiesAsync.value ?? const <ActivityEntity>[])
        .where((a) => a.status != ActivityStatus.annulee)
        .toList();
    final pendingCount =
        ref.watch(pendingSyncStreamProvider).value?.length ?? 0;

    final filtered = activities.where(_tab.matches).toList()
      ..sort(
        (a, b) => _tab == _Tab.historique
            ? (b.dateRealisation ?? b.heurePrevue).compareTo(
                a.dateRealisation ?? a.heurePrevue,
              )
            : a.heurePrevue.compareTo(b.heurePrevue),
      );

    return Scaffold(
      backgroundColor: AppColors.bgCanvas,
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push(RouteNames.agentDeclare),
        icon: const Icon(Icons.add),
        label: const Text('Déclarer'),
      ),
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _AgentHeader(nom: user?.nom, pendingCount: pendingCount),
                  const SizedBox(height: 12),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        for (final tab in _Tab.values) ...[
                          _TabChip(
                            label: tab.label,
                            count: tab.compteur(activities),
                            alerte: tab == _Tab.enRetard
                                ? AppColors.textDanger
                                : tab == _Tab.aRefaire
                                ? AppColors.textWarning
                                : null,
                            selected: tab == _tab,
                            onTap: () => setState(() => _tab = tab),
                          ),
                          const SizedBox(width: 8),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const Divider(height: 1, color: AppColors.borderDefault),
            Expanded(
              child: RefreshIndicator(
                onRefresh: () async {
                  await ref
                      .read(activityRepositoryProvider)
                      .flushPendingProofs();
                  ref.invalidate(getActivitiesStreamProvider);
                },
                child:
                    activitiesAsync.isLoading && activitiesAsync.value == null
                    ? const Center(child: CircularProgressIndicator())
                    : activitiesAsync.hasError && activitiesAsync.value == null
                    ? _Message(
                        icon: Icons.cloud_off_outlined,
                        texte:
                            'Impossible de charger vos tâches.\n${activitiesAsync.error}',
                      )
                    : filtered.isEmpty
                    ? _Message(icon: Icons.task_alt, texte: _tab.vide)
                    : ListView.separated(
                        padding: const EdgeInsets.all(20),
                        itemCount: filtered.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 12),
                        itemBuilder: (context, index) => _ActivityCard(
                          activity: filtered[index],
                          historique: _tab == _Tab.historique,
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

class _Message extends StatelessWidget {
  const _Message({required this.icon, required this.texte});

  final IconData icon;
  final String texte;

  @override
  Widget build(BuildContext context) {
    return ListView(
      children: [
        const SizedBox(height: 80),
        Icon(icon, size: 40, color: AppColors.textSecondary),
        const SizedBox(height: 12),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 32),
          child: Text(
            texte,
            textAlign: TextAlign.center,
            style: AppTextStyles.bodySm,
          ),
        ),
      ],
    );
  }
}

class _AgentHeader extends StatelessWidget {
  const _AgentHeader({this.nom, required this.pendingCount});

  final String? nom;
  final int pendingCount;

  String get _initiales {
    final trimmed = (nom ?? '').trim();
    if (trimmed.isEmpty) return '?';
    return trimmed
        .split(RegExp(r'\s+'))
        .map((mot) => mot[0])
        .take(2)
        .join()
        .toUpperCase();
  }

  String get _salutation {
    final trimmed = (nom ?? 'Agent').trim();
    final parts = trimmed.split(RegExp(r'\s+'));
    if (parts.length < 2 || parts.first.isEmpty) return trimmed;
    return '${parts.first} ${parts[1][0].toUpperCase()}.';
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        InkWell(
          onTap: () => context.go(RouteNames.agentProfile),
          borderRadius: BorderRadius.circular(999),
          child: Container(
            width: 40,
            height: 40,
            alignment: Alignment.center,
            decoration: const BoxDecoration(
              color: AppColors.bgPrimarySubtle,
              shape: BoxShape.circle,
            ),
            child: Text(
              _initiales,
              style: AppTextStyles.bodyMdMedium.copyWith(
                color: AppColors.textAccent,
              ),
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Bonjour, $_salutation', style: AppTextStyles.headingMd),
              const SizedBox(height: 1),
              Text(
                DateFr.jourLong(DateTime.now()),
                style: AppTextStyles.bodySm,
              ),
            ],
          ),
        ),
        Tooltip(
          message: 'Suivi des cycles',
          child: InkWell(
            onTap: () => context.go(RouteNames.agentSuivi),
            borderRadius: BorderRadius.circular(999),
            child: Container(
              width: 36,
              height: 36,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: AppColors.bgSurface,
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.borderDefault),
              ),
              child: const Icon(
                Icons.scale_outlined,
                size: 18,
                color: AppColors.textSecondary,
              ),
            ),
          ),
        ),
        const SizedBox(width: 8),
        Tooltip(
          message: 'Synchronisation',
          child: InkWell(
            onTap: () => context.go(RouteNames.agentSync),
            borderRadius: BorderRadius.circular(999),
            child: Container(
              width: 36,
              height: 36,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: AppColors.bgSurface,
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.borderDefault),
              ),
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  const Icon(
                    Icons.cloud_outlined,
                    size: 18,
                    color: AppColors.textSecondary,
                  ),
                  if (pendingCount > 0)
                    Positioned(
                      right: -2,
                      top: -2,
                      child: Container(
                        width: 8,
                        height: 8,
                        decoration: const BoxDecoration(
                          color: AppColors.textWarning,
                          shape: BoxShape.circle,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _TabChip extends StatelessWidget {
  const _TabChip({
    required this.label,
    required this.selected,
    required this.onTap,
    this.count,
    this.alerte,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final int? count;

  final Color? alerte;

  @override
  Widget build(BuildContext context) {
    final pastille = count != null && count! > 0;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(999),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? AppColors.bgPrimary : AppColors.bgSurface,
          borderRadius: BorderRadius.circular(999),
          border: selected ? null : Border.all(color: AppColors.borderDefault),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              style: AppTextStyles.bodySm.copyWith(
                color: selected
                    ? AppColors.textInverse
                    : AppColors.textSecondary,
                fontWeight: FontWeight.w500,
              ),
            ),
            if (pastille) ...[
              const SizedBox(width: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                decoration: BoxDecoration(
                  color:
                      alerte ??
                      (selected
                          ? AppColors.textInverse
                          : AppColors.bgNeutralSubtle),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  '$count',
                  style: AppTextStyles.labelSm.copyWith(
                    letterSpacing: 0,
                    color: alerte != null
                        ? AppColors.textInverse
                        : selected
                        ? AppColors.textAccent
                        : AppColors.textSecondary,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _ActivityCard extends StatelessWidget {
  const _ActivityCard({required this.activity, required this.historique});

  final ActivityEntity activity;
  final bool historique;

  Color get _bordure {
    if (activity.estEnRetard) return AppColors.textDanger;
    if (activity.estARefaire || activity.status == ActivityStatus.enCours) {
      return AppColors.textWarning;
    }
    if (activity.status == ActivityStatus.realisee) {
      return AppColors.textSuccess;
    }
    return AppColors.bgPrimary;
  }

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () => context.push(RouteNames.activityDetailPath(activity.id)),
      borderRadius: BorderRadius.circular(16),
      child: Container(
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: AppColors.bgSurface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.borderDefault),
        ),
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(width: 4, color: _bordure),
              Expanded(child: _contenu()),
            ],
          ),
        ),
      ),
    );
  }

  Widget _contenu() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 14, 16, 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 64,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  DateFr.quand(activity.heurePrevue),
                  style: AppTextStyles.bodySm,
                ),
                Text(
                  DateFr.heure(activity.heurePrevue),
                  style: AppTextStyles.bodyMdMedium.copyWith(
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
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
                Text(activity.titre, style: AppTextStyles.bodyMdMedium),
                const SizedBox(height: 3),
                Text(
                  activity.lieu.isEmpty ? activity.type : activity.lieu,
                  style: AppTextStyles.bodySm,
                ),
                const SizedBox(height: 6),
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
                  ],
                ),
                if (historique && activity.dateRealisation != null) ...[
                  const SizedBox(height: 6),
                  Text(
                    'Faite ${DateFr.quandEtHeure(activity.dateRealisation!).toLowerCase()}',
                    style: AppTextStyles.bodySm,
                  ),
                ],
              ],
            ),
          ),
          const Icon(
            Icons.chevron_right_rounded,
            color: AppColors.textSecondary,
          ),
        ],
      ),
    );
  }
}
