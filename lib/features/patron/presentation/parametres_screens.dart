import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../data/patron_service.dart';
import 'patron_providers.dart';
import 'widgets/ecran_patron.dart';

/// Lance une action de l'API, rafraîchit la liste et affiche le résultat ou l'erreur.
Future<void> _agir(
  BuildContext context,
  WidgetRef ref,
  Future<void> Function() action, {
  required void Function() rafraichir,
  String? ok,
}) async {
  try {
    await action();
    rafraichir();
    if (ok != null && context.mounted) message(context, ok);
  } catch (e) {
    if (context.mounted) message(context, e.toString(), erreur: true);
  }
}

// ---------------------------------------------------------------------------------------------------------------

/// Menu des paramètres du patron.
class ParametresScreen extends StatelessWidget {
  const ParametresScreen({super.key});

  @override
  Widget build(BuildContext context) {
    Widget entree(IconData icone, String titre, String detail, Widget ecran) =>
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Carte(
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => ecran),
            ),
            child: Row(
              children: [
                Icon(icone, color: AppColors.textPrimary),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(titre, style: styleTitre),
                      Text(detail, style: styleDetail),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right, color: AppColors.textSecondary),
              ],
            ),
          ),
        );

    return EcranPatron(
      titre: 'Paramètres',
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
        children: [
          entree(
            Icons.tune,
            'Réglages',
            'Alertes de stagnation, pesée en retard, écart de ration',
            const ReglagesScreen(),
          ),
          entree(
            Icons.label_outline,
            "Types d'activité",
            'Ce que chaque type demande à l\'agent (morts, pesée, aliment, produit)',
            const TypesActiviteScreen(),
          ),
          entree(
            Icons.account_tree_outlined,
            'Filières & espèces',
            'Les filières d\'élevage et leurs espèces',
            const FilieresScreen(),
          ),
          entree(
            Icons.grid_view_outlined,
            "Types d'emplacement",
            'Bac, étang, bâtiment… et leur mesure',
            const TypesEmplacementScreen(),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------------------------------------------

/// « 100, 500 ; 25 » → [500, 100, 25] : entiers positifs, sans doublon, du plus grand au plus petit.
List<int> tailleBols(String saisie) {
  final tailles = RegExp(r'\d+')
      .allMatches(saisie)
      .map((m) => int.parse(m.group(0)!))
      .where((g) => g > 0 && g <= 50000)
      .toSet()
      .toList()
    ..sort((a, b) => b.compareTo(a));
  return tailles.take(10).toList();
}

class ReglagesScreen extends ConsumerStatefulWidget {
  const ReglagesScreen({super.key});

  @override
  ConsumerState<ReglagesScreen> createState() => _ReglagesState();
}

class _ReglagesState extends ConsumerState<ReglagesScreen> {
  final _champs = <String, TextEditingController>{};
  final _bols = TextEditingController();
  bool _initialise = false;
  bool _envoi = false;
  String? _erreur;

  static const _libelles = {
    'stagnationSeuilPourcent': (
      'Seuil de stagnation (%)',
      'Le poids est jugé stagnant si le gain hebdomadaire reste sous ce seuil.',
    ),
    'stagnationPesees': (
      'Pesées avant alerte de stagnation',
      'Nombre de semaines de suite sous le seuil avant de prévenir.',
    ),
    'peseePerimeeJours': (
      'Pesée périmée après (jours)',
      'Au-delà, le cycle est signalé « à repeser ».',
    ),
    'ecartRationPourcent': (
      'Écart de ration toléré (%)',
      'Écart entre la ration appliquée et la ration conseillée avant alerte.',
    ),
  };

  void _remplir(Json valeurs) {
    if (_initialise) return;
    _initialise = true;
    for (final cle in _libelles.keys) {
      _champs[cle] = TextEditingController(text: '${valeurs[cle]}');
    }
    _bols.text = [
      for (final b in (valeurs['bols'] as List? ?? const [])) '$b',
    ].join(', ');
  }

  @override
  void dispose() {
    for (final c in _champs.values) {
      c.dispose();
    }
    _bols.dispose();
    super.dispose();
  }

  Future<void> _enregistrer() async {
    setState(() {
      _envoi = true;
      _erreur = null;
    });
    try {
      await ref.read(patronServiceProvider).enregistrerReglages({
        for (final e in _champs.entries)
          e.key: num.tryParse(e.value.text.trim().replaceAll(',', '.')),
        'bols': tailleBols(_bols.text),
      });
      ref.invalidate(reglagesProvider);
      if (!mounted) return;
      message(context, 'Réglages enregistrés.');
      Navigator.of(context).pop();
    } catch (e) {
      if (mounted) {
        setState(() {
          _erreur = e.toString();
          _envoi = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return EcranPatron(
      titre: 'Réglages',
      child: Chargement<Json>(
        valeur: ref.watch(reglagesProvider),
        builder: (valeurs) {
          _remplir(valeurs);
          return ListView(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
            children: [
              for (final e in _libelles.entries) ...[
                TextField(
                  controller: _champs[e.key],
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: InputDecoration(
                    labelText: e.value.$1,
                    helperText: e.value.$2,
                    helperMaxLines: 3,
                  ),
                ),
                const SizedBox(height: 14),
              ],
              TextField(
                controller: _bols,
                keyboardType: TextInputType.text,
                decoration: const InputDecoration(
                  labelText: 'Bols doseurs (g)',
                  hintText: '25, 50, 100, 500',
                  helperText:
                      'Tailles de vos bols, séparées par des virgules. Les agents voient '
                      'alors chaque repas en bols (1 800 g = 3 bols de 500 g + 3 bols de 100 g).',
                  helperMaxLines: 4,
                ),
              ),
              const SizedBox(height: 14),
              if (_erreur != null)
                Text(
                  _erreur!,
                  style: const TextStyle(color: AppColors.textDanger),
                ),
              const SizedBox(height: 8),
              FilledButton(
                onPressed: _envoi ? null : _enregistrer,
                child: Text(_envoi ? 'Enregistrement…' : 'Enregistrer'),
              ),
            ],
          );
        },
      ),
    );
  }
}

// ---------------------------------------------------------------------------------------------------------------

class TypesActiviteScreen extends ConsumerWidget {
  const TypesActiviteScreen({super.key});

  static const _options = [
    ('releveMorts', 'Relevé des morts', 'L\'agent saisit le nombre de morts (0 s\'il n\'y en a pas).'),
    ('relevePesee', 'Pesée', 'L\'agent saisit le poids total et le nombre de poissons pesés.'),
    ('sortieAliment', 'Sortie d\'aliment', 'La ration du repas sort du stock quand l\'activité est faite.'),
    ('sortieProduit', 'Produit utilisé', 'L\'agent indique le produit utilisé (sel, médicament) et sa quantité.'),
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final service = ref.read(patronServiceProvider);

    return EcranPatron(
      titre: "Types d'activité",
      bouton: FloatingActionButton.extended(
        onPressed: () async {
          final nom = await saisirTexte(context, titre: 'Nouveau type');
          if (nom == null || nom.isEmpty || !context.mounted) return;
          await _agir(
            context,
            ref,
            () => service.creerTypeActivite(nom),
            rafraichir: () => ref.invalidate(typesActiviteProvider),
            ok: 'Type ajouté.',
          );
        },
        icon: const Icon(Icons.add),
        label: const Text('Type'),
      ),
      child: Chargement<List<Json>>(
        valeur: ref.watch(typesActiviteProvider),
        builder: (types) => RefreshIndicator(
          onRefresh: () async => ref.refresh(typesActiviteProvider.future),
          child: ListView.separated(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 90),
            itemCount: types.length,
            separatorBuilder: (_, _) => const SizedBox(height: 10),
            itemBuilder: (context, i) {
              final t = types[i];
              final id = '${t['id']}';
              return Carte(
                child: Theme(
                  data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
                  child: ExpansionTile(
                    tilePadding: EdgeInsets.zero,
                    childrenPadding: EdgeInsets.zero,
                    title: Text('${t['nom']}', style: styleTitre),
                    subtitle: Text(
                      [
                        for (final o in _options)
                          if (t[o.$1] == true) o.$2,
                      ].join(' · ').ifEmpty('Aucune saisie particulière'),
                      style: styleDetail,
                    ),
                    children: [
                      for (final o in _options)
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          dense: true,
                          title: Text(o.$2),
                          subtitle: Text(o.$3, style: styleDetail),
                          value: t[o.$1] == true,
                          onChanged: (v) => _agir(
                            context,
                            ref,
                            () => service.modifierTypeActivite(id, {o.$1: v}),
                            rafraichir: () => ref.invalidate(typesActiviteProvider),
                          ),
                        ),
                      Row(
                        children: [
                          TextButton(
                            onPressed: () async {
                              final nom = await saisirTexte(
                                context,
                                titre: 'Renommer le type',
                                initial: '${t['nom']}',
                              );
                              if (nom == null || nom.isEmpty || !context.mounted) return;
                              await _agir(
                                context,
                                ref,
                                () => service.modifierTypeActivite(id, {'nom': nom}),
                                rafraichir: () => ref.invalidate(typesActiviteProvider),
                                ok: 'Type renommé.',
                              );
                            },
                            child: const Text('Renommer'),
                          ),
                          TextButton(
                            onPressed: () async {
                              if (!await confirmer(
                                    context,
                                    'Supprimer le type « ${t['nom']} » ?',
                                  ) ||
                                  !context.mounted) {
                                return;
                              }
                              await _agir(
                                context,
                                ref,
                                () => service.supprimerTypeActivite(id),
                                rafraichir: () => ref.invalidate(typesActiviteProvider),
                                ok: 'Type supprimé.',
                              );
                            },
                            style: TextButton.styleFrom(
                              foregroundColor: AppColors.textDanger,
                            ),
                            child: const Text('Supprimer'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

extension on String {
  String ifEmpty(String autre) => isEmpty ? autre : this;
}

// ---------------------------------------------------------------------------------------------------------------

class FilieresScreen extends ConsumerWidget {
  const FilieresScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final service = ref.read(patronServiceProvider);

    return EcranPatron(
      titre: 'Filières & espèces',
      bouton: FloatingActionButton.extended(
        onPressed: () async {
          final nom = await saisirTexte(context, titre: 'Nouvelle filière');
          if (nom == null || nom.isEmpty || !context.mounted) return;
          await _agir(
            context,
            ref,
            () => service.creerFiliere(nom),
            rafraichir: () => ref.invalidate(filieresProvider),
            ok: 'Filière ajoutée.',
          );
        },
        icon: const Icon(Icons.add),
        label: const Text('Filière'),
      ),
      child: Chargement<List<Json>>(
        valeur: ref.watch(filieresProvider),
        builder: (filieres) => RefreshIndicator(
          onRefresh: () async => ref.refresh(filieresProvider.future),
          child: ListView.separated(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 90),
            itemCount: filieres.length,
            separatorBuilder: (_, _) => const SizedBox(height: 10),
            itemBuilder: (context, i) {
              final f = filieres[i];
              final id = '${f['id']}';
              final especes = (f['especes'] as List).cast<Json>();
              return Carte(
                child: Theme(
                  data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
                  child: ExpansionTile(
                    tilePadding: EdgeInsets.zero,
                    childrenPadding: EdgeInsets.zero,
                    title: Text('${f['nom']}', style: styleTitre),
                    subtitle: Text(
                      '${especes.length} espèce(s)',
                      style: styleDetail,
                    ),
                    children: [
                      for (final e in especes)
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          dense: true,
                          title: Text('${e['nom']}'),
                          trailing: Wrap(
                            children: [
                              IconButton(
                                icon: const Icon(Icons.edit_outlined, size: 20),
                                tooltip: 'Renommer',
                                onPressed: () async {
                                  final nom = await saisirTexte(
                                    context,
                                    titre: "Renommer l'espèce",
                                    initial: '${e['nom']}',
                                  );
                                  if (nom == null || nom.isEmpty || !context.mounted) return;
                                  await _agir(
                                    context,
                                    ref,
                                    () => service.renommerEspece('${e['id']}', nom),
                                    rafraichir: () => ref.invalidate(filieresProvider),
                                  );
                                },
                              ),
                              IconButton(
                                icon: const Icon(Icons.delete_outline, size: 20),
                                tooltip: 'Supprimer',
                                color: AppColors.textDanger,
                                onPressed: () async {
                                  if (!await confirmer(
                                        context,
                                        'Supprimer l\'espèce « ${e['nom']} » ?',
                                      ) ||
                                      !context.mounted) {
                                    return;
                                  }
                                  await _agir(
                                    context,
                                    ref,
                                    () => service.supprimerEspece('${e['id']}'),
                                    rafraichir: () => ref.invalidate(filieresProvider),
                                  );
                                },
                              ),
                            ],
                          ),
                        ),
                      Wrap(
                        children: [
                          TextButton.icon(
                            onPressed: () async {
                              final nom = await saisirTexte(
                                context,
                                titre: 'Nouvelle espèce',
                              );
                              if (nom == null || nom.isEmpty || !context.mounted) return;
                              await _agir(
                                context,
                                ref,
                                () => service.ajouterEspece(id, nom),
                                rafraichir: () => ref.invalidate(filieresProvider),
                              );
                            },
                            icon: const Icon(Icons.add),
                            label: const Text('Espèce'),
                          ),
                          TextButton(
                            onPressed: () async {
                              final nom = await saisirTexte(
                                context,
                                titre: 'Renommer la filière',
                                initial: '${f['nom']}',
                              );
                              if (nom == null || nom.isEmpty || !context.mounted) return;
                              await _agir(
                                context,
                                ref,
                                () => service.renommerFiliere(id, nom),
                                rafraichir: () => ref.invalidate(filieresProvider),
                                ok: 'Filière renommée.',
                              );
                            },
                            child: const Text('Renommer'),
                          ),
                          TextButton(
                            onPressed: () async {
                              if (!await confirmer(
                                    context,
                                    'Supprimer la filière « ${f['nom']} » et ses espèces ?',
                                  ) ||
                                  !context.mounted) {
                                return;
                              }
                              await _agir(
                                context,
                                ref,
                                () => service.supprimerFiliere(id),
                                rafraichir: () => ref.invalidate(filieresProvider),
                                ok: 'Filière supprimée.',
                              );
                            },
                            style: TextButton.styleFrom(
                              foregroundColor: AppColors.textDanger,
                            ),
                            child: const Text('Supprimer'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------------------------------------------

class TypesEmplacementScreen extends ConsumerWidget {
  const TypesEmplacementScreen({super.key});

  static const _mesures = {
    'volume': 'Volume (m³)',
    'surface': 'Surface (m²)',
    'cases': 'Nombre de cases',
  };

  Future<void> _formulaire(
    BuildContext context,
    WidgetRef ref, [
    Json? type,
  ]) async {
    final nom = TextEditingController(text: type?['nom'] as String? ?? '');
    var mesure = type?['mesure'] as String? ?? 'volume';
    final valide = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, maj) => AlertDialog(
          title: Text(type == null ? "Nouveau type d'emplacement" : 'Modifier le type'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nom,
                autofocus: true,
                decoration: const InputDecoration(labelText: 'Nom'),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: mesure,
                decoration: const InputDecoration(labelText: 'Mesure de la capacité'),
                items: [
                  for (final e in _mesures.entries)
                    DropdownMenuItem(value: e.key, child: Text(e.value)),
                ],
                onChanged: (v) => maj(() => mesure = v ?? mesure),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Annuler'),
            ),
            TextButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text('Enregistrer'),
            ),
          ],
        ),
      ),
    );
    if (valide != true || nom.text.trim().isEmpty || !context.mounted) return;

    final service = ref.read(patronServiceProvider);
    await _agir(
      context,
      ref,
      () => type == null
          ? service.creerTypeEmplacement(nom.text, mesure)
          : service.modifierTypeEmplacement('${type['id']}', nom.text, mesure),
      rafraichir: () => ref.invalidate(typesEmplacementProvider),
      ok: type == null ? 'Type ajouté.' : 'Type modifié.',
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final service = ref.read(patronServiceProvider);

    return EcranPatron(
      titre: "Types d'emplacement",
      bouton: FloatingActionButton.extended(
        onPressed: () => _formulaire(context, ref),
        icon: const Icon(Icons.add),
        label: const Text('Type'),
      ),
      child: Chargement<List<Json>>(
        valeur: ref.watch(typesEmplacementProvider),
        builder: (types) => RefreshIndicator(
          onRefresh: () async => ref.refresh(typesEmplacementProvider.future),
          child: ListView.separated(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 90),
            itemCount: types.length,
            separatorBuilder: (_, _) => const SizedBox(height: 10),
            itemBuilder: (context, i) {
              final t = types[i];
              return Carte(
                onTap: () => _formulaire(context, ref, t),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('${t['nom']}', style: styleTitre),
                          Text('Capacité en ${t['unite']}', style: styleDetail),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.delete_outline),
                      color: AppColors.textDanger,
                      tooltip: 'Supprimer',
                      onPressed: () async {
                        if (!await confirmer(
                              context,
                              'Supprimer le type « ${t['nom']} » ?',
                            ) ||
                            !context.mounted) {
                          return;
                        }
                        await _agir(
                          context,
                          ref,
                          () => service.supprimerTypeEmplacement('${t['id']}'),
                          rafraichir: () => ref.invalidate(typesEmplacementProvider),
                          ok: 'Type supprimé.',
                        );
                      },
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
