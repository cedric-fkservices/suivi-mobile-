import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/utils/date_heure.dart';
import '../../../../core/widgets/required_label.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../lots/domain/entities/lot_entity.dart';
import '../../../lots/presentation/providers/lot_providers.dart';
import '../../domain/entities/stock_mouvement_entity.dart';
import '../providers/stock_providers.dart';

const _motifsDisponibles = ['Alimentation', 'Traitement', 'Perte', 'Autre'];

String _formatNombre(double value) {
  return value % 1 == 0 ? value.toInt().toString() : value.toStringAsFixed(1);
}

class StockSortieScreen extends ConsumerStatefulWidget {
  const StockSortieScreen({required this.produitId, super.key});

  final String produitId;

  @override
  ConsumerState<StockSortieScreen> createState() => _StockSortieScreenState();
}

class _StockSortieScreenState extends ConsumerState<StockSortieScreen> {
  final _formKey = GlobalKey<FormState>();
  final _quantiteController = TextEditingController();

  String? _lotDestinataireId;
  String? _lotDestinataireLabel;
  String? _motif;
  String? _siteId;
  DateTime _date = DateTime.now();

  @override
  void dispose() {
    _quantiteController.dispose();
    super.dispose();
  }

  Future<void> _pickLotDestinataire() async {
    List<LotEntity> lots;
    try {
      lots = await ref.read(lotsStreamProvider.future);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Erreur en chargeant les cycles : $e')),
      );
      return;
    }
    final actifs = lots.where((l) => l.isActif).toList();

    if (!mounted) return;

