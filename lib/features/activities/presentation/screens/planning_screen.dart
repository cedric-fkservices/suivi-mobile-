import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/date_format.dart';
import '../../../agent/presentation/widgets/activity_status_badge.dart';
import '../../domain/entities/planning_entity.dart';
import '../providers/activity_providers.dart';
import 'activity_detail_screen.dart';

class PlanningScreen extends ConsumerStatefulWidget {
  const PlanningScreen({super.key});

  @override
  ConsumerState<PlanningScreen> createState() => _PlanningScreenState();
}

class _PlanningScreenState extends ConsumerState<PlanningScreen> {
  late DateTime _lundi = _lundiDe(DateTime.now());
  String? _agentId;

  static DateTime _lundiDe(DateTime d) =>
      DateFr.debutDuJour(d).subtract(Duration(days: d.weekday - 1));

  bool get _cetteSemaine => _lundi == _lundiDe(DateTime.now());

  void _decaler(int semaines) => setState(
    () =>
        _lundi = DateTime(_lundi.year, _lundi.month, _lundi.day + 7 * semaines),
  );

  String get _titreSemaine {
    final dimanche = DateTime(_lundi.year, _lundi.month, _lundi.day + 6);
    final mois = DateFr.mois;
    return _lundi.month == dimanche.month
        ? '${_lundi.day} – ${dimanche.day} ${mois[dimanche.month - 1]}'
        : '${_lundi.day} ${mois[_lundi.month - 1]} – ${dimanche.day} ${mois[dimanche.month - 1]}';
  }

  @override
  Widget build(BuildContext context) {
    final planningAsync = ref.watch(planningProvider(_lundi));

    return Scaffold(
      backgroundColor: AppColors.bgCanvas,
      appBar: AppBar(
        title: const Text('Planning'),
        backgroundColor: AppColors.bgCanvas,
        surfaceTintColor: Colors.transparent,
        actions: [
          if (!_cetteSemaine)
            TextButton(
              onPressed: () =>
                  setState(() => _lundi = _lundiDe(DateTime.now())),
              child: const Text('Cette semaine'),
            ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Row(
              children: [
                IconButton(
                  onPressed: () => _decaler(-1),
                  icon: const Icon(Icons.chevron_left),
                  tooltip: 'Semaine précédente',
                ),
                Expanded(
                  child: Text(
                    _titreSemaine,
                    textAlign: TextAlign.center,
                    style: AppTextStyles.bodyMdMedium,
                  ),
                ),
                IconButton(
                  onPressed: () => _decaler(1),
                  icon: const Icon(Icons.chevron_right),
                  tooltip: 'Semaine suivante',
                ),
              ],
            ),
          ),
          Expanded(
            child: planningAsync.when(
              data: (planning) => _contenu(planning),
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Center(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Text(
                    '$e',
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: AppColors.textDanger),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _contenu(PlanningSemaine planning) {
    final agents = <String, String>{
      for (final e in planning.entrees)
        if (e.agentId != null) e.agentId!: e.agentNom,
    };
    final agentId = agents.containsKey(_agentId) ? _agentId : null;
    final entrees = planning.entrees
        .where((e) => agentId == null || e.agentId == agentId)
        .toList();

    return RefreshIndicator(
      onRefresh: () async => ref.invalidate(planningProvider(_lundi)),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
        children: [
          if (agents.length > 1)
            SizedBox(
              height: 44,
              child: ListView(
                scrollDirection: Axis.horizontal,
                children: [
                  _FiltreAgent(
                    label: 'Tous',
                    selected: agentId == null,
                    onTap: () => setState(() => _agentId = null),
                  ),
                  for (final agent in agents.entries)
                    _FiltreAgent(
                      label: agent.value,
                      selected: agentId == agent.key,
                      onTap: () => setState(() => _agentId = agent.key),
                    ),
                ],
              ),
            ),
          for (var i = 0; i < 7; i++)
            _Jour(
              jour: DateTime(_lundi.year, _lundi.month, _lundi.day + i),
              entrees: entrees,
              afficherAgent: agentId == null,
            ),
        ],
      ),
    );
  }
}

class _FiltreAgent extends StatelessWidget {
  const _FiltreAgent({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 8, bottom: 8),
      child: ChoiceChip(
        label: Text(label),
        selected: selected,
        showCheckmark: false,
        onSelected: (_) => onTap(),
      ),
    );
  }
}

class _Jour extends StatelessWidget {
  const _Jour({
    required this.jour,
    required this.entrees,
    required this.afficherAgent,
  });

  final DateTime jour;
  final List<PlanningEntree> entrees;
  final bool afficherAgent;

  @override
  Widget build(BuildContext context) {
    final duJour = entrees
        .where((e) => DateFr.debutDuJour(e.heurePrevue) == jour)
        .toList();
    final aujourdhui = jour == DateFr.debutDuJour(DateTime.now());

    return Padding(
      padding: const EdgeInsets.only(top: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                DateFr.jourLong(jour),
                style: AppTextStyles.bodyMdMedium.copyWith(
                  color: aujourdhui ? AppColors.textAccent : null,
                ),
              ),
              if (aujourdhui) ...[
                const SizedBox(width: 8),
                const InfoChip(
                  icon: Icons.today,
                  label: "Aujourd'hui",
                  color: AppColors.textAccent,
                  background: AppColors.bgPrimarySubtle,
                ),
              ],
              const Spacer(),
              if (duJour.isNotEmpty)
                Text('${duJour.length}', style: AppTextStyles.bodySm),
            ],
          ),
          const SizedBox(height: 6),
          if (duJour.isEmpty)
            const Text(
              'Rien de prévu',
              style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
            )
          else
            Container(
              decoration: BoxDecoration(
                color: AppColors.bgSurface,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.borderDefault),
              ),
              child: Column(
                children: [
                  for (var i = 0; i < duJour.length; i++) ...[
                    if (i > 0)
                      const Divider(height: 1, color: AppColors.borderDefault),
                    _Ligne(entree: duJour[i], afficherAgent: afficherAgent),
                  ],
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _Ligne extends StatelessWidget {
  const _Ligne({required this.entree, required this.afficherAgent});

  final PlanningEntree entree;
  final bool afficherAgent;

  @override
  Widget build(BuildContext context) {
    final activite = entree.activite;
    final details = [
      if (afficherAgent && entree.agentNom.isNotEmpty) entree.agentNom,
      if (entree.lieu != null && entree.lieu!.isNotEmpty) entree.lieu!,
      if (entree.bac != null && entree.bac!.isNotEmpty && entree.bac != entree.lieu)
        entree.bac!,
    ].join(' · ');

    return InkWell(
      onTap: activite == null
          ? null
          : () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => ActivityDetailScreen(activityId: activite.id),
              ),
            ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        child: Row(
          children: [
            SizedBox(
              width: 48,
              child: Text(
                DateFr.heure(entree.heurePrevue),
                style: AppTextStyles.bodyMdMedium,
              ),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    entree.titre,
                    style: AppTextStyles.bodyMd,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (details.isNotEmpty)
                    Text(
                      details,
                      style: AppTextStyles.bodySm,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            if (activite != null)
              ActivityStatusBadge(activity: activite)
            else
              const InfoChip(icon: Icons.repeat, label: 'Prévue'),
          ],
        ),
      ),
    );
  }
}
