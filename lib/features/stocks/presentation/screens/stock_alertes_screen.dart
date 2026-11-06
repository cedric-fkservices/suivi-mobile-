import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../domain/entities/stock_produit_entity.dart';
import '../providers/stock_providers.dart';
import 'stock_detail_screen.dart';
import 'stock_reception_screen.dart';

enum _AlerteTab { seuilBas, peremption }

String _formatNombre(double value) {
  return value % 1 == 0 ? value.toInt().toString() : value.toStringAsFixed(1);
}

class StockAlertesScreen extends ConsumerStatefulWidget {
  const StockAlertesScreen({super.key});

  @override
  ConsumerState<StockAlertesScreen> createState() => _StockAlertesScreenState();
}

class _StockAlertesScreenState extends ConsumerState<StockAlertesScreen> {
  _AlerteTab _tab = _AlerteTab.seuilBas;

  @override
  Widget build(BuildContext context) {
    final stockProduitAsync = ref.watch(getStockProduitsStreamProvider);

    return Scaffold(
      backgroundColor: AppColors.bgCanvas,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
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
                      'Alertes de stock',
                      style: TextStyle(
                        fontFamily: AppTextStyles.fontFamily,
                        fontSize: 17,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: stockProduitAsync.when(
                data: (produits) {
                  final seuilBas = produits
                      .where((p) => p.niveauAlerte != NiveauAlerte.normal)
                      .toList();
                  final peremption = produits
                      .where((p) => p.estPerissableBientot)
                      .toList();
                  final visibles = _tab == _AlerteTab.seuilBas
                      ? seuilBas
                      : peremption;

                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        child: _SegmentedTabs(
                          tab: _tab,
                          seuilBasCount: seuilBas.length,
                          peremptionCount: peremption.length,
                          onChanged: (tab) => setState(() => _tab = tab),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Expanded(
                        child: visibles.isEmpty
                            ? const Center(
                                child: Text(
                                  'Aucune alerte dans cette catégorie.',
                                  style: TextStyle(
                                    fontFamily: AppTextStyles.fontFamily,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                              )
                            : ListView.separated(
                                padding: const EdgeInsets.fromLTRB(
                                  20,
                                  0,
                                  20,
                                  12,
                                ),
                                itemCount: visibles.length,
                                separatorBuilder: (context, index) =>
                                    const SizedBox(height: 12),
                                itemBuilder: (context, index) => _AlerteCard(
                                  produit: visibles[index],
                                  tab: _tab,
                                ),
                              ),
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
                        child: _InfoFooter(),
                      ),
                    ],
                  );
                },
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (error, stack) => Center(
                  child: Text(
                    'Erreur : $error',
                    style: const TextStyle(color: AppColors.textDanger),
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

class _SegmentedTabs extends StatelessWidget {
  const _SegmentedTabs({
    required this.tab,
    required this.seuilBasCount,
    required this.peremptionCount,
    required this.onChanged,
  });

  final _AlerteTab tab;
  final int seuilBasCount;
  final int peremptionCount;
  final ValueChanged<_AlerteTab> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: AppColors.bgNeutralSubtle,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        children: [
          Expanded(
            child: _SegmentButton(
              label: 'Seuil bas ($seuilBasCount)',
              isActive: tab == _AlerteTab.seuilBas,
              onTap: () => onChanged(_AlerteTab.seuilBas),
            ),
          ),
          Expanded(
            child: _SegmentButton(
              label: 'Péremption ($peremptionCount)',
              isActive: tab == _AlerteTab.peremption,
              onTap: () => onChanged(_AlerteTab.peremption),
            ),
          ),
        ],
      ),
    );
  }
}

class _SegmentButton extends StatelessWidget {
  const _SegmentButton({
    required this.label,
    required this.isActive,
    required this.onTap,
  });

  final String label;
  final bool isActive;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: isActive ? AppColors.bgSurface : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontFamily: AppTextStyles.fontFamily,
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: isActive ? AppColors.textPrimary : AppColors.textSecondary,
          ),
        ),
      ),
    );
  }
}

class _AlerteCard extends StatelessWidget {
  const _AlerteCard({required this.produit, required this.tab});

  final StockProduitEntity produit;
  final _AlerteTab tab;

  (String, Color, Color) get _badge {
    switch (produit.niveauAlerte) {
      case NiveauAlerte.critique:
        return ('Critique', AppColors.bgDangerSubtle, AppColors.textDanger);
      case NiveauAlerte.bas:
        return ('Bas', AppColors.bgWarningSubtle, AppColors.textWarning);
      case NiveauAlerte.normal:
        return ('', AppColors.bgSurface, AppColors.textSecondary);
    }
  }

  String get _sousTitre {
    if (tab == _AlerteTab.peremption && produit.dateExpirationProche != null) {
      final jours = produit.dateExpirationProche!
          .difference(DateTime.now())
          .inDays;
      return jours <= 0
          ? 'Expire aujourd\'hui'
          : 'Expire dans $jours jour${jours > 1 ? 's' : ''}';
    }
    return '${_formatNombre(produit.quantiteActuelle)} ${produit.unite} restants · seuil ${_formatNombre(produit.seuilAlerte)}';
  }

  @override
  Widget build(BuildContext context) {
    final (badgeLabel, badgeBg, badgeFg) = _badge;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.bgSurface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.borderDefault),
      ),
      child: Padding(
        padding: const EdgeInsets.all(15),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: AppColors.bgWarningSubtle,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.warning_amber_rounded,
                    size: 18,
                    color: AppColors.textWarning,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        produit.nom,
                        style: const TextStyle(
                          fontFamily: AppTextStyles.fontFamily,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        _sousTitre,
                        style: const TextStyle(
                          fontFamily: AppTextStyles.fontFamily,
                          fontSize: 11,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                if (badgeLabel.isNotEmpty)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: badgeBg,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      badgeLabel,
                      style: TextStyle(
                        fontFamily: AppTextStyles.fontFamily,
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                        color: badgeFg,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (context) =>
                              StockDetailScreen(produitId: produit.id),
                        ),
                      );
                    },
                    child: const Text('Voir le produit'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (context) =>
                              StockReceptionScreen(produitId: produit.id),
                        ),
                      );
                    },
                    child: const Text('Réapprovisionner'),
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

class _InfoFooter extends StatelessWidget {
  const _InfoFooter();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.bgNeutralSubtle,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.access_time_rounded,
            size: 16,
            color: AppColors.iconNeutral,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'Les alertes de péremption se déclenchent 30 jours avant la date limite.',
              style: AppTextStyles.bodySm,
            ),
          ),
        ],
      ),
    );
  }
}
