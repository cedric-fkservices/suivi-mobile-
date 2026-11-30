import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/widgets/required_label.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../locations/domain/entities/location_entity.dart';
import '../../../locations/presentation/providers/location_providers.dart';
import '../../domain/entities/calibrage_repartition.dart';
import '../../domain/entities/lot_entity.dart';
import '../providers/lot_providers.dart';

class _Categorie {
  const _Categorie({
    required this.label,
    required this.badge,
    required this.suffixe,
  });

  final String label;
  final String badge;
  final String suffixe;
}

const _categories = [
  _Categorie(label: 'Petits', badge: '< 50 g', suffixe: 'P'),
  _Categorie(label: 'Moyens', badge: '50 - 100 g', suffixe: 'M'),
  _Categorie(label: 'Gros', badge: '> 100 g', suffixe: 'G'),
];

/// Tri simple : on prend une quantité dans le bac et on la met dans d'autres bacs, sans tri par taille.
const _categoriesTri = [
  _Categorie(label: 'Premier bac', badge: 'Tri', suffixe: ''),
  _Categorie(label: 'Deuxième bac', badge: 'Tri', suffixe: ''),
  _Categorie(label: 'Troisième bac', badge: 'Tri', suffixe: ''),
];

class LotCalibrageScreen extends ConsumerStatefulWidget {
  const LotCalibrageScreen({required this.lot, this.affectation, super.key});

  final LotEntity lot;

  /// Bac dont on répartit une partie des poissons vers d'autres bacs libres.
  final LotAffectation? affectation;

  @override
  ConsumerState<LotCalibrageScreen> createState() => _LotCalibrageScreenState();
}

class _LotCalibrageScreenState extends ConsumerState<LotCalibrageScreen> {
  final List<TextEditingController> _effectifControllers = [
    TextEditingController(),
    TextEditingController(),
    TextEditingController(),
  ];
  final _resteCompteController = TextEditingController();
  bool _tri = false;

  List<_Categorie> get _liste => _tri ? _categoriesTri : _categories;
  final List<String?> _destinationIds = [null, null, null];
  final List<String?> _destinationNoms = [null, null, null];

  @override
  void initState() {
    super.initState();
    for (final controller in _effectifControllers) {
      controller.addListener(() => setState(() {}));
    }
  }

  @override
  void dispose() {
    for (final controller in _effectifControllers) {
      controller.dispose();
    }
    _resteCompteController.dispose();
    super.dispose();
  }

  String _ecartRecomptage(int reste) {
    final compte = int.tryParse(_resteCompteController.text.trim());
    if (compte == null) {
      return "Recomptez les poissons restants : l'écart avec l'effectif enregistré sera noté comme mortalité du calibrage.";
    }
    final ecart = reste - compte;
    if (ecart > 0) {
      return '$ecart poisson(s) manquant(s) : enregistrés comme mortalité constatée au calibrage.';
    }
    if (ecart < 0) {
      return "Le recomptage dépasse l'effectif enregistré de ${-ecart}.";
    }
    return "Le recomptage correspond à l'effectif enregistré.";
  }

  int get _effectifSource =>
      widget.affectation?.effectifActuel ?? widget.lot.effectifActuel;

  String get _sourceId =>
      widget.affectation?.emplacementId ?? widget.lot.emplacementId;

  String get _sourceNom =>
      widget.affectation?.emplacementNom ?? widget.lot.emplacementNom;

  int get _totalReparti {
    return _effectifControllers.fold<int>(
      0,
      (sum, c) => sum + (int.tryParse(c.text.trim()) ?? 0),
    );
  }

  bool get _totalOk =>
      _totalReparti > 0 && _totalReparti <= _effectifSource;

