import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/required_label.dart';
import '../../domain/entities/lot_entity.dart';
import '../providers/lot_providers.dart';

class AjusterEffectifSheet extends ConsumerStatefulWidget {
  const AjusterEffectifSheet({required this.lot, super.key});

  final LotEntity lot;

  @override
  ConsumerState<AjusterEffectifSheet> createState() =>
      _AjusterEffectifSheetState();
}

class _AjusterEffectifSheetState extends ConsumerState<AjusterEffectifSheet> {
  late final TextEditingController _effectifController = TextEditingController(
    text: widget.lot.effectifActuel.toString(),
  );
  final TextEditingController _motifController = TextEditingController();

  @override
  void dispose() {
    _effectifController.dispose();
    _motifController.dispose();
    super.dispose();
  }

  int? get _nouvelEffectif => int.tryParse(_effectifController.text.trim());

  String get _consequence {
    final nouveau = _nouvelEffectif;
    if (nouveau == null) return '';
    final ecart = nouveau - widget.lot.effectifActuel;
    if (ecart == 0) return 'Aucun changement.';
    if (ecart < 0) {
      return '${-ecart} poisson(s) en moins : enregistré comme mortalité.';
    }
    return "$ecart poisson(s) en plus : ajouté à l'effectif de départ du cycle.";
  }

  Future<void> _enregistrer() async {
    final nouveau = _nouvelEffectif;
    if (nouveau == null || nouveau < 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Veuillez entrer un effectif valide.')),
      );
      return;
    }

    final erreur = await ref
        .read(lotControllerProvider.notifier)
        .ajusterEffectif(
          id: widget.lot.id,
          effectif: nouveau,
          motif: _motifController.text,
        );
    if (!mounted) return;

    if (erreur == null) {
      ref.invalidate(lotByIdProvider(widget.lot.id));
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Effectif mis à jour : $nouveau poissons.'),
          backgroundColor: AppColors.textSuccess,
        ),
      );
    } else {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(erreur)));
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
          Text(
            "Nombre de poissons du cycle ${widget.lot.code}",
            style: const TextStyle(
              fontFamily: AppTextStyles.fontFamily,
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Effectif suivi : ${widget.lot.effectifActuel}',
            style: const TextStyle(
              fontFamily: AppTextStyles.fontFamily,
              fontSize: 12,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 20),
          TextField(
            controller: _effectifController,
            keyboardType: TextInputType.number,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              label: const Text.rich(
                TextSpan(text: 'Nombre de poissons', children: [requiredStar]),
              ),
              suffixText: 'poissons',
            ),
          ),
          const SizedBox(height: 6),
          Text(
            _consequence,
            style: const TextStyle(
              fontFamily: AppTextStyles.fontFamily,
              fontSize: 12,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _motifController,
            maxLength: 255,
            decoration: const InputDecoration(
              labelText: 'Motif (facultatif)',
              hintText: 'Recomptage, poissons ajoutés…',
            ),
          ),
          const SizedBox(height: 12),
          ElevatedButton(
            onPressed: isLoading ? null : _enregistrer,
            child: isLoading
                ? const SizedBox(
                    height: 20,
                    width: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: AppColors.textInverse,
                    ),
                  )
                : const Text('Enregistrer'),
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
