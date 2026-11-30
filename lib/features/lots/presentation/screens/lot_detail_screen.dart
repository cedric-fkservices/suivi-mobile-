import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../domain/entities/lot_entity.dart';
import '../providers/lot_providers.dart';
import '../widgets/affecter_sheet.dart';
import '../widgets/ajuster_effectif_sheet.dart';
import '../widgets/close_lot_sheet.dart';
import '../widgets/croissance_section.dart';
import '../../../patron/presentation/historique_screen.dart';
import '../../../patron/presentation/ventes_screen.dart';
import 'lot_calibrage_screen.dart';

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

String _formatDate(DateTime date) =>
    '${date.day} ${_mois[date.month - 1]} ${date.year}';

class LotDetailScreen extends ConsumerWidget {
  const LotDetailScreen({required this.lotId, super.key});

  final String lotId;

  (String, Color, Color) _badge(LotEntity lot) {
    return lot.isActif
        ? ('Actif', AppColors.bgSuccessSubtle, AppColors.textSuccess)
        : ('Clôturé', AppColors.bgNeutralSubtle, AppColors.textSecondary);
  }

  Future<void> _confirmerSuppression(
    BuildContext context,
    WidgetRef ref,
    LotEntity lot,
  ) async {
    final confirme = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Supprimer le cycle ${lot.code} ?'),
        content: const Text(
          "À réserver à un cycle saisi par erreur. Un cycle qui a déjà des "
          'activités ou des mouvements de stock doit être clôturé.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Annuler'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: TextButton.styleFrom(foregroundColor: AppColors.textDanger),
            child: const Text('Supprimer'),
          ),
        ],
      ),
    );
    if (confirme != true || !context.mounted) return;

    final erreur = await ref
        .read(lotControllerProvider.notifier)
        .deleteLot(lot.id);
    if (!context.mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(erreur ?? 'Cycle ${lot.code} supprimé.')),
    );
    if (erreur == null) Navigator.of(context).maybePop();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lotAsync = ref.watch(lotByIdProvider(lotId));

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
                      lotAsync.value == null
                          ? 'Détail du cycle'
                          : 'Cycle ${lotAsync.value!.code}',
                      style: const TextStyle(
                        fontFamily: AppTextStyles.fontFamily,
                        fontSize: 17,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                  if (lotAsync.value != null)
                    PopupMenuButton<String>(
                      tooltip: 'Actions',
                      icon: const Icon(
                        Icons.more_vert,
                        color: AppColors.textPrimary,
                      ),
                      onSelected: (_) =>
                          _confirmerSuppression(context, ref, lotAsync.value!),
                      itemBuilder: (context) => const [
                        PopupMenuItem(
                          value: 'supprimer',
                          child: Text(
                            'Supprimer (saisi par erreur)',
                            style: TextStyle(color: AppColors.textDanger),
                          ),
                        ),
                      ],
                    ),
                ],
              ),
            ),
            Expanded(
              child: lotAsync.when(
                data: (lot) => _DetailBody(lot: lot, badge: _badge(lot)),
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
            lotAsync.maybeWhen(
              data: (lot) => lot.isActif && lot.affectations.length <= 1
                  ? _ActionBar(lot: lot)
                  : const SizedBox.shrink(),
              orElse: () => const SizedBox.shrink(),
            ),
          ],
        ),
      ),
    );
  }
}

class _DetailBody extends StatelessWidget {
  const _DetailBody({required this.lot, required this.badge});

  final LotEntity lot;
  final (String, Color, Color) badge;

