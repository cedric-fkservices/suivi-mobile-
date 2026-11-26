import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/widgets/required_label.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../domain/entities/location_entity.dart';
import '../providers/location_providers.dart';

class CreateLocationScreen extends ConsumerStatefulWidget {
  const CreateLocationScreen({this.location, super.key});

  final LocationEntity? location;

  @override
  ConsumerState<CreateLocationScreen> createState() =>
      _CreateLocationScreenState();
}

class _CreateLocationScreenState extends ConsumerState<CreateLocationScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nomController = TextEditingController();
  final _capaciteController = TextEditingController();
  final _volumeController = TextEditingController();
  final _descriptionController = TextEditingController();

  LocationType? _type;
  bool _disponiblePourNouveauLot = true;

  bool get _modification => widget.location != null;

  @override
  void initState() {
    super.initState();
    final l = widget.location;
    if (l != null) {
      _nomController.text = l.nom;
      _capaciteController.text = '${l.capaciteMax}';
      _volumeController.text = l.volumeMetresCubes.toString();
      _descriptionController.text = l.description;
      _type = l.type;
      _disponiblePourNouveauLot = l.disponiblePourNouveauLot;
    }
  }

  @override
  void dispose() {
    _nomController.dispose();
    _capaciteController.dispose();
    _volumeController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  void _onCreateLocation() async {
    if (_type == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Choisissez un type d\'emplacement.')),
      );
      return;
    }
    if (_formKey.currentState!.validate()) {
      FocusScope.of(context).unfocus();

      final controller = ref.read(locationControllerProvider.notifier);
      final capacite = int.parse(_capaciteController.text.trim());
      final volume = double.parse(
        _volumeController.text.trim().replaceAll(',', '.'),
      );
      final success = _modification
          ? await controller.updateLocation(
              id: widget.location!.id,
              nom: _nomController.text.trim(),
              type: _type!,
              capaciteMax: capacite,
              volumeMetresCubes: volume,
              description: _descriptionController.text.trim(),
            )
          : await controller.createLocation(
              nom: _nomController.text.trim(),
              type: _type!,
              capaciteMax: capacite,
              volumeMetresCubes: volume,
              description: _descriptionController.text.trim(),
              disponiblePourNouveauLot: _disponiblePourNouveauLot,
            );

      if (success && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              _modification
                  ? 'Emplacement modifié.'
                  : 'Emplacement créé avec succès !',
            ),
            backgroundColor: AppColors.textSuccess,
          ),
        );
        Navigator.of(context).pop();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<AsyncValue<void>>(locationControllerProvider, (previous, next) {
      if (next.hasError) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(next.error.toString()),
            backgroundColor: Theme.of(context).colorScheme.error,
          ),
        );
      }
    });

    final locationState = ref.watch(locationControllerProvider);
    final isLoading = locationState.isLoading;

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
                      _modification
                          ? "Modifier l'emplacement"
                          : 'Nouvel emplacement',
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
                      const _FieldLabel("Nom de l'emplacement", required: true),
                      const SizedBox(height: 6),
                      TextFormField(
                        controller: _nomController,
                        decoration: const InputDecoration(hintText: 'Bac 6'),
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return 'Veuillez entrer un nom';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 12),
                      const _FieldLabel('Type', required: true),
                      const SizedBox(height: 6),
                      ref
                          .watch(locationTypesProvider)
                          .when(
                            loading: () => const LinearProgressIndicator(),
                            error: (e, _) => Text('Types indisponibles : $e'),
                            data: (types) => types.isEmpty
                                ? const Text(
                                    'Aucun type : ajoutez-en depuis le site web (« Types d\'emplacement »).',
                                  )
                                : Wrap(
                                    spacing: 8,
                                    runSpacing: 8,
                                    children: [
                                      for (final type in {...types, ?_type})
                                        _TypeChip(
                                          label: type.label,
                                          isActive: _type == type,
                                          onTap: () =>
                                              setState(() => _type = type),
                                        ),
                                    ],
                                  ),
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
                                  'Capacité max',
                                  required: true,
                                ),
                                const SizedBox(height: 6),
                                TextFormField(
                                  controller: _capaciteController,
                                  keyboardType: TextInputType.number,
                                  decoration: const InputDecoration(
                                    hintText: '2 500',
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
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const _FieldLabel(
                                  'Volume (m³)',
                                  required: true,
                                ),
                                const SizedBox(height: 6),
                                TextFormField(
                                  controller: _volumeController,
                                  keyboardType:
                                      const TextInputType.numberWithOptions(
                                        decimal: true,
                                      ),
                                  decoration: const InputDecoration(
                                    hintText: '12',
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
                      const _FieldLabel('Description', required: true),
                      const SizedBox(height: 6),
                      TextFormField(
                        controller: _descriptionController,
                        minLines: 3,
                        maxLines: 3,
                        decoration: const InputDecoration(
                          hintText: 'Bac béton, côté sud…',
                        ),
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return 'Veuillez entrer une description';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.bgSurface,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: AppColors.borderDefault),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Text(
                                    'Disponible pour un nouveau cycle',
                                    style: TextStyle(
                                      fontFamily: AppTextStyles.fontFamily,
                                      fontSize: 13,
                                      fontWeight: FontWeight.w500,
                                      color: AppColors.textPrimary,
                                    ),
                                  ),
                                  const Text(
                                    'Visible dans « Démarrer un cycle »',
                                    style: TextStyle(
                                      fontFamily: AppTextStyles.fontFamily,
                                      fontSize: 11,
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Switch(
                              value: _disponiblePourNouveauLot,
                              onChanged: (value) => setState(
                                () => _disponiblePourNouveauLot = value,
                              ),
                              activeTrackColor: AppColors.bgPrimary,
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
                  onPressed: isLoading ? null : _onCreateLocation,
                  child: isLoading
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: AppColors.textInverse,
                          ),
                        )
                      : const Text("Enregistrer l'emplacement"),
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

class _TypeChip extends StatelessWidget {
  const _TypeChip({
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
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: isActive ? AppColors.bgPrimary : AppColors.bgSurface,
          borderRadius: BorderRadius.circular(10),
          border: isActive ? null : Border.all(color: AppColors.borderDefault),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontFamily: AppTextStyles.fontFamily,
            fontSize: 13,
            fontWeight: FontWeight.w500,
            color: isActive ? AppColors.textInverse : AppColors.textSecondary,
          ),
        ),
      ),
    );
  }
}
