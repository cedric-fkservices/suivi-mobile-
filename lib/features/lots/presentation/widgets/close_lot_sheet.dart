import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/widgets/required_label.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../domain/entities/lot_entity.dart';
import '../providers/lot_providers.dart';

class CloseLotSheet extends ConsumerStatefulWidget {
  const CloseLotSheet({required this.lot, this.affectation, super.key});

  final LotEntity lot;

  /// Bac récolté ; sans bac, c'est tout le cycle qui est clôturé.
  final LotAffectation? affectation;

  @override
  ConsumerState<CloseLotSheet> createState() => _CloseLotSheetState();
}

class _CloseLotSheetState extends ConsumerState<CloseLotSheet> {
  late final TextEditingController _effectifFinalController =
      TextEditingController(
        text: (widget.affectation?.effectifActuel ?? widget.lot.effectifActuel)
            .toString(),
      );

  @override
  void dispose() {
    _effectifFinalController.dispose();
    super.dispose();
  }

  double get _tauxMortalite {
    final effectifFinal = int.tryParse(_effectifFinalController.text.trim());
    final depart =
        widget.affectation?.effectifActuel ?? widget.lot.effectifInitial;
    if (effectifFinal == null || depart == 0) return 0;
    final pertes = depart - effectifFinal;
    return (pertes / depart) * 100;
  }

  Future<void> _onConfirmerCloture() async {
    final effectifFinal = int.tryParse(_effectifFinalController.text.trim());
    if (effectifFinal == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Veuillez entrer un effectif valide.')),
      );
      return;
    }

    final success = await ref
        .read(lotControllerProvider.notifier)
        .closeLot(
          id: widget.lot.id,
          effectifFinal: effectifFinal,
          affectationId: widget.affectation?.id,
        );

    if (success && mounted) {
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            widget.affectation == null
                ? 'Cycle ${widget.lot.code} clôturé.'
                : '${widget.affectation!.emplacementNom} récolté.',
          ),
          backgroundColor: AppColors.textSuccess,
        ),
      );
    } else if (mounted) {
      final error = ref.read(lotControllerProvider).error;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error?.toString() ?? 'Erreur inconnue.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isLoading = ref.watch(lotControllerProvider).isLoading;

    return Padding(
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 24,
        bottom: MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.warning_amber_rounded,
                color: AppColors.textWarning,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  widget.affectation == null
                      ? 'Clôturer le cycle ${widget.lot.code} ?'
                      : 'Récolter ${widget.affectation!.emplacementNom} ?',
                  style: const TextStyle(
                    fontFamily: AppTextStyles.fontFamily,
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          DecoratedBox(
            decoration: BoxDecoration(
              color: AppColors.bgCanvas,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
              child: Column(
                children: [
                  Row(
                    children: [
                      const Expanded(
                        child: Text.rich(
                          TextSpan(
                            text: 'Effectif final',
                            children: [requiredStar],
                          ),
                          style: TextStyle(
                            fontFamily: AppTextStyles.fontFamily,
                            fontSize: 13,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ),
                      SizedBox(
                        width: 90,
                        child: TextField(
                          controller: _effectifFinalController,
                          keyboardType: TextInputType.number,
                          textAlign: TextAlign.end,
                          onChanged: (_) => setState(() {}),
                          decoration: const InputDecoration(
                            isDense: true,
                            suffixText: 'animaux',
                          ),
                        ),
                      ),
                    ],
                  ),
                  const Divider(height: 1, color: AppColors.borderDefault),
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 9),
                    child: Row(
                      children: [
                        const Expanded(
                          child: Text(
                            'Mortalité totale',
                            style: TextStyle(
                              fontFamily: AppTextStyles.fontFamily,
                              fontSize: 13,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ),
                        Text(
                          '${_tauxMortalite.toStringAsFixed(1)} %',
                          style: const TextStyle(
                            fontFamily: AppTextStyles.fontFamily,
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            widget.affectation == null
                ? 'Action définitive : ${widget.lot.emplacementNom} sera libéré et '
                      'le cycle passera en statut « Clôturé ».'
                : 'Action définitive : ${widget.affectation!.emplacementNom} sera libéré. '
                      'Le cycle se clôture avec son dernier bac.',
            style: const TextStyle(
              fontFamily: AppTextStyles.fontFamily,
              fontSize: 12,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 20),
          ElevatedButton(
            onPressed: isLoading ? null : _onConfirmerCloture,
            child: isLoading
                ? const SizedBox(
                    height: 20,
                    width: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: AppColors.textInverse,
                    ),
                  )
                : const Text('Clôturer le cycle'),
          ),
          const SizedBox(height: 8),
          OutlinedButton(
            onPressed: isLoading ? null : () => Navigator.of(context).pop(),
            child: const Text('Annuler'),
          ),
        ],
      ),
    );
  }
}
