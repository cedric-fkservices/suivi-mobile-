import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/widgets/required_label.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../locations/domain/entities/location_entity.dart';
import '../../domain/entities/filiere_entity.dart';
import '../../../locations/presentation/providers/location_providers.dart';
import '../providers/lot_providers.dart';

class CreateLotScreen extends ConsumerStatefulWidget {
  const CreateLotScreen({super.key});

  @override
  ConsumerState<CreateLotScreen> createState() => _CreateLotScreenState();
}

class _CreateLotScreenState extends ConsumerState<CreateLotScreen> {
  final _formKey = GlobalKey<FormState>();
  final _codeController = TextEditingController();
  final _effectifController = TextEditingController();
  final _poidsMoyenController = TextEditingController();
  final _fournisseurController = TextEditingController();
  final _coutAchatController = TextEditingController();

  FiliereEntity? _filiere;
  String? _espece;
  String? _emplacementId;
  String? _emplacementNom;
  DateTime? _dateDebut;

  @override
  void dispose() {
    _codeController.dispose();
    _effectifController.dispose();
    _poidsMoyenController.dispose();
    _fournisseurController.dispose();
    _coutAchatController.dispose();
    super.dispose();
  }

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

  String _formatDate(DateTime date) {
    return '${date.day} ${_mois[date.month - 1]} ${date.year}';
  }

