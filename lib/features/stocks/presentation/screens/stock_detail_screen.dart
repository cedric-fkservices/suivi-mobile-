import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers/api_providers.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/utils/date_heure.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/form_dialog.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../lots/presentation/providers/lot_providers.dart';
import '../../domain/entities/stock_mouvement_entity.dart';
import '../../domain/entities/stock_produit_entity.dart';
import '../providers/stock_providers.dart';
import 'stock_reception_screen.dart';
import 'stock_sortie_screen.dart';

const _mois = [
  'janv.',
  'févr.',
  'mars',
  'avr.',
  'mai',
  'juin',
  'juil.',
  'août',
  'sept.',
  'oct.',
  'nov.',
  'déc.',
];

String _formatDateCourte(DateTime date) =>
    '${date.day} ${_mois[date.month - 1]}';

String _formatDateLongue(DateTime date) =>
    '${date.day} ${_mois[date.month - 1]} ${date.year}';

String _formatNombre(double value) {
  return value % 1 == 0 ? value.toInt().toString() : value.toStringAsFixed(1);
}

class StockDetailScreen extends ConsumerWidget {
  const StockDetailScreen({required this.produitId, super.key});

  final String produitId;

  (String, Color, Color) _badge(StockProduitEntity produit) {
    switch (produit.niveauAlerte) {
      case NiveauAlerte.critique:
        return ('Critique', AppColors.bgDangerSubtle, AppColors.textDanger);
      case NiveauAlerte.bas:
        return ('Bas', AppColors.bgWarningSubtle, AppColors.textWarning);
      case NiveauAlerte.normal:
        return ('Normal', AppColors.bgSuccessSubtle, AppColors.textSuccess);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final produitAsync = ref.watch(stockProduitByIdProvider(produitId));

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
                  Expanded(
                    child: Text(
                      produitAsync.value?.nom ?? 'Détail produit',
                      style: const TextStyle(
                        fontFamily: AppTextStyles.fontFamily,
                        fontSize: 17,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: null,
                    icon: const Icon(
                      Icons.edit_outlined,
                      color: AppColors.textSecondary,
                    ),
                    tooltip: 'Modifier (bientôt disponible)',
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(
                      minWidth: 44,
                      minHeight: 44,
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: produitAsync.when(
                data: (produit) =>
                    _DetailBody(produit: produit, badge: _badge(produit)),
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (error, stack) => Center(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Text(
                      'Erreur : $error',
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: AppColors.textDanger),
                    ),
                  ),
                ),
              ),
            ),
            produitAsync.maybeWhen(
              data: (produit) => _ActionBar(produit: produit),
              orElse: () => const SizedBox.shrink(),
            ),
          ],
        ),
      ),
    );
  }
}

class _DetailBody extends ConsumerWidget {
  const _DetailBody({required this.produit, required this.badge});

  final StockProduitEntity produit;
  final (String, Color, Color) badge;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final (badgeLabel, badgeBg, badgeFg) = badge;
    final mouvementsAsync = ref.watch(
      stockMouvementsStreamProvider(produit.id),
    );
    final lotsAsync = ref.watch(lotsStreamProvider);

