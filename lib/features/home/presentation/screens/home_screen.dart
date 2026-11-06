import 'package:aqua_gestion/features/activities/domain/entities/activity_entity.dart';
import 'package:aqua_gestion/features/activities/presentation/providers/activity_providers.dart';
import 'package:aqua_gestion/features/activities/presentation/screens/activity_detail_screen.dart';
import 'package:aqua_gestion/features/auth/presentation/providers/auth_providers.dart';
import 'package:aqua_gestion/features/lots/presentation/providers/lot_providers.dart';
import 'package:aqua_gestion/features/stocks/domain/entities/stock_produit_entity.dart';
import 'package:aqua_gestion/features/stocks/presentation/providers/stock_providers.dart';
import 'package:aqua_gestion/features/stocks/presentation/screens/stock_detail_screen.dart';
import 'package:aqua_gestion/core/site/site_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final userAsync = ref.watch(authStateChangesProvider);
    final user = userAsync.value;
    ref.watch(selectedSiteProvider);

    final activities = ref.watch(getActivitiesStreamProvider).value ?? const [];
    final lots = ref.watch(lotsStreamProvider).value ?? const [];
    final produits =
        ref.watch(getStockProduitsStreamProvider).value ?? const [];

    final now = DateTime.now();
    final activitesDuJour = activities.where((a) {
      final h = a.heurePrevue;
      return a.status != ActivityStatus.annulee &&
          h.year == now.year &&
          h.month == now.month &&
          h.day == now.day;
    }).toList();
    final realiseesDuJour = activitesDuJour
        .where((a) => a.status == ActivityStatus.realisee)
        .length;
    final pourcentageRealise = activitesDuJour.isEmpty
        ? 0
        : (realiseesDuJour / activitesDuJour.length * 100).round();

    final enRetard = activities.where((a) => a.estEnRetard).toList();

    final lotsActifs = lots.where((l) => l.isActif).toList();
    final totalAnimaux = lotsActifs.fold<int>(
      0,
      (sum, l) => sum + l.effectifActuel,
    );

    final alertesStock = produits
        .where(
          (p) =>
              p.niveauAlerte != NiveauAlerte.normal || p.estPerissableBientot,
        )
        .toList();

    final preuvesAVerifier = activities.where((a) => a.preuveAVerifier).toList()
      ..sort(
        (a, b) => (b.dateRealisation ?? b.heurePrevue).compareTo(
          a.dateRealisation ?? a.heurePrevue,
        ),
      );

    final aTraiter = <_ATraiterItem>[
      for (final a in enRetard.take(2)) _ATraiterItem.activite(a),
      for (final a in preuvesAVerifier.take(2)) _ATraiterItem.preuve(a),
      for (final p in alertesStock.take(2)) _ATraiterItem.stock(p),
    ].take(4).toList();

    return Scaffold(
      backgroundColor: AppColors.bgCanvas,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
          children: [
            _HomeHeader(nomPatron: user?.nom),
            const SizedBox(height: 16),
            _StatsGrid(
              activitesDuJourTotal: activitesDuJour.length,
              activitesDuJourRealisees: realiseesDuJour,
              pourcentageRealise: pourcentageRealise,
              enRetardCount: enRetard.length,
              lotsActifsCount: lotsActifs.length,
              totalAnimaux: totalAnimaux,
              alertesStockCount: alertesStock.length,
            ),
            const SizedBox(height: 20),
            const _ATraiterHeader(),
            const SizedBox(height: 12),
            if (aTraiter.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 8),
                child: Text(
                  'Rien à traiter pour le moment.',
                  style: TextStyle(
                    fontFamily: AppTextStyles.fontFamily,
                    color: AppColors.textSecondary,
                  ),
                ),
              )
            else
              for (final item in aTraiter) ...[
                _ATraiterCard(item: item),
                const SizedBox(height: 10),
              ],
          ],
        ),
      ),
    );
  }
}

class _ATraiterItem {
  const _ATraiterItem._({
    required this.icon,
    required this.iconBg,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  factory _ATraiterItem.activite(ActivityEntity activite) {
    final retard = activite.estEnRetard
        ? DateTime.now().difference(activite.heurePrevue).inMinutes
        : 0;
    return _ATraiterItem._(
      icon: Icons.warning_rounded,
      iconBg: AppColors.bgDangerSubtle,
      iconColor: AppColors.iconDanger,
      title: '${activite.titre} en retard de $retard min',
      subtitle: [
        activite.agentNom,
        activite.lieu,
      ].where((s) => s.isNotEmpty).join(' · '),
      onTap: (context) {
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (context) => ActivityDetailScreen(activityId: activite.id),
          ),
        );
      },
    );
  }

