import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../domain/entities/stock_produit_entity.dart';
import '../providers/stock_providers.dart';
import 'create_stock_produit_screen.dart';
import 'stock_alertes_screen.dart';
import 'stock_detail_screen.dart';

enum _CategorieFilter { tous, aliments, veterinaire, materiel }

class StocksScreen extends ConsumerStatefulWidget {
  const StocksScreen({super.key});

  @override
  ConsumerState<StocksScreen> createState() => _StocksScreenState();
}

class _StocksScreenState extends ConsumerState<StocksScreen> {
  _CategorieFilter _categorie = _CategorieFilter.tous;

  bool _matchCategorie(StockProduitEntity produit) {
    switch (_categorie) {
      case _CategorieFilter.tous:
        return true;
      case _CategorieFilter.aliments:
        return produit.categorie == CategorieProduit.aliments;
      case _CategorieFilter.veterinaire:
        return produit.categorie == CategorieProduit.veterinaire;
      case _CategorieFilter.materiel:
        return produit.categorie == CategorieProduit.materiel;
    }
  }

  String _alertText(int sousLeSeuil, int perissables) {
    final parts = <String>[];
    if (sousLeSeuil > 0) {
      parts.add(
        '$sousLeSeuil produit${sousLeSeuil > 1 ? 's' : ''} sous le seuil',
      );
    }
    if (perissables > 0) {
      parts.add(
        '$perissables péremption${perissables > 1 ? 's' : ''} proche${perissables > 1 ? 's' : ''}',
      );
    }
    return parts.join(' · ');
  }

  @override
  Widget build(BuildContext context) {
    final stockProduitAsync = ref.watch(getStockProduitsStreamProvider);

    return Scaffold(
      backgroundColor: AppColors.bgCanvas,
      floatingActionButton: FloatingActionButton(
        backgroundColor: AppColors.bgPrimary,
        shape: const CircleBorder(),
        onPressed: () {
          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (context) => const CreateStockProduitScreen(),
            ),
          );
        },
        child: const Icon(Icons.add, color: AppColors.textInverse),
      ),
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 10),
              child: Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Stocks',
                      style: TextStyle(
                        fontFamily: AppTextStyles.fontFamily,
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                  const Icon(
                    Icons.search,
                    size: 22,
                    color: AppColors.textPrimary,
                  ),
                  const SizedBox(width: 14),
                  const Icon(
                    Icons.filter_list,
                    size: 22,
                    color: AppColors.textPrimary,
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    _Chip(
                      label: 'Tous',
                      isActive: _categorie == _CategorieFilter.tous,
                      onTap: () =>
                          setState(() => _categorie = _CategorieFilter.tous),
                    ),
                    const SizedBox(width: 8),
                    _Chip(
                      label: 'Aliments',
                      isActive: _categorie == _CategorieFilter.aliments,
                      onTap: () => setState(
                        () => _categorie = _CategorieFilter.aliments,
                      ),
                    ),
                    const SizedBox(width: 8),
                    _Chip(
                      label: 'Vétérinaire',
                      isActive: _categorie == _CategorieFilter.veterinaire,
                      onTap: () => setState(
                        () => _categorie = _CategorieFilter.veterinaire,
                      ),
                    ),
                    const SizedBox(width: 8),
                    _Chip(
                      label: 'Matériel',
                      isActive: _categorie == _CategorieFilter.materiel,
                      onTap: () => setState(
                        () => _categorie = _CategorieFilter.materiel,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            Expanded(
              child: stockProduitAsync.when(
                data: (produits) {
                  final visibles = produits.where(_matchCategorie).toList();
                  final sousLeSeuil = produits
                      .where((p) => p.niveauAlerte != NiveauAlerte.normal)
                      .length;
                  final perissables = produits
                      .where((p) => p.estPerissableBientot)
                      .length;

                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (sousLeSeuil > 0 || perissables > 0)
                        Padding(
                          padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(12),
                            onTap: () {
                              Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (context) =>
                                      const StockAlertesScreen(),
                                ),
                              );
                            },
                            child: _AlertBanner(
                              texte: _alertText(sousLeSeuil, perissables),
                            ),
                          ),
                        ),
                      Expanded(
                        child: visibles.isEmpty
                            ? const Center(
                                child: Text(
                                  'Aucun produit trouvé.',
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
                                  90,
                                ),
                                itemCount: visibles.length,
                                separatorBuilder: (context, index) =>
                                    const SizedBox(height: 10),
                                itemBuilder: (context, index) =>
                                    _ProduitCard(produit: visibles[index]),
                              ),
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

class _Chip extends StatelessWidget {
  const _Chip({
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
      borderRadius: BorderRadius.circular(999),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: isActive ? AppColors.bgPrimary : AppColors.bgSurface,
          borderRadius: BorderRadius.circular(999),
          border: isActive ? null : Border.all(color: AppColors.borderDefault),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontFamily: AppTextStyles.fontFamily,
            fontSize: 12,
            fontWeight: FontWeight.w500,
            color: isActive ? AppColors.textInverse : AppColors.textSecondary,
          ),
        ),
      ),
    );
  }
}

class _AlertBanner extends StatelessWidget {
  const _AlertBanner({required this.texte});

  final String texte;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.bgWarningSubtle,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.warning_amber_rounded,
            size: 16,
            color: AppColors.textWarning,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              texte,
              style: AppTextStyles.bodySm.copyWith(
                color: AppColors.textWarning,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ProduitCard extends StatelessWidget {
  const _ProduitCard({required this.produit});

  final StockProduitEntity produit;

  String _formatNombre(double value) {
    return value % 1 == 0 ? value.toInt().toString() : value.toStringAsFixed(1);
  }

  String get _sousTitre {
    final dateExpiration = produit.dateExpirationProche;
    if (produit.estPerissableBientot && dateExpiration != null) {
      final jours = dateExpiration.difference(DateTime.now()).inDays;
      if (jours <= 0) return 'Expire aujourd\'hui';
      return 'Expire dans $jours jour${jours > 1 ? 's' : ''}';
    }
    return 'Seuil ${_formatNombre(produit.seuilAlerte)} ${produit.unite}';
  }

  String get _quantiteTexte =>
      '${_formatNombre(produit.quantiteActuelle)} ${produit.unite}';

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

  @override
  Widget build(BuildContext context) {
    final (badgeLabel, badgeBg, badgeFg) = _badge;

    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: () {
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (context) => StockDetailScreen(produitId: produit.id),
          ),
        );
      },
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
                    const SizedBox(height: 3),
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
              const SizedBox(width: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    _quantiteTexte,
                    style: const TextStyle(
                      fontFamily: AppTextStyles.fontFamily,
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  if (badgeLabel.isNotEmpty) ...[
                    const SizedBox(height: 4),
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
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
