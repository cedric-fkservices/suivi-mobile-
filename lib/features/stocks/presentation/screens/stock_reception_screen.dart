import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/utils/date_heure.dart';
import '../../../../core/widgets/required_label.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../domain/entities/stock_mouvement_entity.dart';
import '../providers/stock_providers.dart';

class StockReceptionScreen extends ConsumerStatefulWidget {
  const StockReceptionScreen({required this.produitId, super.key});

  final String produitId;

  @override
  ConsumerState<StockReceptionScreen> createState() =>
      _StockReceptionScreenState();
}

class _StockReceptionScreenState extends ConsumerState<StockReceptionScreen> {
  final _formKey = GlobalKey<FormState>();
  final _fournisseurController = TextEditingController();
  final _quantiteController = TextEditingController();
  final _prixUnitaireController = TextEditingController();
  final _numeroLotController = TextEditingController();

  DateTime? _dateExpiration;
  DateTime _dateReception = DateTime.now();
  String? _siteId;
  bool _fournisseurPreRempli = false;
  bool _prixPreRempli = false;

  static const _mois = [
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

  @override
  void dispose() {
    _fournisseurController.dispose();
    _quantiteController.dispose();
    _prixUnitaireController.dispose();
    _numeroLotController.dispose();
    super.dispose();
  }

  Future<void> _pickDateExpiration() async {
    final result = await showDatePicker(
      context: context,
      initialDate:
          _dateExpiration ?? DateTime.now().add(const Duration(days: 180)),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365 * 3)),
    );
    if (result != null) setState(() => _dateExpiration = result);
  }

  void _onValider() async {
    if (_formKey.currentState!.validate()) {
      FocusScope.of(context).unfocus();

      final success = await ref
          .read(stockControllerProvider.notifier)
          .createMouvement(
            produitId: widget.produitId,
            type: TypeMouvement.entree,
            quantite: double.parse(
              _quantiteController.text.trim().replaceAll(',', '.'),
            ),
            prixUnitaire: double.tryParse(
              _prixUnitaireController.text.trim().replaceAll(',', '.'),
            ),
            numeroLotFournisseur: _numeroLotController.text.trim().isEmpty
                ? null
                : _numeroLotController.text.trim(),
            dateExpiration: _dateExpiration,
            siteId: _siteId,
            dateMouvement: _dateReception,
          );

      if (success && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Réception enregistrée avec succès !'),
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
    if (produit != null) {
      if (!_fournisseurPreRempli) {
        _fournisseurController.text = produit.fournisseur;
        _fournisseurPreRempli = true;
      }
      if (!_prixPreRempli && produit.prixMoyenUnitaire > 0) {
        _prixUnitaireController.text = produit.prixMoyenUnitaire
            .toStringAsFixed(0);
        _prixPreRempli = true;
      }
    }

    final quantite = double.tryParse(
      _quantiteController.text.trim().replaceAll(',', '.'),
    );
    final prixUnitaire = double.tryParse(
      _prixUnitaireController.text.trim().replaceAll(',', '.'),
    );
    final montantTotal = (quantite != null && prixUnitaire != null)
        ? quantite * prixUnitaire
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
                      'Réception de stock',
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
                      const _FieldLabel('Produit'),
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
                      const SizedBox(height: 12),
                      const _FieldLabel('Fournisseur', required: true),
                      const SizedBox(height: 6),
                      TextFormField(
                        controller: _fournisseurController,
                        decoration: const InputDecoration(
                          hintText: 'AgroFeed Douala',
                        ),
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return 'Veuillez entrer un fournisseur';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 12),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                _FieldLabel(
                                  'Quantité${produit != null ? ' (${produit.unite})' : ''}',
                                  required: true,
                                ),
                                const SizedBox(height: 6),
                                TextFormField(
                                  controller: _quantiteController,
                                  keyboardType:
                                      const TextInputType.numberWithOptions(
                                        decimal: true,
                                      ),
                                  decoration: const InputDecoration(
                                    hintText: '200',
                                  ),
                                  onChanged: (_) => setState(() {}),
                                  validator: (value) {
                                    if (value == null ||
                                        double.tryParse(
                                              value.trim().replaceAll(',', '.'),
                                            ) ==
                                            null) {
                                      return 'Nombre requis';
                                    }
                                    return null;
                                  },
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const _FieldLabel(
                                  'Prix unitaire (FCFA)',
                                  required: true,
                                ),
                                const SizedBox(height: 6),
                                TextFormField(
                                  controller: _prixUnitaireController,
                                  keyboardType:
                                      const TextInputType.numberWithOptions(
                                        decimal: true,
                                      ),
                                  decoration: const InputDecoration(
                                    hintText: '850',
                                  ),
                                  onChanged: (_) => setState(() {}),
                                  validator: (value) {
                                    if (value == null ||
                                        double.tryParse(
                                              value.trim().replaceAll(',', '.'),
                                            ) ==
                                            null) {
                                      return 'Nombre requis';
                                    }
                                    return null;
                                  },
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      const _FieldLabel('N° de lot fournisseur (optionnel)'),
                      const SizedBox(height: 6),
                      TextFormField(
                        controller: _numeroLotController,
                        decoration: const InputDecoration(hintText: '2411'),
                      ),
                      const SizedBox(height: 12),
                      const _FieldLabel('Date de péremption (optionnel)'),
                      const SizedBox(height: 6),
                      _SelectorField(
                        value: _dateExpiration == null
                            ? 'Sélectionner'
                            : _formatDate(_dateExpiration!),
                        onTap: _pickDateExpiration,
                      ),
                      if ((produit?.parSite.length ?? 0) > 1) ...[
                        const SizedBox(height: 12),
                        DropdownButtonFormField<String>(
                          initialValue: _siteId,
                          decoration: const InputDecoration(
                            labelText: 'Site qui reçoit',
                          ),
                          hint: const Text(
                            'Site choisi en haut de l’application',
                          ),
                          items: [
                            for (final s in produit!.parSite)
                              DropdownMenuItem(
                                value: s.siteId,
                                child: Text(s.site),
                              ),
                          ],
                          onChanged: (v) => setState(() => _siteId = v),
                        ),
                      ],
                      const SizedBox(height: 12),
                      ChampDateHeure(
                        libelle: 'Reçu le',
                        valeur: _dateReception,
                        onChanged: (d) => setState(() => _dateReception = d),
                      ),
                      const SizedBox(height: 16),
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: AppColors.bgPrimarySubtle,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'Montant total',
                                    style: TextStyle(
                                      fontFamily: AppTextStyles.fontFamily,
                                      fontSize: 12,
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                  if (quantite != null && prixUnitaire != null)
                                    Text(
                                      '${quantite % 1 == 0 ? quantite.toInt() : quantite} ${produit?.unite ?? ''} × ${prixUnitaire.toStringAsFixed(0)} FCFA',
                                      style: const TextStyle(
                                        fontFamily: AppTextStyles.fontFamily,
                                        fontSize: 11,
                                        color: AppColors.textSecondary,
                                      ),
                                    ),
                                ],
                              ),
                            ),
                            Text(
                              montantTotal == null
                                  ? '—'
                                  : '${montantTotal.toStringAsFixed(0)} FCFA',
                              style: const TextStyle(
                                fontFamily: AppTextStyles.fontFamily,
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: AppColors.textAccent,
                              ),
                            ),
                          ],
                        ),
                      ),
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
                      : const Text('Valider la réception'),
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