    String lotLabel(String? lotId) {
      if (lotId == null) return '';
      final lots = lotsAsync.value;
      if (lots == null) return 'Cycle';
      for (final lot in lots) {
        if (lot.id == lotId) return 'Cycle ${lot.code}';
      }
      return 'Cycle';
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          DecoratedBox(
            decoration: BoxDecoration(
              color: AppColors.bgSurface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.borderDefault),
            ),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Stock actuel',
                              style: TextStyle(
                                fontFamily: AppTextStyles.fontFamily,
                                fontSize: 13,
                                color: AppColors.textSecondary,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              produit.quantiteLisible.isNotEmpty
                                  ? produit.quantiteLisible
                                  : '${_formatNombre(produit.quantiteActuelle)} ${produit.unite}',
                              style: const TextStyle(
                                fontFamily: AppTextStyles.fontFamily,
                                fontSize: 22,
                                fontWeight: FontWeight.bold,
                                color: AppColors.textPrimary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      _Badge(label: badgeLabel, bg: badgeBg, fg: badgeFg),
                    ],
                  ),
                  const SizedBox(height: 10),
                  const Divider(height: 1, color: AppColors.borderDefault),
                  const SizedBox(height: 10),
                  Text(
                    "Seuil d'alerte : ${_formatNombre(produit.seuilAlerte)} ${produit.unite}",
                    style: const TextStyle(
                      fontFamily: AppTextStyles.fontFamily,
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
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
                  _InfoRow(label: 'Fournisseur', value: produit.fournisseur),
                  const Divider(height: 1, color: AppColors.borderDefault),
                  _InfoRow(
                    label: 'Prix moyen',
                    value:
                        '${_formatNombre(produit.prixMoyenUnitaire)} FCFA / ${produit.unite}',
                  ),
                  const Divider(height: 1, color: AppColors.borderDefault),
                  _InfoRow(
                    label: 'Péremption la plus proche',
                    value: produit.dateExpirationProche == null
                        ? '—'
                        : _formatDateLongue(produit.dateExpirationProche!),
                  ),
                ],
              ),
            ),
          ),
          if (produit.parSite.length > 1) ...[
            const SizedBox(height: 16),
            _Carte(
              titre: 'Par site',
              lignes: [
                for (final s in produit.parSite) (s.site, s.quantiteLisible),
              ],
            ),
          ],
          if (produit.arrivages.isNotEmpty) ...[
            const SizedBox(height: 16),
            _Carte(
              titre: 'En stock, par achat (sort en premier ce qui périme le plus tôt)',
              lignes: [
                for (final a in produit.arrivages)
                  (
                    '${produit.parSite.length > 1 ? '${a.site} · ' : ''}${a.quantiteLisible}',
                    a.dateExpiration == null
                        ? 'sans péremption'
                        : '${a.perimeBientot ? '⚠ ' : ''}périme le ${_formatDateLongue(a.dateExpiration!)}',
                  ),
              ],
            ),
          ],
          const SizedBox(height: 16),
          const Text(
            'Derniers mouvements',
            style: TextStyle(
              fontFamily: AppTextStyles.fontFamily,
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          mouvementsAsync.when(
            data: (mouvements) {
              if (mouvements.isEmpty) {
                return const Padding(
                  padding: EdgeInsets.symmetric(vertical: 16),
                  child: Text(
                    'Aucun mouvement enregistré pour ce produit.',
                    style: TextStyle(
                      fontFamily: AppTextStyles.fontFamily,
                      fontSize: 13,
                      color: AppColors.textSecondary,
                    ),
                  ),
                );
              }
              return Column(
                children: [
                  for (final mouvement in mouvements) ...[
                    _MouvementCard(
                      mouvement: mouvement,
                      produit: produit,
                      lotLabel: lotLabel,
                    ),
                    const SizedBox(height: 10),
                  ],
                ],
              );
            },
            loading: () => const Padding(
              padding: EdgeInsets.symmetric(vertical: 16),
              child: Center(child: CircularProgressIndicator()),
            ),
            error: (error, stack) => Text(
              'Erreur : $error',
              style: const TextStyle(color: AppColors.textDanger),
            ),
          ),
        ],
      ),
    );
  }
}

class _MouvementCard extends StatelessWidget {
  const _MouvementCard({
    required this.mouvement,
    required this.produit,
    required this.lotLabel,
  });

  final StockMouvementEntity mouvement;
  final StockProduitEntity produit;
  final String Function(String?) lotLabel;

