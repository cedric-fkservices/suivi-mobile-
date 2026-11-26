import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/error/exceptions.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/providers/api_providers.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/date_heure.dart';
import '../../../stocks/presentation/providers/stock_providers.dart';
import '../../../suivi/presentation/suivi_providers.dart';
import '../../domain/entities/activity_template_entity.dart';
import '../providers/activity_providers.dart';

/// Le patron saisit ce qu'il a fait lui-même, à la date et à l'heure réelles (décision du 17 novembre 2026) :
/// l'intervention est enregistrée réalisée et validée, avec les relevés que son type demande.
class SaisieFaiteScreen extends ConsumerStatefulWidget {
  const SaisieFaiteScreen({super.key});

  @override
  ConsumerState<SaisieFaiteScreen> createState() => _SaisieFaiteScreenState();
}

class _SaisieFaiteScreenState extends ConsumerState<SaisieFaiteScreen> {
  final _note = TextEditingController();
  final _morts = TextEditingController();
  final _poids = TextEditingController();
  final _nombrePesees = TextEditingController();
  final _donneeKg = TextEditingController();
  final _quantiteProduit = TextEditingController();

  ActivityTypeEntity? _type;
  String? _lotId;
  String? _produitId;
  DateTime _date = DateTime.now();
  String? _erreur;
  bool _envoi = false;

