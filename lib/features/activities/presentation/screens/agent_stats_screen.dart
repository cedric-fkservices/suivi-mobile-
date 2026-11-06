import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/date_format.dart';
import '../../domain/entities/agent_stats_entity.dart';
import '../providers/activity_providers.dart';

class AgentStatsScreen extends ConsumerStatefulWidget {
  const AgentStatsScreen({super.key});

  @override
  ConsumerState<AgentStatsScreen> createState() => _AgentStatsScreenState();
}

class _AgentStatsScreenState extends ConsumerState<AgentStatsScreen> {
  int _jours = 30;

  (DateTime, DateTime) get _periode {
    final aujourdhui = DateFr.debutDuJour(DateTime.now());
    return (aujourdhui.subtract(Duration(days: _jours - 1)), aujourdhui);
  }

  @override
  Widget build(BuildContext context) {
    final statsAsync = ref.watch(agentStatsProvider(_periode));

    return Scaffold(
      backgroundColor: AppColors.bgCanvas,
      appBar: AppBar(
        title: const Text('Statistiques des agents'),
        backgroundColor: AppColors.bgCanvas,
        surfaceTintColor: Colors.transparent,
      ),
      body: RefreshIndicator(
        onRefresh: () async => ref.invalidate(agentStatsProvider(_periode)),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
          children: [
            SegmentedButton<int>(
              segments: const [
                ButtonSegment(value: 7, label: Text('7 jours')),
                ButtonSegment(value: 30, label: Text('30 jours')),
                ButtonSegment(value: 90, label: Text('90 jours')),
              ],
              selected: {_jours},
              showSelectedIcon: false,
              onSelectionChanged: (s) => setState(() => _jours = s.first),
            ),
            const SizedBox(height: 16),
            statsAsync.when(
              data: (stats) => _Contenu(stats: stats),
              loading: () => const Padding(
                padding: EdgeInsets.all(40),
                child: Center(child: CircularProgressIndicator()),
              ),
              error: (e, _) => Text(
                '$e',
                style: const TextStyle(color: AppColors.textDanger),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Contenu extends StatelessWidget {
  const _Contenu({required this.stats});

  final AgentStatsEntity stats;

  @override
  Widget build(BuildContext context) {
    final t = stats.total;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 10,
          crossAxisSpacing: 10,
          childAspectRatio: 1.7,
          children: [
            _Tuile(
              titre: 'Taux de réalisation',
              valeur: t.taux == null ? '—' : '${t.taux} %',
              detail: '${t.realisees} / ${t.dues} activités',
            ),
            _Tuile(
              titre: 'Non réalisées',
              valeur: '${t.nonFaites}',
              detail: 'dues mais pas faites',
              alerte: t.nonFaites > 0,
            ),
            _Tuile(
              titre: 'Réalisées en retard',
              valeur: '${t.realiseesEnRetard}',
              detail: 'retard moyen : ${formaterDuree(t.retardMoyenMinutes)}',
            ),
            _Tuile(
              titre: 'Preuves refusées',
              valeur: '${t.refus}',
              detail: 'renvoyées « à refaire »',
            ),
          ],
        ),
        const SizedBox(height: 16),
        const Text('Par agent', style: AppTextStyles.headingMd),
        const SizedBox(height: 8),
        if (stats.agents.isEmpty)
          const Text('Aucun agent.', style: AppTextStyles.bodySm)
        else
          for (final ligne in stats.agents) ...[
            _LigneAgent(ligne: ligne),
            const SizedBox(height: 8),
          ],
        const SizedBox(height: 8),
        Text(
          "« À l'heure » = réalisée au plus tard ${stats.toleranceMinutes} min après l'heure prévue.",
          style: AppTextStyles.bodySm,
        ),
      ],
    );
  }
}

class _Tuile extends StatelessWidget {
  const _Tuile({
    required this.titre,
    required this.valeur,
    required this.detail,
    this.alerte = false,
  });

  final String titre;
  final String valeur;
  final String detail;
  final bool alerte;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.bgSurface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.borderDefault),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(titre, style: AppTextStyles.bodySm),
          Text(
            valeur,
            style: AppTextStyles.headingLg.copyWith(
              color: alerte ? AppColors.textDanger : null,
            ),
          ),
          Text(
            detail,
            style: AppTextStyles.bodySm,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}

class _LigneAgent extends StatelessWidget {
  const _LigneAgent({required this.ligne});

  final AgentStatsLigne ligne;

  @override
  Widget build(BuildContext context) {
    final i = ligne.indicateurs;
    final couleur = switch (i.taux) {
      null => AppColors.textSecondary,
      >= 90 => AppColors.textSuccess,
      >= 70 => AppColors.textWarning,
      _ => AppColors.textDanger,
    };

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.bgSurface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.borderDefault),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  ligne.actif ? ligne.agentNom : '${ligne.agentNom} (inactif)',
                  style: AppTextStyles.bodyMdMedium,
                ),
              ),
              Text(
                i.taux == null ? 'aucune activité' : '${i.taux} %',
                style: AppTextStyles.bodyMdMedium.copyWith(color: couleur),
              ),
            ],
          ),
          if (i.taux != null) ...[
            const SizedBox(height: 6),
            ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: LinearProgressIndicator(
                value: i.taux! / 100,
                minHeight: 6,
                color: couleur,
                backgroundColor: AppColors.bgNeutralSubtle,
              ),
            ),
          ],
          const SizedBox(height: 6),
          Text(
            '${i.realisees}/${i.dues} faites · ${i.aLHeure} à l\'heure · ${i.realiseesEnRetard} en retard '
            '(moy. ${formaterDuree(i.retardMoyenMinutes)}) · ${i.nonFaites} non faites · ${i.refus} refus',
            style: AppTextStyles.bodySm,
          ),
        ],
      ),
    );
  }
}