  Future<void> _pickFiliere() async {
    ref.invalidate(filieresProvider);
    final selected = await showModalBottomSheet<FiliereEntity>(
      context: context,
      isScrollControlled: true,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Consumer(
              builder: (context, ref, _) => ref
                  .watch(filieresProvider)
                  .when(
                    data: (filieres) => filieres.isEmpty
                        ? const Padding(
                            padding: EdgeInsets.all(24),
                            child: Text(
                              'Aucune filière : ajoutez-en depuis le site web (« Filières & espèces »).',
                              textAlign: TextAlign.center,
                            ),
                          )
                        : Flexible(
                            child: ListView(
                              shrinkWrap: true,
                              children: [
                                for (final filiere in filieres)
                                  ListTile(
                                    title: Text(filiere.nom),
                                    subtitle: Text(
                                      '${filiere.especes.length} espèce(s)',
                                    ),
                                    onTap: () =>
                                        Navigator.of(context).pop(filiere),
                                  ),
                              ],
                            ),
                          ),
                    loading: () => const Padding(
                      padding: EdgeInsets.all(32),
                      child: CircularProgressIndicator(),
                    ),
                    error: (e, _) => Padding(
                      padding: const EdgeInsets.all(24),
                      child: Text(
                        'Impossible de charger les filières : $e',
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ),
            ),
          ],
        ),
      ),
    );
    if (selected != null && selected.id != _filiere?.id) {
      setState(() {
        _filiere = selected;
        _espece = null;
      });
    }
  }

  Future<void> _pickEspece() async {
    final filiere = _filiere;
    if (filiere == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Choisissez d'abord une filière.")),
      );
      return;
    }
    final selected = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (filiere.especes.isEmpty)
              const Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'Aucune espèce pour cette filière : ajoutez-en depuis le site web.',
                  textAlign: TextAlign.center,
                ),
              )
            else
              Flexible(
                child: ListView(
                  shrinkWrap: true,
                  children: [
                    for (final espece in filiere.especes)
                      ListTile(
                        title: Text(espece),
                        onTap: () => Navigator.of(context).pop(espece),
                      ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
    if (selected != null) setState(() => _espece = selected);
  }

  Future<void> _pickEmplacement() async {
    List<LocationEntity> locations;
    try {
      locations = await ref.read(locationsStreamProvider.future);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Erreur en chargeant les emplacements : $e')),
      );
      return;
    }
    final disponibles = locations
        .where((l) => l.disponiblePourNouveauLot)
        .toList();

    if (!mounted) return;

    final selected = await showModalBottomSheet<LocationEntity>(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final location in disponibles)
              ListTile(
                title: Text(location.nom),
                subtitle: Text(location.type.label),
                onTap: () => Navigator.of(context).pop(location),
              ),
            if (disponibles.isEmpty)
              const Padding(
                padding: EdgeInsets.all(20),
                child: Text(
                  'Aucun emplacement disponible pour un nouveau cycle.',
                ),
              ),
          ],
        ),
      ),
    );

    if (selected != null) {
      setState(() {
        _emplacementId = selected.id;
        _emplacementNom = selected.nom;
      });
    }
  }

  Future<void> _pickDateDebut() async {
    final result = await showDatePicker(
      context: context,
      initialDate: _dateDebut ?? DateTime.now(),
      firstDate: DateTime.now().subtract(const Duration(days: 365)),
      lastDate: DateTime.now().add(const Duration(days: 30)),
    );
    if (result != null) setState(() => _dateDebut = result);
  }

  void _onCreateLot() async {
    if (_filiere == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Veuillez sélectionner une filière.')),
      );
      return;
    }
    if (_espece == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Veuillez sélectionner une espèce.')),
      );
      return;
    }
    if (_emplacementId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Veuillez sélectionner un emplacement.')),
      );
      return;
    }
    if (_dateDebut == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Veuillez sélectionner la date de mise en place.'),
        ),
      );
      return;
    }

    if (_formKey.currentState!.validate()) {
      FocusScope.of(context).unfocus();

      final success = await ref
          .read(lotControllerProvider.notifier)
          .createLot(
            code: _codeController.text.trim(),
            filiere: _filiere!.nom,
            espece: _espece!,
            emplacementId: _emplacementId!,
            effectifInitial: int.parse(_effectifController.text.trim()),
            dateDebut: _dateDebut!,
            poidsMoyenInitial: double.parse(
              _poidsMoyenController.text.trim().replaceAll(',', '.'),
            ),
            fournisseur: _fournisseurController.text.trim(),
            coutAchatFcfa: double.parse(
              _coutAchatController.text.trim().replaceAll(',', '.'),
            ),
          );

      if (success && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Cycle créé avec succès !'),
            backgroundColor: AppColors.textSuccess,
          ),
        );
        Navigator.of(context).pop();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<AsyncValue<void>>(lotControllerProvider, (previous, next) {
      if (next.hasError) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(next.error.toString()),
            backgroundColor: Theme.of(context).colorScheme.error,
          ),
        );
      }
    });

    final lotState = ref.watch(lotControllerProvider);
    final isLoading = lotState.isLoading;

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
                      'Démarrer un cycle',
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
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const _FieldLabel(
                                  'Code du cycle',
                                  required: true,
                                ),
                                const SizedBox(height: 6),
                                TextFormField(
                                  controller: _codeController,
                                  decoration: const InputDecoration(
                                    hintText: 'A-017',
                                  ),
                                  validator: (value) {
                                    if (value == null || value.trim().isEmpty) {
                                      return 'Requis';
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
                                const _FieldLabel('Filière', required: true),
                                const SizedBox(height: 6),
                                _SelectorField(
                                  value: _filiere?.nom ?? 'Sélectionner',
                                  onTap: _pickFiliere,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      const _FieldLabel('Espèce', required: true),
                      const SizedBox(height: 6),
                      _SelectorField(
                        value:
                            _espece ??
                            (_filiere == null
                                ? "Choisissez d'abord une filière"
                                : 'Sélectionner'),
                        onTap: _pickEspece,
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
                                  'Emplacement',
                                  required: true,
                                ),
                                const SizedBox(height: 6),
                                _SelectorField(
                                  value: _emplacementNom ?? 'Sélectionner',
                                  onTap: _pickEmplacement,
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
                                  'Effectif initial',
                                  required: true,
                                ),
                                const SizedBox(height: 6),
                                TextFormField(
                                  controller: _effectifController,
                                  keyboardType: TextInputType.number,
                                  decoration: const InputDecoration(
                                    hintText: '2 000',
                                  ),
                                  validator: (value) {
                                    if (value == null ||
                                        int.tryParse(value.trim()) == null) {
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
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const _FieldLabel(
                                  'Mise en place',
                                  required: true,
                                ),
                                const SizedBox(height: 6),
                                _SelectorField(
                                  value: _dateDebut == null
                                      ? 'Sélectionner'
                                      : _formatDate(_dateDebut!),
                                  onTap: _pickDateDebut,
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
                                  'Poids moyen (g)',
                                  required: true,
                                ),
                                const SizedBox(height: 6),
                                TextFormField(
                                  controller: _poidsMoyenController,
                                  keyboardType:
                                      const TextInputType.numberWithOptions(
                                        decimal: true,
                                      ),
                                  decoration: const InputDecoration(
                                    hintText: '5',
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
                        ],
                      ),
                      const SizedBox(height: 12),
                      const _FieldLabel('Fournisseur', required: true),
                      const SizedBox(height: 6),
                      TextFormField(
                        controller: _fournisseurController,
                        decoration: const InputDecoration(
                          hintText: 'Écloserie de Mfou',
                        ),
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return 'Veuillez entrer un fournisseur';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 12),
                      const _FieldLabel("Coût d'achat (FCFA)", required: true),
                      const SizedBox(height: 6),
                      TextFormField(
                        controller: _coutAchatController,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: const InputDecoration(hintText: '150 000'),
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
                  onPressed: isLoading ? null : _onCreateLot,
                  child: isLoading
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: AppColors.textInverse,
                          ),
                        )
                      : const Text('Démarrer le cycle'),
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