  factory _ATraiterItem.preuve(ActivityEntity activite) {
    return _ATraiterItem._(
      icon: Icons.photo_camera_outlined,
      iconBg: AppColors.bgInfoSubtle,
      iconColor: AppColors.textInfo,
      title: 'Preuve à vérifier : ${activite.titre}',
      subtitle:
          '${activite.agentNom} · ${activite.dateRealisation == null ? '' : 'faite à ${activite.dateRealisation!.hour.toString().padLeft(2, '0')}:${activite.dateRealisation!.minute.toString().padLeft(2, '0')}'}',
      onTap: (context) {
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (context) => ActivityDetailScreen(activityId: activite.id),
          ),
        );
      },
    );
  }

  factory _ATraiterItem.stock(StockProduitEntity produit) {
    return _ATraiterItem._(
      icon: Icons.inventory_2_rounded,
      iconBg: AppColors.bgWarningSubtle,
      iconColor: AppColors.textWarning,
      title:
          '${produit.estSousLeSeuil ? 'Stock' : 'Péremption'} ${produit.nom} : ${produit.quantiteActuelle.toStringAsFixed(produit.quantiteActuelle % 1 == 0 ? 0 : 1)} ${produit.unite}',
      subtitle: produit.estSousLeSeuil
          ? 'Seuil minimal : ${produit.seuilAlerte.toStringAsFixed(produit.seuilAlerte % 1 == 0 ? 0 : 1)} ${produit.unite}'
          : 'Péremption proche',
      onTap: (context) {
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (context) => StockDetailScreen(produitId: produit.id),
          ),
        );
      },
    );
  }

  final IconData icon;
  final Color iconBg;
  final Color iconColor;
  final String title;
  final String subtitle;
  final void Function(BuildContext context) onTap;
}

class _HomeHeader extends StatelessWidget {
  const _HomeHeader({this.nomPatron});

  final String? nomPatron;

  @override
  Widget build(BuildContext context) {
    final displayName = (nomPatron != null && nomPatron!.trim().isNotEmpty)
        ? nomPatron!.trim()
        : 'Patron';

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Bonjour, $displayName', style: AppTextStyles.headingLg),
              const SizedBox(height: 2),
              Text(
                'Lundi 28 septembre · Ferme Aqua Douala',
                style: AppTextStyles.bodySm,
              ),
            ],
          ),
        ),
        const SizedBox(width: 12),
        _NotificationButton(onTap: () {}),
      ],
    );
  }
}

class _NotificationButton extends StatelessWidget {
  const _NotificationButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: 'Notifications',
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(999),
        child: Container(
          width: 44,
          height: 44,
          alignment: Alignment.center,
          decoration: const BoxDecoration(
            color: AppColors.bgSurface,
            shape: BoxShape.circle,
          ),
          child: const Icon(
            Icons.notifications_outlined,
            color: AppColors.textPrimary,
            size: 20,
          ),
        ),
      ),
    );
  }
}

class _StatsGrid extends StatelessWidget {
  const _StatsGrid({
    required this.activitesDuJourTotal,
    required this.activitesDuJourRealisees,
    required this.pourcentageRealise,
    required this.enRetardCount,
    required this.lotsActifsCount,
    required this.totalAnimaux,
    required this.alertesStockCount,
  });

  final int activitesDuJourTotal;
  final int activitesDuJourRealisees;
  final int pourcentageRealise;
  final int enRetardCount;
  final int lotsActifsCount;
  final int totalAnimaux;
  final int alertesStockCount;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Column(
            children: [
              _StatCard(
                title: 'Activités du jour',
                value: '$activitesDuJourRealisees / $activitesDuJourTotal',
                footer: '$pourcentageRealise % réalisées',
                footerColor: AppColors.textSuccess,
              ),
              const SizedBox(height: 12),
              _StatCard(
                title: 'Cycles actifs',
                value: '$lotsActifsCount',
                footer: '$totalAnimaux animaux',
                footerColor: AppColors.textSecondary,
              ),
            ],
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            children: [
              _StatCard(
                title: 'En retard',
                value: '$enRetardCount',
                footer: enRetardCount == 0 ? 'Aucune' : 'À relancer',
                footerColor: AppColors.textDanger,
              ),
              const SizedBox(height: 12),
              _StatCard(
                title: 'Alertes stock',
                value: '$alertesStockCount',
                footer: alertesStockCount == 0
                    ? 'Rien à signaler'
                    : 'À vérifier',
                footerColor: AppColors.textWarning,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.title,
    required this.value,
    required this.footer,
    required this.footerColor,
  });

  final String title;
  final String value;
  final String footer;
  final Color footerColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.bgSurface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.borderDefault),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: AppTextStyles.bodySm),
          const SizedBox(height: 6),
          Text(value, style: AppTextStyles.headingLg),
          const SizedBox(height: 4),
          Text(
            footer,
            style: AppTextStyles.bodySm.copyWith(
              color: footerColor,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _ATraiterHeader extends StatelessWidget {
  const _ATraiterHeader();

  @override
  Widget build(BuildContext context) {
    return const Text('À traiter', style: AppTextStyles.headingMd);
  }
}

class _ATraiterCard extends StatelessWidget {
  const _ATraiterCard({required this.item});

  final _ATraiterItem item;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () => item.onTap(context),
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppColors.bgSurface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.borderDefault),
        ),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: item.iconBg,
                shape: BoxShape.circle,
              ),
              child: Icon(item.icon, color: item.iconColor, size: 20),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(item.title, style: AppTextStyles.bodyMdMedium),
                  const SizedBox(height: 2),
                  Text(item.subtitle, style: AppTextStyles.bodySm),
                ],
              ),
            ),
            const Icon(
              Icons.chevron_right_rounded,
              color: AppColors.textSecondary,
            ),
          ],
        ),
      ),
    );
  }
}
