import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/widgets/required_label.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../domain/entities/stock_produit_entity.dart';
import '../providers/stock_providers.dart';

class CreateStockProduitScreen extends ConsumerStatefulWidget {
  const CreateStockProduitScreen({super.key});

  @override
  ConsumerState<CreateStockProduitScreen> createState() =>
      _CreateStockProduitScreenState();
}

class _CreateStockProduitScreenState
    extends ConsumerState<CreateStockProduitScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nomController = TextEditingController();
  final _quantiteController = TextEditingController();
  final _seuilController = TextEditingController();
  final _fournisseurController = TextEditingController();
  final _prixController = TextEditingController();
  final _poidsController = TextEditingController(
    text: poidsSacParDefautKg.toStringAsFixed(0),
  );

  CategorieProduit _categorie = CategorieProduit.aliments;
  String? _unite = 'sac';
  DateTime? _dateExpiration;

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
    _nomController.dispose();
    _quantiteController.dispose();
    _seuilController.dispose();
    _fournisseurController.dispose();
    _prixController.dispose();
    _poidsController.dispose();
    super.dispose();
  }

  /// Une unité qui n'est pas elle-même un poids : son poids sert à sortir les rations du stock (25 kg pour un sac).
  bool get _demandePoids => _unite != null && !['kg', 'g'].contains(_unite);

  Future<void> _pickUnite() async {
    final selected = await showModalBottomSheet<String>(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final unite in unitesProduit.entries)
              ListTile(
                title: Text(unite.value),
                onTap: () => Navigator.of(context).pop(unite.key),
              ),
          ],
        ),
      ),
    );
    if (selected != null) {
      setState(() {
        _unite = selected;
        _poidsController.text = selected == 'sac'
            ? poidsSacParDefautKg.toStringAsFixed(0)
            : '';
      });
    }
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

  void _onCreer() async {
    if (_unite == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Veuillez sélectionner une unité.')),
      );
      return;
    }

    if (_formKey.currentState!.validate()) {
      FocusScope.of(context).unfocus();

      final success = await ref
          .read(stockControllerProvider.notifier)
          .createProduit(
            nom: _nomController.text.trim(),
            categorie: _categorie,
            quantiteActuelle: double.parse(
              _quantiteController.text.trim().replaceAll(',', '.'),
            ),
            unite: _unite!,
            seuilAlerte: double.parse(
              _seuilController.text.trim().replaceAll(',', '.'),
            ),
            fournisseur: _fournisseurController.text.trim(),
            prixMoyenUnitaire: double.parse(
              _prixController.text.trim().replaceAll(',', '.'),
            ),
            dateExpirationProche: _dateExpiration,
            poidsUnitaireKg: _demandePoids
                ? double.tryParse(
                    _poidsController.text.trim().replaceAll(',', '.'),
                  )
                : null,
          );

      if (success && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Produit créé avec succès !'),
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

    final controllerState = ref.watch(stockControllerProvider);
    final isLoading = controllerState.isLoading;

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
                      'Nouveau produit',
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
                      const _FieldLabel('Nom du produit', required: true),
                      const SizedBox(height: 6),
                      TextFormField(
                        controller: _nomController,
                        decoration: const InputDecoration(
                          hintText: 'Aliment 4mm',
                        ),
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return 'Requis';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 12),
                      const _FieldLabel('Catégorie', required: true),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          for (final categorie in CategorieProduit.values)
                            _CategorieChip(
                              label: categorie.label,
                              isActive: _categorie == categorie,
                              onTap: () =>
                                  setState(() => _categorie = categorie),
                            ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const _FieldLabel(
                                  'Quantité initiale',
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
                                const _FieldLabel('Unité', required: true),
                                const SizedBox(height: 6),
                                _SelectorField(
                                  value: _unite == null
                                      ? 'Sélectionner'
                                      : unitesProduit[_unite] ?? _unite!,
                                  onTap: _pickUnite,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      if (_demandePoids) ...[
                        const SizedBox(height: 12),
                        _FieldLabel(
                          'Poids d’un ${unitesProduit[_unite]?.toLowerCase() ?? _unite} (kg)',
                        ),
                        const SizedBox(height: 6),
                        TextFormField(
                          controller: _poidsController,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          decoration: const InputDecoration(
                            hintText: '25',
                            helperText:
                                'Sert à sortir les rations (en kg) du stock.',
                          ),
                        ),
                      ],
                      const SizedBox(height: 12),
                      const _FieldLabel("Seuil d'alerte", required: true),
                      const SizedBox(height: 6),
                      TextFormField(
                        controller: _seuilController,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: const InputDecoration(hintText: '25'),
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
                      const _FieldLabel(
                        'Prix moyen unitaire (FCFA)',
                        required: true,
                      ),
                      const SizedBox(height: 6),
                      TextFormField(
                        controller: _prixController,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: const InputDecoration(hintText: '850'),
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
                      const SizedBox(height: 12),
                      const _FieldLabel('Date de péremption (optionnel)'),
                      const SizedBox(height: 6),
                      _SelectorField(
                        value: _dateExpiration == null
                            ? 'Sélectionner'
                            : _formatDate(_dateExpiration!),
                        onTap: _pickDateExpiration,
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
                  onPressed: isLoading ? null : _onCreer,
                  child: isLoading
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: AppColors.textInverse,
                          ),
                        )
                      : const Text('Créer le produit'),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CategorieChip extends StatelessWidget {
  const _CategorieChip({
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
