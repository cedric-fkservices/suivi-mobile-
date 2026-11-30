import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../data/patron_service.dart';
import 'patron_providers.dart';
import 'widgets/ecran_patron.dart';

String _fcfa(num? v) {
  final entier = (v ?? 0).round().toString();
  final tampon = StringBuffer();
  for (var i = 0; i < entier.length; i++) {
    if (i > 0 && (entier.length - i) % 3 == 0) tampon.write(' ');
    tampon.write(entier[i]);
  }
  return '$tampon FCFA';
}

String _nb(num? v, [int d = 1]) =>
    v == null ? '—' : v.toStringAsFixed(d).replaceAll('.', ',');

String _quand(String? iso) {
  if (iso == null || iso.length < 16) return '—';
  return '${iso.substring(8, 10)}/${iso.substring(5, 7)}/${iso.substring(0, 4)} ${iso.substring(11, 16)}';
}

const _filtres = <(String, String)>[
  ('', 'Toutes'),
  ('a_payer', 'À encaisser'),
  ('avance', 'Avances'),
  ('paye', 'Payées'),
  ('annulee', 'Annulées'),
];

/// Ventes au kilo : on vend les poissons d'un bac. Mêmes règles que la page Ventes du web.
class VentesScreen extends ConsumerStatefulWidget {
  const VentesScreen({super.key});

  @override
  ConsumerState<VentesScreen> createState() => _VentesScreenState();
}

class _VentesScreenState extends ConsumerState<VentesScreen> {
  String _paiement = '';

  void _rafraichir() => ref.invalidate(ventesProvider(_paiement));

  Future<void> _vendre() async {
    final fait = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (_) => const FormulaireVente(),
    );
    if (fait == true) _rafraichir();
  }

  Future<void> _ouvrir(Json vente) async {
    final change = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (_) => _DetailVente(vente: vente),
    );
    if (change == true) _rafraichir();
  }

  @override
  Widget build(BuildContext context) {
    final donnees = ref.watch(ventesProvider(_paiement));

    return EcranPatron(
      titre: 'Ventes',
      bouton: FloatingActionButton.extended(
        onPressed: _vendre,
        icon: const Icon(Icons.add),
        label: const Text('Vendre'),
      ),
      child: Column(
        children: [
          SizedBox(
            height: 44,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              children: [
                for (final (code, libelle) in _filtres)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(libelle),
                      selected: _paiement == code,
                      onSelected: (_) => setState(() => _paiement = code),
                    ),
                  ),
              ],
            ),
          ),
          Expanded(
            child: Chargement<Json>(
              valeur: donnees,
              builder: (d) {
                final totaux = d['totaux'] as Json;
                final ventes = (d['ventes'] as List).cast<Json>();

                return RefreshIndicator(
                  onRefresh: () async => ref.refresh(ventesProvider(_paiement).future),
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 90),
                    children: [
                      Carte(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${totaux['nombre']} vente(s) · ${_nb(totaux['kg'] as num)} kg',
                              style: styleTitre,
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Montant ${_fcfa(totaux['montantFcfa'] as num)} · encaissé ${_fcfa(totaux['encaisseFcfa'] as num)}',
                              style: styleDetail,
                            ),
                            if ((totaux['resteFcfa'] as num) > 0)
                              Text(
                                'Reste à encaisser : ${_fcfa(totaux['resteFcfa'] as num)}',
                                style: styleDetail.copyWith(color: AppColors.textWarning),
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                      if (ventes.isEmpty)
                        const Padding(
                          padding: EdgeInsets.all(24),
                          child: Text('Aucune vente.', textAlign: TextAlign.center, style: styleDetail),
                        ),
                      for (final v in ventes)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: Carte(
                            onTap: () => _ouvrir(v),
                            child: _LigneVente(v: v),
                          ),
                        ),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _LigneVente extends StatelessWidget {
  const _LigneVente({required this.v});

  final Json v;

  @override
  Widget build(BuildContext context) {
    final annulee = v['annulee'] == true;
    final (texte, couleur) = annulee
        ? ('annulée', AppColors.textDanger)
        : switch ('${v['etatPaiement']}') {
            'payee' => ('payée', AppColors.textSuccess),
            'avance' => ('avance', AppColors.textWarning),
            _ => ('à encaisser', AppColors.textWarning),
          };

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('${v['bac']} · ${v['cycle']}', style: styleTitre),
              const SizedBox(height: 2),
              Text(
                '${_quand(v['venduLe'] as String?)} · ${v['nombrePoissons']} poissons · ${_nb(v['poidsKg'] as num)} kg à ${_fcfa(v['prixKg'] as num)}/kg',
                style: styleDetail,
              ),
              if ((v['client'] ?? '').toString().isNotEmpty)
                Text('Client : ${v['client']}', style: styleDetail),
              if (v['recolteComplete'] == true && !annulee)
                const Text('Bac vidé (récolte complète)', style: styleDetail),
            ],
          ),
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(_fcfa(v['montantFcfa'] as num), style: styleTitre),
            Text(texte, style: styleDetail.copyWith(color: couleur)),
          ],
        ),
      ],
    );
  }
}