  @override
  Widget build(BuildContext context) {
    final (badgeLabel, badgeBg, badgeFg) = badge;
    final progression = lot.effectifInitial == 0
        ? 0.0
        : lot.effectifActuel / lot.effectifInitial;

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
                    children: [
                      Expanded(
                        child: Text(
                          '${lot.espece} · ${lot.filiere}',
                          style: const TextStyle(
                            fontFamily: AppTextStyles.fontFamily,
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ),
                      _Badge(label: badgeLabel, bg: badgeBg, fg: badgeFg),
                    ],
                  ),
                  const SizedBox(height: 16),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(999),
                    child: LinearProgressIndicator(
                      value: progression.clamp(0, 1),
                      minHeight: 8,
                      backgroundColor: AppColors.bgNeutralSubtle,
                      valueColor: const AlwaysStoppedAnimation(
                        AppColors.bgPrimary,
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        '${lot.effectifActuel} / ${lot.effectifInitial} animaux',
                        style: const TextStyle(
                          fontFamily: AppTextStyles.fontFamily,
                          fontSize: 12,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      Text(
                        'Mortalité ${lot.tauxMortalite.toStringAsFixed(1)} %',
                        style: TextStyle(
                          fontFamily: AppTextStyles.fontFamily,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: lot.tauxMortalite > 0
                              ? AppColors.textDanger
                              : AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          _BacsSection(lot: lot),
          const SizedBox(height: 16),
          CroissanceSection(lotId: lot.id),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => HistoriqueScreen.cycle(
                    lotId: lot.id,
                    titre: 'Historique · ${lot.code}',
                  ),
                ),
              ),
              icon: const Icon(Icons.history, size: 20),
              label: const Text('Historique et bilan du cycle'),
            ),
          ),
          if (lot.isActif) ...[
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () {
                  showModalBottomSheet(
                    context: context,
                    isScrollControlled: true,
                    builder: (context) => AjusterEffectifSheet(lot: lot),
                  );
                },
                icon: const Icon(Icons.edit_outlined, size: 20),
                label: const Text("Modifier le nombre de poissons"),
              ),
            ),
          ],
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
                  _InfoRow(
                    label: lot.affectations.length > 1 ? 'Bacs' : 'Bac',
                    value: lot.affectations.isEmpty
                        ? (lot.emplacementNom.isEmpty
                              ? 'Aucun pour l\'instant'
                              : lot.emplacementNom)
                        : lot.affectations
                              .map((a) => a.emplacementNom)
                              .join(', '),
                  ),
                  const Divider(height: 1, color: AppColors.borderDefault),
                  _InfoRow(label: 'Fournisseur', value: lot.fournisseur),
                  const Divider(height: 1, color: AppColors.borderDefault),
                  _InfoRow(
                    label: 'Mise en place',
                    value: _formatDate(lot.dateDebut),
                  ),
                  const Divider(height: 1, color: AppColors.borderDefault),
                  _InfoRow(
                    label: 'Poids moyen initial',
                    value: '${lot.poidsMoyenInitial.toStringAsFixed(0)} g',
                  ),
                  const Divider(height: 1, color: AppColors.borderDefault),
                  _InfoRow(
                    label: "Coût d'achat",
                    value: '${lot.coutAchatFcfa.toStringAsFixed(0)} FCFA',
                  ),
                  if (lot.dateCloture != null) ...[
                    const Divider(height: 1, color: AppColors.borderDefault),
                    _InfoRow(
                      label: 'Clôturé le',
                      value: _formatDate(lot.dateCloture!),
                    ),
                  ],
                ],
              ),
            ),
          ),
          if (lot.parentNom != null || lot.enfants.isNotEmpty) ...[
            const SizedBox(height: 16),
            _Filiation(lot: lot),
          ],
        ],
      ),
    );
  }
}

class _BacsSection extends StatelessWidget {
  const _BacsSection({required this.lot});

  final LotEntity lot;

