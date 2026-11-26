import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/required_label.dart';
import '../../../locations/domain/entities/location_entity.dart';
import '../../../locations/presentation/providers/location_providers.dart';
import '../../domain/entities/lot_entity.dart';
import '../providers/lot_providers.dart';

class AffecterSheet extends ConsumerStatefulWidget {
  const AffecterSheet({required this.lot, super.key});

  final LotEntity lot;

  @override
  ConsumerState<AffecterSheet> createState() => _AffecterSheetState();
}

class _AffecterSheetState extends ConsumerState<AffecterSheet> {
  late final TextEditingController _effectifController = TextEditingController(
    text: widget.lot.effectifNonAffecte.toString(),
  );
  String? _bacId;
  String? _bacNom;
  bool _envoi = false;

  @override
  void dispose() {
    _effectifController.dispose();
    super.dispose();
  }

  Future<void> _choisirBac() async {
    List<LocationEntity> locations;
    try {
      locations = await ref.read(locationsStreamProvider.future);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Erreur en chargeant les bacs : $e')),
      );
      return;
    }
    final libres = locations.where((l) => l.disponiblePourNouveauLot).toList();
    if (!mounted) return;

    final choisi = await showModalBottomSheet<LocationEntity>(
      context: context,
      builder: (context) => SafeArea(
        child: libres.isEmpty
            ? const Padding(
                padding: EdgeInsets.all(20),
                child: Text('Aucun bac libre disponible.'),
              )
            : ListView(
                shrinkWrap: true,
                children: [
                  for (final bac in libres)
                    ListTile(
                      title: Text(bac.nom),
                      subtitle: Text(bac.type.label),
                      onTap: () => Navigator.of(context).pop(bac),
                    ),
                ],
              ),
      ),
    );
    if (choisi != null) {
      setState(() {
        _bacId = choisi.id;
        _bacNom = choisi.nom;
      });
    }
  }

  Future<void> _enregistrer() async {
    final effectif = int.tryParse(_effectifController.text.trim());
    if (_bacId == null) {
      _message('Choisissez un bac libre.');
      return;
    }
    if (effectif == null ||
        effectif <= 0 ||
        effectif > widget.lot.effectifNonAffecte) {
      _message(
        'Indiquez entre 1 et ${widget.lot.effectifNonAffecte} poissons.',
      );
      return;
    }
    setState(() => _envoi = true);
    final erreur = await ref
        .read(lotControllerProvider.notifier)
        .affecter(
          lotId: widget.lot.id,
          emplacementId: _bacId!,
          effectif: effectif,
        );
    if (!mounted) return;
    setState(() => _envoi = false);
    if (erreur != null) {
      _message(erreur);
      return;
    }
    Navigator.of(context).pop();
    _message('$effectif poisson(s) mis dans $_bacNom.');
  }

  void _message(String texte) => ScaffoldMessenger.of(
    context,
  ).showSnackBar(SnackBar(content: Text(texte)));

  @override
  Widget build(BuildContext context) {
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
            'Affecter à un bac · ${widget.lot.code}',
            style: const TextStyle(
              fontFamily: AppTextStyles.fontFamily,
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '${widget.lot.effectifNonAffecte} poisson(s) du cycle n\'ont pas encore de bac.',
            style: const TextStyle(
              fontFamily: AppTextStyles.fontFamily,
              fontSize: 12,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 16),
          const RequiredLabel('Bac'),
          const SizedBox(height: 6),
          OutlinedButton(
            onPressed: _envoi ? null : _choisirBac,
            child: Text(_bacNom ?? 'Choisir un bac libre'),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _effectifController,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(
              label: Text.rich(
                TextSpan(text: 'Nombre de poissons', children: [requiredStar]),
              ),
              suffixText: 'poissons',
            ),
          ),
          const SizedBox(height: 16),
          ElevatedButton(
            onPressed: _envoi ? null : _enregistrer,
            child: _envoi
                ? const SizedBox(
                    height: 20,
                    width: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: AppColors.textInverse,
                    ),
                  )
                : const Text('Affecter'),
          ),
          const SizedBox(height: 8),
          OutlinedButton(
            onPressed: _envoi ? null : () => Navigator.of(context).pop(),
            child: const Text('Annuler'),
          ),
        ],
      ),
    );
  }
}