  @override
  void dispose() {
    for (final c in [
      _note,
      _morts,
      _poids,
      _nombrePesees,
      _donneeKg,
      _quantiteProduit,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  double? _nombre(TextEditingController c) =>
      double.tryParse(c.text.trim().replaceAll(',', '.'));

  Future<void> _enregistrer() async {
    final type = _type;
    if (type == null || _lotId == null) {
      setState(
        () => _erreur = "Choisissez le type d'intervention et le cycle.",
      );
      return;
    }

    final morts = int.tryParse(_morts.text.trim());
    if (type.releveMorts && (morts == null || morts < 0)) {
      setState(
        () => _erreur = "Indiquez le nombre de morts (0 s'il n'y en a pas).",
      );
      return;
    }

    final poids = _nombre(_poids);
    final pesees = int.tryParse(_nombrePesees.text.trim());
    if (type.relevePesee &&
        (poids == null || poids <= 0 || pesees == null || pesees < 1)) {
      setState(
        () => _erreur =
            'Indiquez le poids total (kg) et le nombre de poissons pesés.',
      );
      return;
    }

    final quantiteProduit = _nombre(_quantiteProduit);
    if (_produitId != null &&
        (quantiteProduit == null || quantiteProduit <= 0)) {
      setState(() => _erreur = 'Indiquez la quantité de produit utilisée.');
      return;
    }

    final donnee = _nombre(_donneeKg);

    setState(() {
      _envoi = true;
      _erreur = null;
    });

    try {
      final client = ref.read(apiClientProvider);
      await client.post(
        '/activities/saisir-fait',
        body: {
          'type': type.nom,
          'lot_id': int.parse(_lotId!),
          'date_realisation': dateHeureLocale(_date),
          if (_note.text.trim().isNotEmpty) 'note': _note.text.trim(),
          if (type.releveMorts) 'nombre_morts': morts,
          if (type.relevePesee) ...{
            'poids_total_kg': poids,
            'nombre_pesees': pesees,
          },
          if (type.sortieAliment && donnee != null)
            'grammes_reels': (donnee * 1000).round(),
          if (type.sortieProduit && _produitId != null) ...{
            'produit_id': int.parse(_produitId!),
            'quantite_produit': quantiteProduit,
          },
        },
      );
      for (final r in [
        ApiResources.activities,
        ApiResources.stocks,
        ApiResources.lots,
      ]) {
        client.notifyChanged(r);
      }
      ref.invalidate(cyclesActifsProvider);

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Intervention enregistrée le ${dateHeureLisible(_date)}.',
          ),
        ),
      );
      Navigator.of(context).maybePop();
    } catch (e) {
      if (mounted) {
        setState(() {
          _envoi = false;
          _erreur = e is ServerException ? e.message : e.toString();
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final types = ref.watch(activityTypesProvider);
    final cycles = ref.watch(cyclesActifsProvider);
    final type = _type;

    return Scaffold(
      backgroundColor: AppColors.bgCanvas,
      appBar: AppBar(title: const Text('Saisir une intervention faite')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            const Text(
              "Ce que vous avez fait vous-même, à la date et à l'heure réelles. C'est enregistré comme fait par vous, sans validation.",
              style: AppTextStyles.bodyMd,
            ),
            const SizedBox(height: 20),
            types.when(
              loading: () => const LinearProgressIndicator(),
              error: (e, _) => Text('Erreur : $e'),
              data: (liste) => DropdownButtonFormField<String>(
                initialValue: type?.id,
                decoration: const InputDecoration(
                  labelText: "Type d'intervention",
                ),
                items: [
                  for (final t in liste)
                    DropdownMenuItem(value: t.id, child: Text(t.nom)),
                ],
                onChanged: (v) => setState(() {
                  _type = liste.firstWhere((t) => t.id == v);
                  _produitId = null;
                }),
              ),
            ),
            const SizedBox(height: 16),
            cycles.when(
              loading: () => const LinearProgressIndicator(),
              error: (e, _) => Text('Erreur : $e'),
              data: (liste) => DropdownButtonFormField<String>(
                initialValue: _lotId,
                decoration: const InputDecoration(labelText: 'Cycle'),
                items: [
                  for (final c in liste)
                    DropdownMenuItem(
                      value: c.id,
                      child: Text('${c.code} · ${c.emplacementNom}'),
                    ),
                ],
                onChanged: (v) => setState(() => _lotId = v),
              ),
            ),
            const SizedBox(height: 16),
            ChampDateHeure(
              valeur: _date,
              onChanged: (d) => setState(() => _date = d),
            ),
            if (type?.releveMorts ?? false) ...[
              const SizedBox(height: 16),
              TextField(
                controller: _morts,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Nombre de morts',
                  helperText: "0 s'il n'y en a pas",
                ),
              ),
            ],
            if (type?.relevePesee ?? false) ...[
              const SizedBox(height: 16),
              TextField(
                controller: _poids,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: const InputDecoration(
                  labelText: 'Poids total pesé',
                  suffixText: 'kg',
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _nombrePesees,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Nombre de poissons pesés',
                ),
              ),
            ],
            if (type?.sortieAliment ?? false) ...[
              const SizedBox(height: 16),
              TextField(
                controller: _donneeKg,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: const InputDecoration(
                  labelText: 'Quantité donnée (facultatif)',
                  suffixText: 'kg',
                  helperText: 'Vide : la ration du repas réglée pour ce bassin',
                ),
              ),
            ],
            if (type?.sortieProduit ?? false) ...[
              const SizedBox(height: 16),
              DropdownButtonFormField<String?>(
                initialValue: _produitId,
                decoration: const InputDecoration(labelText: 'Produit utilisé'),
                items: [
                  const DropdownMenuItem<String?>(
                    value: null,
                    child: Text('Aucun'),
                  ),
                  for (final p
                      in ref.watch(getStockProduitsStreamProvider).value ??
                          const [])
                    DropdownMenuItem<String?>(
                      value: p.id,
                      child: Text('${p.nom} (${p.unite})'),
                    ),
                ],
                onChanged: (v) => setState(() => _produitId = v),
              ),
              if (_produitId != null) ...[
                const SizedBox(height: 12),
                TextField(
                  controller: _quantiteProduit,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: const InputDecoration(
                    labelText: 'Quantité utilisée',
                    helperText: "Dans l'unité du produit ; elle sort du stock du site du cycle",
                  ),
                ),
              ],
            ],
            const SizedBox(height: 16),
            TextField(
              controller: _note,
              maxLines: 2,
              decoration: const InputDecoration(
                labelText: 'Note (facultatif)',
                hintText: 'Ex. : léger bain de sel ; pesée avant alimentation',
              ),
            ),
            if (_erreur != null) ...[
              const SizedBox(height: 12),
              Text(
                _erreur!,
                style: const TextStyle(color: AppColors.textDanger),
              ),
            ],
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _envoi ? null : _enregistrer,
                child: Text(_envoi ? 'Envoi...' : 'Enregistrer'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