  Future<void> _pickDestination(int index) async {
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
    final disponibles = locations
        .where((l) => l.disponiblePourNouveauLot && l.id != _sourceId)
        .toList();

    if (!mounted) return;

    final selected = await showModalBottomSheet<(String, String)>(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final location in disponibles)
              ListTile(
                title: Text(location.nom),
                subtitle: Text(location.type.label),
                onTap: () =>
                    Navigator.of(context).pop((location.id, location.nom)),
              ),
            if (disponibles.isEmpty)
              const Padding(
                padding: EdgeInsets.all(20),
                child: Text('Aucun bac vide disponible.'),
              ),
          ],
        ),
      ),
    );

    if (selected != null) {
      setState(() {
        _destinationIds[index] = selected.$1;
        _destinationNoms[index] = selected.$2;
      });
    }
  }

  void _onEnregistrer() async {
    final repartitions = <CalibrageRepartition>[];

    for (var i = 0; i < _liste.length; i++) {
      final effectif = int.tryParse(_effectifControllers[i].text.trim()) ?? 0;
      if (effectif <= 0) continue;
      if (_destinationIds[i] == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Sélectionnez une destination pour "${_liste[i].label}".',
            ),
          ),
        );
        return;
      }
      repartitions.add(
        CalibrageRepartition(
          emplacementId: _destinationIds[i]!,
          effectif: effectif,
          codeSuffixe: _liste[i].suffixe,
        ),
      );
    }

    if (!_totalOk) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            "Répartis au moins un animal, sans dépasser l'effectif du cycle.",
          ),
        ),
      );
      return;
    }

    var success = false;
    if (_tri) {
      final affectationId = widget.affectation?.id;
      if (affectationId == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Ouvrez le tri depuis le bac qui contient les poissons.'),
          ),
        );
        return;
      }
      try {
        await ref.read(lotRemoteDataSourceProvider).trierLot(
          lotId: widget.lot.id,
          affectationId: affectationId,
          repartitions: repartitions,
        );
        success = true;
      } catch (e) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(e.toString()),
            backgroundColor: Theme.of(context).colorScheme.error,
          ),
        );
        return;
      }
    } else {
      success = await ref
          .read(lotControllerProvider.notifier)
          .calibrerLot(
            lotOrigineId: widget.lot.id,
            affectationId: widget.affectation?.id,
            repartitions: repartitions,
            effectifResteCompte: int.tryParse(_resteCompteController.text.trim()),
          );
    }

    if (success && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(_tri ? 'Tri enregistré !' : 'Séance de répartition enregistrée !'),
          backgroundColor: AppColors.textSuccess,
        ),
      );
      Navigator.of(context)
        ..pop()
        ..pop();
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

    final isLoading = ref.watch(lotControllerProvider).isLoading;
    final totalOk = _totalOk;
    final reste = _effectifSource - _totalReparti;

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
                      'Séance de répartition',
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
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AppColors.bgSuccessSubtle,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.layers_outlined,
                            size: 18,
                            color: AppColors.iconSuccess,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Cycle ${widget.lot.code} · $_sourceNom',
                                  style: const TextStyle(
                                    fontFamily: AppTextStyles.fontFamily,
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                                Text(
                                  'Effectif à répartir : $_effectifSource animaux',
                                  style: const TextStyle(
                                    fontFamily: AppTextStyles.fontFamily,
                                    fontSize: 12,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    SegmentedButton<bool>(
                      segments: const [
                        ButtonSegment(
                          value: false,
                          label: Text('Calibrage'),
                          icon: Icon(Icons.straighten),
                        ),
                        ButtonSegment(
                          value: true,
                          label: Text('Tri'),
                          icon: Icon(Icons.swap_horiz),
                        ),
                      ],
                      selected: {_tri},
                      onSelectionChanged: (s) => setState(() {
                        _tri = s.first;
                        _destinationIds.fillRange(0, 3, null);
                        _destinationNoms.fillRange(0, 3, null);
                      }),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      _tri
                          ? 'Tri : vous prenez une quantité de poissons dans le bac et la mettez dans d\'autres bacs. Pas de recomptage, la mortalité du bac ne repart pas à zéro.'
                          : 'Calibrage : tri par taille, avec recomptage facultatif. Une nouvelle phase commence et la mortalité repart à zéro.',
                      style: const TextStyle(
                        fontFamily: AppTextStyles.fontFamily,
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      _tri ? 'Où mettre les poissons' : 'Répartition par taille',
                      style: const TextStyle(
                        fontFamily: AppTextStyles.fontFamily,
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 10),
                    for (var i = 0; i < _liste.length; i++) ...[
                      _CategorieCard(
                        categorie: _liste[i],
                        effectifController: _effectifControllers[i],
                        destinationNom: _destinationNoms[i],
                        onPickDestination: () => _pickDestination(i),
                      ),
                      const SizedBox(height: 12),
                    ],
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: totalOk
                            ? AppColors.bgSuccessSubtle
                            : AppColors.bgWarningSubtle,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            totalOk
                                ? Icons.check_circle_outline
                                : Icons.info_outline,
                            size: 16,
                            color: totalOk
                                ? AppColors.iconSuccess
                                : AppColors.textWarning,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            reste < 0
                                ? 'Réparti : $_totalReparti · ${-reste} en trop'
                                : 'Réparti : $_totalReparti · reste dans le cycle : $reste'
                                      '${reste == 0 ? ' (clôturé)' : ''}',
                            style: TextStyle(
                              fontFamily: AppTextStyles.fontFamily,
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: totalOk
                                  ? AppColors.textSuccess
                                  : AppColors.textWarning,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (reste > 0 && !_tri) ...[
                      const SizedBox(height: 16),
                      const Text(
                        "Effectif compté dans le bac d'origine (facultatif)",
                        style: AppTextStyles.bodyMdMedium,
                      ),
                      const SizedBox(height: 6),
                      TextField(
                        controller: _resteCompteController,
                        keyboardType: TextInputType.number,
                        onChanged: (_) => setState(() {}),
                        decoration: InputDecoration(
                          hintText: '$reste',
                          helperText: _ecartRecomptage(reste),
                          helperMaxLines: 3,
                        ),
                      ),
                    ],
                  ],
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
                  onPressed: (isLoading || !totalOk) ? null : _onEnregistrer,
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
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CategorieCard extends StatelessWidget {
  const _CategorieCard({
    required this.categorie,
    required this.effectifController,
    required this.destinationNom,
    required this.onPickDestination,
  });

  final _Categorie categorie;
  final TextEditingController effectifController;
  final String? destinationNom;
  final VoidCallback onPickDestination;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.bgSurface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.borderDefault),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  categorie.label,
                  style: const TextStyle(
                    fontFamily: AppTextStyles.fontFamily,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.bgNeutralSubtle,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    categorie.badge,
                    style: const TextStyle(
                      fontFamily: AppTextStyles.fontFamily,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Destination',
                        style: TextStyle(
                          fontFamily: AppTextStyles.fontFamily,
                          fontSize: 11,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      InkWell(
                        onTap: onPickDestination,
                        borderRadius: BorderRadius.circular(8),
                        child: Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: AppColors.borderDefault),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  destinationNom ?? 'Sélectionner',
                                  style: const TextStyle(
                                    fontFamily: AppTextStyles.fontFamily,
                                    fontSize: 13,
                                    color: AppColors.textPrimary,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              const Icon(
                                Icons.chevron_right,
                                size: 14,
                                color: AppColors.textSecondary,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                SizedBox(
                  width: 90,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text.rich(
                        TextSpan(text: 'Effectif', children: [requiredStar]),
                        style: TextStyle(
                          fontFamily: AppTextStyles.fontFamily,
                          fontSize: 11,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      TextField(
                        controller: effectifController,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          isDense: true,
                          hintText: '0',
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