    final selected = await showModalBottomSheet<LotEntity>(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final lot in actifs)
              ListTile(
                title: Text(lot.code),
                subtitle: Text(lot.emplacementNom),
                onTap: () => Navigator.of(context).pop(lot),
              ),
            if (actifs.isEmpty)
              const Padding(
                padding: EdgeInsets.all(20),
                child: Text('Aucun cycle actif disponible.'),
              ),
          ],
        ),
      ),
    );

    if (selected != null) {
      setState(() {
        _lotDestinataireId = selected.id;
        _lotDestinataireLabel = '${selected.code} · ${selected.emplacementNom}';
      });
    }
  }

  Future<void> _pickMotif() async {
    final selected = await showModalBottomSheet<String>(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final motif in _motifsDisponibles)
              ListTile(
                title: Text(motif),
                onTap: () => Navigator.of(context).pop(motif),
              ),
          ],
        ),
      ),
    );
    if (selected != null) setState(() => _motif = selected);
  }

  void _onValider() async {
    if (_lotDestinataireId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Veuillez sélectionner un cycle destinataire.'),
        ),
      );
      return;
    }
    if (_motif == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Veuillez sélectionner un motif.')),
      );
      return;
    }

    if (_formKey.currentState!.validate()) {
      FocusScope.of(context).unfocus();

      final success = await ref
          .read(stockControllerProvider.notifier)
          .createMouvement(
            produitId: widget.produitId,
            type: TypeMouvement.sortie,
            quantite: double.parse(
              _quantiteController.text.trim().replaceAll(',', '.'),
            ),
            lotDestinataireId: _lotDestinataireId,
            motif: _motif,
            siteId: _siteId,
            dateMouvement: _date,
          );

      if (success && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Sortie enregistrée avec succès !'),
            backgroundColor: AppColors.textSuccess,
          ),
        );
        Navigator.of(context).pop();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<AsyncValue<void>>(stockControllerProvider, (previous, next) {
      if (next.hasError) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(next.error.toString()),
            backgroundColor: Theme.of(context).colorScheme.error,
          ),
        );
      }
    });

    final produitAsync = ref.watch(stockProduitByIdProvider(widget.produitId));
    final controllerState = ref.watch(stockControllerProvider);
    final isLoading = controllerState.isLoading;
    final produit = produitAsync.value;

    final quantite = double.tryParse(
      _quantiteController.text.trim().replaceAll(',', '.'),
    );
    final resteApres = (produit != null && quantite != null)
        ? produit.quantiteActuelle - quantite
        : null;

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
                      'Sortie de stock',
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
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const _FieldLabel('Produit', required: true),
                      const SizedBox(height: 6),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppColors.bgNeutralSubtle,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: AppColors.borderDefault),
                        ),
                        child: Text(
                          produit?.nom ?? '…',
                          style: const TextStyle(
                            fontFamily: AppTextStyles.fontFamily,
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ),
                      if (produit != null) ...[
                        const SizedBox(height: 4),
                        Text(
                          'Disponible : ${produit.quantiteLisible.isNotEmpty ? produit.quantiteLisible : '${_formatNombre(produit.quantiteActuelle)} ${produit.unite}'}',
                          style: const TextStyle(
                            fontFamily: AppTextStyles.fontFamily,
                            fontSize: 11,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                      const SizedBox(height: 12),
                      const _FieldLabel('Cycle destinataire', required: true),
                      const SizedBox(height: 6),
                      _SelectorField(
                        value: _lotDestinataireLabel ?? 'Sélectionner',
                        onTap: _pickLotDestinataire,
                      ),
                      const SizedBox(height: 12),
                      const _FieldLabel('Motif', required: true),
                      const SizedBox(height: 6),
                      _SelectorField(
                        value: _motif ?? 'Sélectionner',
                        onTap: _pickMotif,
                      ),
                      if ((produit?.parSite.length ?? 0) > 1) ...[
                        const SizedBox(height: 12),
                        DropdownButtonFormField<String>(
                          initialValue: _siteId,
                          decoration: const InputDecoration(
                            labelText: 'Sortir du stock de',
                          ),
                          hint: const Text(
                            'Site choisi en haut de l’application',
                          ),
                          items: [
                            for (final s in produit!.parSite)
                              DropdownMenuItem(
                                value: s.siteId,
                                child: Text('${s.site} (${s.quantiteLisible})'),
                              ),
                          ],
                          onChanged: (v) => setState(() => _siteId = v),
                        ),
                      ],
                      const SizedBox(height: 12),
                      ChampDateHeure(
                        libelle: 'Sorti le',
                        valeur: _date,
                        onChanged: (d) => setState(() => _date = d),
                      ),
                      const SizedBox(height: 12),
                      _FieldLabel(
                        'Quantité${produit != null ? ' (${produit.unite})' : ''}',
                        required: true,
                      ),
                      const SizedBox(height: 6),
                      TextFormField(
                        controller: _quantiteController,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: const InputDecoration(hintText: '8'),
                        onChanged: (_) => setState(() {}),
                        validator: (value) {
                          final parsed = double.tryParse(
                            (value ?? '').trim().replaceAll(',', '.'),
                          );
                          if (parsed == null) return 'Nombre requis';
                          if (produit != null &&
                              parsed > produit.quantiteActuelle) {
                            return 'Quantité supérieure au stock disponible';
                          }
                          return null;
                        },
                      ),
                      if (resteApres != null &&
                          produit != null &&
                          resteApres >= 0) ...[
                        const SizedBox(height: 16),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            color: resteApres < produit.seuilAlerte
                                ? AppColors.bgWarningSubtle
                                : AppColors.bgNeutralSubtle,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                resteApres < produit.seuilAlerte
                                    ? Icons.warning_amber_rounded
                                    : Icons.info_outline,
                                size: 16,
                                color: resteApres < produit.seuilAlerte
                                    ? AppColors.textWarning
                                    : AppColors.iconNeutral,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  resteApres < produit.seuilAlerte
                                      ? "Il restera ${_formatNombre(resteApres)} ${produit.unite}, sous le seuil d'alerte de ${_formatNombre(produit.seuilAlerte)} ${produit.unite}."
                                      : 'Il restera ${_formatNombre(resteApres)} ${produit.unite} après cette sortie.',
                                  style: AppTextStyles.bodySm.copyWith(
                                    color: resteApres < produit.seuilAlerte
                                        ? AppColors.textWarning
                                        : AppColors.textSecondary,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
            DecoratedBox(
              decoration: const BoxDecoration(
                color: AppColors.bgSurface,
                border: Border(top: BorderSide(color: AppColors.borderDefault)),
              ),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
                child: ElevatedButton(
                  onPressed: isLoading ? null : _onValider,
                  child: isLoading
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: AppColors.textInverse,
                          ),
                        )
                      : const Text('Valider la sortie'),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FieldLabel extends StatelessWidget {
  const _FieldLabel(this.text, {this.required = false});

  final String text;
  final bool required;

  @override
  Widget build(BuildContext context) {
    return Text.rich(
      TextSpan(text: text, children: [if (required) requiredStar]),
      style: const TextStyle(
        fontFamily: AppTextStyles.fontFamily,
        fontSize: 12,
        fontWeight: FontWeight.w500,
        color: AppColors.textSecondary,
      ),
    );
  }
}

class _SelectorField extends StatelessWidget {
  const _SelectorField({required this.value, required this.onTap});

  final String value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppColors.bgSurface,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: AppColors.borderDefault),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                value,
                style: const TextStyle(
                  fontFamily: AppTextStyles.fontFamily,
                  fontSize: 14,
                  color: AppColors.textPrimary,
                ),
              ),
            ),
            const Icon(
              Icons.chevron_right,
              size: 16,
              color: AppColors.textSecondary,
            ),
          ],
        ),
      ),
    );
  }
}