  @override
  Widget build(BuildContext context) {
    final estEntree = mouvement.estEntree;
    final signe = estEntree ? '+' : '−';
    final titre =
        '${mouvement.libelle ?? (estEntree ? 'Entrée' : 'Sortie')} · $signe${_formatNombre(mouvement.quantite)} ${produit.unite}';
    final origine = mouvement.transfert || mouvement.lotDestinataireId == null
        ? (mouvement.motif ?? (estEntree ? produit.fournisseur : ''))
        : lotLabel(mouvement.lotDestinataireId);
    final sousTitre = [
      if (origine.isNotEmpty) origine,
      if (mouvement.site != null) mouvement.site!,
      _formatDateCourte(mouvement.dateMouvement),
    ].join(' · ');

    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.bgSurface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.borderDefault),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              alignment: Alignment.center,
              decoration: const BoxDecoration(
                color: AppColors.bgNeutralSubtle,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.inventory_2_outlined,
                size: 18,
                color: AppColors.iconNeutral,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    titre,
                    style: const TextStyle(
                      fontFamily: AppTextStyles.fontFamily,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    sousTitre,
                    style: const TextStyle(
                      fontFamily: AppTextStyles.fontFamily,
                      fontSize: 11,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ActionBar extends ConsumerWidget {
  const _ActionBar({required this.produit});

  final StockProduitEntity produit;

  Future<StockParSite?> _choisirSite(
    BuildContext context,
    String titre,
    List<StockParSite> sites,
  ) => showModalBottomSheet<StockParSite>(
    context: context,
    builder: (context) => SafeArea(
      child: ListView(
        shrinkWrap: true,
        children: [
          ListTile(title: Text(titre)),
          for (final site in sites)
            ListTile(
              title: Text(site.site),
              subtitle: Text(site.quantiteLisible),
              onTap: () => Navigator.of(context).pop(site),
            ),
        ],
      ),
    ),
  );

  Future<void> _transferer(BuildContext context, WidgetRef ref) async {
    final depart = await _choisirSite(
      context,
      'Transférer depuis quel site ?',
      produit.parSite.where((s) => s.quantite > 0).toList(),
    );
    if (depart == null || !context.mounted) return;

    final arrivee = await _choisirSite(
      context,
      'Vers quel site ?',
      produit.parSite.where((s) => s.siteId != depart.siteId).toList(),
    );
    if (arrivee == null || !context.mounted) return;

    final values = await showFormDialog(
      context,
      title: 'Quantité à transférer (${produit.unite})',
      fields: const [
        DialogField('Quantité', keyboard: TextInputType.number),
        DialogField('Motif (facultatif)', required: false),
      ],
      confirmLabel: 'Suivant',
    );
    if (values == null || !context.mounted) return;

    final date = await choisirDateHeure(context);
    if (date == null || !context.mounted) return;

    final client = ref.read(apiClientProvider);
    try {
      await client.post(
        '/stocks-produits/${produit.id}/transfert',
        body: {
          'site_depart_id': int.parse(depart.siteId),
          'site_arrivee_id': int.parse(arrivee.siteId),
          'quantite': double.parse(values[0].replaceAll(',', '.')),
          if (values[1].trim().isNotEmpty) 'motif': values[1].trim(),
          'date_mouvement': dateHeureLocale(date),
        },
      );
      client.notifyChanged(ApiResources.stocks);
      ref.invalidate(stockProduitByIdProvider(produit.id));
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Transféré de ${depart.site} vers ${arrivee.site}.'),
        ),
      );
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final plusieursSites = produit.parSite.length > 1;

    return DecoratedBox(
      decoration: const BoxDecoration(
        color: AppColors.bgSurface,
        border: Border(top: BorderSide(color: AppColors.borderDefault)),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
        child: Column(
          children: [
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (context) =>
                          StockReceptionScreen(produitId: produit.id),
                    ),
                  );
                },
                child: const Text('Réceptionner'),
              ),
            ),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton(
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (context) =>
                          StockSortieScreen(produitId: produit.id),
                    ),
                  );
                },
                child: const Text('Sortir du stock'),
              ),
            ),
            if (plusieursSites) ...[
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton(
                  onPressed: () => _transferer(context, ref),
                  child: const Text('Transférer vers un autre site'),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _Carte extends StatelessWidget {
  const _Carte({required this.titre, required this.lignes});

  final String titre;
  final List<(String, String)> lignes;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.bgSurface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.borderDefault),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              titre,
              style: const TextStyle(
                fontFamily: AppTextStyles.fontFamily,
                fontSize: 13,
                fontWeight: FontWeight.bold,
                color: AppColors.textPrimary,
              ),
            ),
            for (final (gauche, droite) in lignes)
              _InfoRow(label: gauche, value: droite),
          ],
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 9),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: const TextStyle(
                fontFamily: AppTextStyles.fontFamily,
                fontSize: 13,
                color: AppColors.textSecondary,
              ),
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
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge({required this.label, required this.bg, required this.fg});

  final String label;
  final Color bg;
  final Color fg;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontFamily: AppTextStyles.fontFamily,
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: fg,
        ),
      ),
    );
  }
}