/// Détail d'une vente : paiements, corrections, et les actions Encaisser, Corriger, Annuler.
class _DetailVente extends ConsumerWidget {
  const _DetailVente({required this.vente});

  final Json vente;

  Future<void> _agir(
    BuildContext context,
    WidgetRef ref,
    Future<void> Function() action,
    String ok,
  ) async {
    try {
      await action();
      if (!context.mounted) return;
      Navigator.of(context).pop(true);
      message(context, ok);
    } catch (e) {
      if (context.mounted) message(context, e.toString(), erreur: true);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final service = ref.read(patronServiceProvider);
    final id = '${vente['id']}';
    final annulee = vente['annulee'] == true;
    final reste = vente['resteFcfa'] as num;
    final paiements = (vente['paiements'] as List).cast<Json>();
    final corrections = (vente['corrections'] as List).cast<Json>();

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _LigneVente(v: vente),
            const SizedBox(height: 12),
            Text('Paiement : ${vente['libellePaiement']}', style: styleTitre),
            for (final p in paiements)
              Text(
                '${_quand(p['payeLe'] as String?)} · ${_fcfa(p['montantFcfa'] as num)}',
                style: styleDetail,
              ),
            if (annulee) ...[
              const SizedBox(height: 8),
              Text(
                'Annulée le ${_quand(vente['annuleeLe'] as String?)} : ${vente['motifAnnulation']}',
                style: styleDetail.copyWith(color: AppColors.textDanger),
              ),
            ],
            if (corrections.isNotEmpty) ...[
              const SizedBox(height: 10),
              const Text('Corrections', style: styleTitre),
              for (final c in corrections)
                Text(
                  '${_quand(c['le'] as String?)} · ${c['par'] ?? '—'} : ${(c['lignes'] as List).join(' ; ')}',
                  style: styleDetail,
                ),
            ],
            if (!annulee) ...[
              const SizedBox(height: 16),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  if (reste > 0)
                    FilledButton.icon(
                      onPressed: () async {
                        final montant = await saisirTexte(
                          context,
                          titre: 'Montant encaissé (reste ${_fcfa(reste)})',
                          initial: reste.round().toString(),
                        );
                        final valeur = double.tryParse((montant ?? '').replaceAll(',', '.'));
                        if (valeur == null || !context.mounted) return;
                        await _agir(context, ref, () => service.encaisser(id, valeur), 'Paiement enregistré.');
                      },
                      icon: const Icon(Icons.payments_outlined),
                      label: const Text('Encaisser'),
                    ),
                  OutlinedButton.icon(
                    onPressed: () async {
                      final change = await showModalBottomSheet<bool>(
                        context: context,
                        isScrollControlled: true,
                        builder: (_) => _FormulaireCorrection(vente: vente),
                      );
                      if (change == true && context.mounted) Navigator.of(context).pop(true);
                    },
                    icon: const Icon(Icons.edit_outlined),
                    label: const Text('Corriger'),
                  ),
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(foregroundColor: AppColors.textDanger),
                    onPressed: () async {
                      final motif = await saisirTexte(context, titre: 'Pourquoi annuler cette vente ?');
                      if ((motif ?? '').trim().isEmpty || !context.mounted) return;
                      await _agir(
                        context,
                        ref,
                        () => service.annulerVente(id, motif!),
                        'Vente annulée : les poissons sont revenus dans le bac.',
                      );
                    },
                    icon: const Icon(Icons.undo),
                    label: const Text('Annuler la vente'),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Nouvelle vente : bac, nombre de poissons, poids, prix au kilo, client et paiement.
class FormulaireVente extends ConsumerStatefulWidget {
  const FormulaireVente({this.affectationId, super.key});

  /// Bac sur lequel le formulaire s'ouvre (depuis la fiche d'un cycle).
  final String? affectationId;

  @override
  ConsumerState<FormulaireVente> createState() => _FormulaireVenteState();
}

/// Ouvre la vente au kilo ; vrai si une vente a été enregistrée.
Future<bool> ouvrirVente(BuildContext context, {String? affectationId}) async =>
    await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (_) => FormulaireVente(affectationId: affectationId),
    ) ==
    true;

class _FormulaireVenteState extends ConsumerState<FormulaireVente> {
  final _nombre = TextEditingController();
  final _poids = TextEditingController();
  final _prix = TextEditingController();
  final _client = TextEditingController();
  final _avance = TextEditingController();
  late String? _affectationId = widget.affectationId;
  String _reglement = 'total';
  bool _complete = false;
  bool _envoi = false;

  @override
  void dispose() {
    for (final c in [_nombre, _poids, _prix, _client, _avance]) {
      c.dispose();
    }
    super.dispose();
  }

  double? _d(TextEditingController c) =>
      double.tryParse(c.text.trim().replaceAll(',', '.'));

  Future<void> _enregistrer() async {
    final nombre = int.tryParse(_nombre.text.trim());
    if (_affectationId == null || nombre == null) {
      message(context, 'Choisissez le bac et indiquez le nombre de poissons.', erreur: true);
      return;
    }
    setState(() => _envoi = true);
    try {
      final montant = ((_d(_poids) ?? 0) * (_d(_prix) ?? 0)).roundToDouble();
      await ref.read(patronServiceProvider).vendre(
        affectationId: _affectationId!,
        nombrePoissons: nombre,
        poidsKg: _d(_poids),
        prixKg: _d(_prix),
        client: _client.text,
        montantPaye: switch (_reglement) {
          'rien' => 0,
          'avance' => _d(_avance) ?? 0,
          _ => montant,
        },
        recolteComplete: _complete,
      );
      if (!mounted) return;
      Navigator.of(context).pop(true);
      message(context, 'Vente enregistrée.');
    } catch (e) {
      if (mounted) {
        setState(() => _envoi = false);
        message(context, e.toString(), erreur: true);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final bacs = ref.watch(bacsVendablesProvider);
    final montant = ((_d(_poids) ?? 0) * (_d(_prix) ?? 0)).round();

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text('Récolter / vendre', style: styleTitre),
              const SizedBox(height: 12),
              Chargement<List<Json>>(
                valeur: bacs,
                builder: (liste) => DropdownButtonFormField<String>(
                  initialValue: _affectationId,
                  decoration: const InputDecoration(labelText: 'Bac *'),
                  items: [
                    for (final b in liste)
                      DropdownMenuItem(
                        value: '${b['affectationId']}',
                        child: Text('${b['bac']} · ${b['cycle']} (${b['effectifActuel']} poissons)'),
                      ),
                  ],
                  onChanged: (v) => setState(() => _affectationId = v),
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _nombre,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Poissons qui sortent du bac *'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _poids,
                onChanged: (_) => setState(() {}),
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(labelText: 'Poids vendu (kg)'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _prix,
                onChanged: (_) => setState(() {}),
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(labelText: 'Prix au kilo (FCFA)'),
              ),
              if (montant > 0)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text('Montant : ${_fcfa(montant)}', style: styleTitre),
                ),
              const SizedBox(height: 10),
              TextField(
                controller: _client,
                decoration: const InputDecoration(labelText: 'Client (facultatif)'),
              ),
              const SizedBox(height: 10),
              SegmentedButton<String>(
                segments: const [
                  ButtonSegment(value: 'total', label: Text('Payée')),
                  ButtonSegment(value: 'avance', label: Text('Avance')),
                  ButtonSegment(value: 'rien', label: Text('À encaisser')),
                ],
                selected: {_reglement},
                onSelectionChanged: (s) => setState(() => _reglement = s.first),
              ),
              if (_reglement == 'avance') ...[
                const SizedBox(height: 10),
                TextField(
                  controller: _avance,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(labelText: 'Montant déjà payé (FCFA)'),
                ),
              ],
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Récolte complète : vider le bac'),
                subtitle: const Text(
                  'Si le bac contient moins de poissons que prévu, l\'écart est compté en morts.',
                  style: styleDetail,
                ),
                value: _complete,
                onChanged: (v) => setState(() => _complete = v),
              ),
              const SizedBox(height: 8),
              FilledButton(
                onPressed: _envoi ? null : _enregistrer,
                child: _envoi
                    ? const SizedBox(
                        height: 18,
                        width: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('Enregistrer la vente'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Correction d'une vente : poids, prix au kilo, client. Le nombre de poissons et le bac ne changent pas.
class _FormulaireCorrection extends ConsumerStatefulWidget {
  const _FormulaireCorrection({required this.vente});

  final Json vente;

  @override
  ConsumerState<_FormulaireCorrection> createState() => _FormulaireCorrectionState();
}

class _FormulaireCorrectionState extends ConsumerState<_FormulaireCorrection> {
  late final _poids = TextEditingController(text: _nb(widget.vente['poidsKg'] as num, 2).replaceAll(',', '.'));
  late final _prix = TextEditingController(text: (widget.vente['prixKg'] as num).round().toString());
  late final _client = TextEditingController(text: '${widget.vente['client'] ?? ''}');
  bool _envoi = false;

  @override
  void dispose() {
    _poids.dispose();
    _prix.dispose();
    _client.dispose();
    super.dispose();
  }

  Future<void> _enregistrer() async {
    final poids = double.tryParse(_poids.text.trim().replaceAll(',', '.'));
    final prix = double.tryParse(_prix.text.trim().replaceAll(',', '.'));
    if (poids == null || prix == null) {
      message(context, 'Indiquez le poids et le prix au kilo.', erreur: true);
      return;
    }
    setState(() => _envoi = true);
    try {
      await ref.read(patronServiceProvider).corrigerVente(
        '${widget.vente['id']}',
        poidsKg: poids,
        prixKg: prix,
        client: _client.text,
      );
      if (!mounted) return;
      Navigator.of(context).pop(true);
      message(context, 'Vente corrigée.');
    } catch (e) {
      if (mounted) {
        setState(() => _envoi = false);
        message(context, e.toString(), erreur: true);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text('Corriger la vente', style: styleTitre),
              const SizedBox(height: 4),
              const Text(
                'Le nombre de poissons et le bac ne se corrigent pas : annulez la vente puis ressaisissez-la.',
                style: styleDetail,
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _poids,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(labelText: 'Poids vendu (kg)'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _prix,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(labelText: 'Prix au kilo (FCFA)'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _client,
                decoration: const InputDecoration(labelText: 'Client'),
              ),
              const SizedBox(height: 14),
              FilledButton(
                onPressed: _envoi ? null : _enregistrer,
                child: const Text('Enregistrer la correction'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