  @override
  Widget build(BuildContext context) {
    if (lot.affectations.isEmpty && lot.effectifNonAffecte == 0) {
      return const SizedBox.shrink();
    }
    const nom = TextStyle(
      fontFamily: AppTextStyles.fontFamily,
      fontSize: 14,
      fontWeight: FontWeight.w600,
      color: AppColors.textPrimary,
    );
    const detail = TextStyle(
      fontFamily: AppTextStyles.fontFamily,
      fontSize: 12,
      color: AppColors.textSecondary,
    );

    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: DecoratedBox(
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
              const Text('Bacs du cycle', style: nom),
              for (final bac in lot.affectations) ...[
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(child: Text(bac.emplacementNom, style: nom)),
                    Text(
                      '${bac.effectifActuel} / ${bac.effectifInitial} poissons',
                      style: detail,
                    ),
                  ],
                ),
                if (lot.isActif)
                  Wrap(
                    spacing: 8,
                    children: [
                      if (bac.effectifActuel > 0)
                        TextButton.icon(
                          onPressed: () => Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (context) => LotCalibrageScreen(
                                lot: lot,
                                affectation: bac,
                              ),
                            ),
                          ),
                          icon: const Icon(Icons.call_split, size: 18),
                          label: const Text('Calibrer / trier'),
                        ),
                      TextButton.icon(
                        onPressed: () => ouvrirVente(
                          context,
                          affectationId: bac.id,
                        ),
                        icon: const Icon(Icons.inventory_2_outlined, size: 18),
                        label: const Text('Récolter / vendre'),
                      ),
                    ],
                  ),
              ],
              if (lot.isActif && lot.effectifNonAffecte > 0) ...[
                const SizedBox(height: 12),
                Text(
                  '${lot.effectifNonAffecte} poisson(s) sans bac',
                  style: const TextStyle(
                    fontFamily: AppTextStyles.fontFamily,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textWarning,
                  ),
                ),
                const SizedBox(height: 6),
                OutlinedButton.icon(
                  onPressed: () => showModalBottomSheet(
                    context: context,
                    isScrollControlled: true,
                    builder: (context) => AffecterSheet(lot: lot),
                  ),
                  icon: const Icon(Icons.add_home_work_outlined, size: 20),
                  label: const Text('Affecter à un bac'),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _Filiation extends StatelessWidget {
  const _Filiation({required this.lot});

  final LotEntity lot;

  @override
  Widget build(BuildContext context) {
    const titre = TextStyle(
      fontFamily: AppTextStyles.fontFamily,
      fontSize: 13,
      fontWeight: FontWeight.w600,
      color: AppColors.textPrimary,
    );
    const detail = TextStyle(
      fontFamily: AppTextStyles.fontFamily,
      fontSize: 13,
      color: AppColors.textSecondary,
    );

    return DecoratedBox(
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
            const Text('Calibrage', style: titre),
            if (lot.parentNom != null) ...[
              const SizedBox(height: 8),
              Text(
                lot.calibreLe == null
                    ? 'Issu du calibrage de ${lot.parentNom}'
                    : 'Issu du calibrage de ${lot.parentNom}, le ${_formatDate(lot.calibreLe!)}',
                style: detail,
              ),
            ],
            if (lot.enfants.isNotEmpty) ...[
              const SizedBox(height: 12),
              const Text('Cycles issus de ce cycle', style: titre),
              const SizedBox(height: 6),
              for (final enfant in lot.enfants)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Text(
                    '${enfant.nom} · ${enfant.emplacementNom} · ${enfant.effectifActuel} / ${enfant.effectifInitial} animaux'
                    '${enfant.statut == LotStatus.cloture ? ' · clôturé' : ''}',
                    style: detail,
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }
}

class _ActionBar extends StatelessWidget {
  const _ActionBar({required this.lot});

  final LotEntity lot;

  @override
  Widget build(BuildContext context) {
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
              child: OutlinedButton(
                onPressed: () {
                  showModalBottomSheet(
                    context: context,
                    isScrollControlled: true,
                    builder: (context) => CloseLotSheet(lot: lot),
                  );
                },
                child: const Text('Clôturer le cycle'),
              ),
            ),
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
