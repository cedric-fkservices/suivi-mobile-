import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/router/route_names.dart';
import '../../../core/theme/app_colors.dart';
import '../data/patron_service.dart';
import 'patron_providers.dart';
import 'widgets/ecran_patron.dart';

const _moisCourts = [
  'janv.', 'févr.', 'mars', 'avr.', 'mai', 'juin',
  'juil.', 'août', 'sept.', 'oct.', 'nov.', 'déc.',
];
const _jours = ['lun.', 'mar.', 'mer.', 'jeu.', 'ven.', 'sam.', 'dim.'];

String _libelleJour(DateTime d) =>
    '${_jours[d.weekday - 1]} ${d.day} ${_moisCourts[d.month - 1]} ${d.year}';

/// Journal du jour : ce qui devait être fait et ce qui l'a été, bac par bac, puis les saisies faites hors tâche.
class JournalScreen extends ConsumerStatefulWidget {
  const JournalScreen({super.key});

  @override
  ConsumerState<JournalScreen> createState() => _JournalScreenState();
}

class _JournalScreenState extends ConsumerState<JournalScreen> {
  late DateTime _jour = _aujourdhui();

  static DateTime _aujourdhui() {
    final n = DateTime.now();
    return DateTime(n.year, n.month, n.day);
  }

  void _decaler(int jours) =>
      setState(() => _jour = _jour.add(Duration(days: jours)));

  Future<void> _choisir() async {
    final d = await showDatePicker(
      context: context,
      initialDate: _jour,
      firstDate: DateTime(2024),
      lastDate: DateTime.now().add(const Duration(days: 60)),
    );
    if (d != null) setState(() => _jour = DateTime(d.year, d.month, d.day));
  }

  @override
  Widget build(BuildContext context) {
    final journal = ref.watch(journalProvider(_jour));

    return EcranPatron(
      titre: 'Journal du jour',
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Row(
              children: [
                IconButton(
                  onPressed: () => _decaler(-1),
                  icon: const Icon(Icons.chevron_left),
                  tooltip: 'Veille',
                ),
                Expanded(
                  child: TextButton(
                    onPressed: _choisir,
                    child: Text(
                      _libelleJour(_jour),
                      style: styleTitre.copyWith(fontSize: 15),
                    ),
                  ),
                ),
                IconButton(
                  onPressed: () => _decaler(1),
                  icon: const Icon(Icons.chevron_right),
                  tooltip: 'Lendemain',
                ),
                TextButton(
                  onPressed: () => setState(() => _jour = _aujourdhui()),
                  child: const Text("Aujourd'hui"),
                ),
              ],
            ),
          ),
          Expanded(
            child: Chargement<Json>(
              valeur: journal,
              builder: (data) => RefreshIndicator(
                onRefresh: () async => ref.refresh(journalProvider(_jour).future),
                child: _Contenu(data: data),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Contenu extends StatelessWidget {
  const _Contenu({required this.data});

  final Json data;

  @override
  Widget build(BuildContext context) {
    final resume = data['resume'] as Json;
    final lignes = (data['lignes'] as List).cast<Json>();
    final saisies = data['saisies'] as Json;

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            _Pastille('Tâches', '${resume['taches']}', AppColors.textPrimary),
            _Pastille('Faites', '${resume['faites']}', AppColors.textSuccess),
            _Pastille(
              'En retard',
              '${resume['en_retard']}',
              (resume['en_retard'] as int) > 0
                  ? AppColors.textDanger
                  : AppColors.textPrimary,
            ),
            _Pastille('Morts', '${resume['morts']}', AppColors.textPrimary),
            _Pastille(
              'Aliment',
              '${resume['aliment_kg']} kg',
              AppColors.textPrimary,
            ),
          ],
        ),
        const SizedBox(height: 14),
        const Text('Tâches du jour', style: styleTitre),
        const SizedBox(height: 8),
        if (lignes.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 12),
            child: Text('Aucune tâche ce jour-là.', style: styleDetail),
          ),
        for (final ligne in lignes) ...[
          _Ligne(ligne: ligne),
          const SizedBox(height: 10),
        ],
        const SizedBox(height: 8),
        ..._saisies(saisies),
      ],
    );
  }

  List<Widget> _saisies(Json s) {
    List<Json> l(String c) => (s[c] as List? ?? const []).cast<Json>();
    String bac(Json e) => (e['bac'] ?? e['cycle'] ?? '').toString();

    final blocs = <(String, List<String>)>[
      (
        'Morts',
        [
          for (final e in l('morts'))
            '${bac(e)} : ${e['nombre']} mort(s)${(e['motifs'] ?? '').toString().isEmpty ? '' : ' · ${e['motifs']}'}',
        ],
      ),
      (
        'Pesées',
        [
          for (final e in l('pesees'))
            '${e['heure']} · ${bac(e)} : ${e['poids_moyen_g']} g de moyenne sur ${e['nombre']} poissons',
        ],
      ),
      (
        'Températures',
        [
          for (final e in l('temperatures'))
            '${e['heure']} · ${bac(e)} : ${e['temperature_c']} °C',
        ],
      ),
      (
        'Repas hors tâche',
        [
          for (final e in l('nourrissages'))
            '${e['heure']} · ${bac(e)} : ${e['grammes']} g de ${e['produit'] ?? 'aliment'}',
        ],
      ),
      (
        'Calibrages',
        [
          for (final e in l('calibrages'))
            '${e['heure']} · ${bac(e)} vers ${e['vers']}',
        ],
      ),
      (
        'Tris',
        [
          for (final e in l('tris'))
            '${e['heure'] == null ? '' : '${e['heure']} · '}${bac(e)} vers ${e['vers']}',
        ],
      ),
      (
        'Ventes',
        [
          for (final e in l('ventes'))
            '${e['heure']} · ${bac(e)} : ${e['nombre']} poissons, ${e['kg']} kg, ${e['montant']} FCFA${(e['client'] ?? '').toString().isEmpty ? '' : ' · ${e['client']}'} (${e['paiement']})',
        ],
      ),
      (
        'Mises en charge',
        [
          for (final e in l('mises_en_charge'))
            '${bac(e)} : ${e['nombre']} poissons',
        ],
      ),
      (
        'Récoltes',
        [
          for (final e in l('recoltes')) '${bac(e)} : ${e['nombre']} poissons',
        ],
      ),
      (
        'Livraisons de stock',
        [
          for (final e in l('livraisons'))
            '${e['heure']} · ${e['produit']} : ${e['quantite']} ${e['unite']}',
        ],
      ),
    ].where((b) => b.$2.isNotEmpty).toList();

    return [
      const Text('Autres saisies du jour', style: styleTitre),
      const SizedBox(height: 8),
      if (blocs.isEmpty)
        const Text(
          'Aucune autre saisie ce jour-là (morts, pesées, températures, repas hors tâche, calibrages, récoltes, livraisons).',
          style: styleDetail,
        ),
      for (final b in blocs) ...[
        Carte(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(b.$1, style: styleTitre),
              const SizedBox(height: 6),
              for (final t in b.$2)
                Padding(
                  padding: const EdgeInsets.only(bottom: 3),
                  child: Text(t, style: styleDetail),
                ),
            ],
          ),
        ),
        const SizedBox(height: 10),
      ],
    ];
  }
}

class _Pastille extends StatelessWidget {
  const _Pastille(this.libelle, this.valeur, this.couleur);

  final String libelle;
  final String valeur;
  final Color couleur;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.bgSurface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.borderDefault),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            valeur,
            style: styleTitre.copyWith(fontSize: 17, color: couleur),
          ),
          Text(libelle, style: styleDetail),
        ],
      ),
    );
  }
}

class _Ligne extends StatelessWidget {
  const _Ligne({required this.ligne});

  final Json ligne;

  static Color _couleur(String c) => switch (c) {
    'success' => AppColors.textSuccess,
    'danger' => AppColors.textDanger,
    'warning' => AppColors.textWarning,
    'primary' => AppColors.textInfo,
    _ => AppColors.textSecondary,
  };

  @override
  Widget build(BuildContext context) {
    final resume = ligne['resume'] as Json;
    final bacs = (ligne['bacs'] as List).cast<Json>();
    final morts = ligne['morts'] as int?;
    final alimentG = ligne['alimentG'] as int? ?? 0;
    final agents = (ligne['agents'] as List).join(', ');

    return Carte(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('${ligne['heure']}', style: styleTitre),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('${ligne['titre']}', style: styleTitre),
                    Text(
                      [
                        '${ligne['type']}',
                        if (agents.isNotEmpty) agents,
                      ].join(' · '),
                      style: styleDetail,
                    ),
                  ],
                ),
              ),
              Text(
                '${resume['texte']}',
                style: styleDetail.copyWith(
                  color: _couleur('${resume['couleur']}'),
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [for (final b in bacs) _Bac(bac: b)],
          ),
          if (alimentG > 0 || morts != null) ...[
            const SizedBox(height: 6),
            Text(
              [
                if (alimentG > 0)
                  '${(alimentG / 1000).toStringAsFixed(1).replaceAll('.', ',')} kg d\'aliment',
                if (morts != null)
                  morts == 0
                      ? 'aucun mort déclaré'
                      : '$morts mort${morts > 1 ? 's' : ''} relevé${morts > 1 ? 's' : ''}',
              ].join(' · '),
              style: styleDetail,
            ),
          ],
        ],
      ),
    );
  }
}

class _Bac extends StatelessWidget {
  const _Bac({required this.bac});

  final Json bac;

  @override
  Widget build(BuildContext context) {
    final (icone, couleur, texte) = switch ('${bac['etat']}') {
      'faite' => (
        Icons.check_circle,
        AppColors.textSuccess,
        bac['heureReelle'] != null ? '${bac['heureReelle']}' : 'fait',
      ),
      'en_retard' => (Icons.error, AppColors.textDanger, 'en retard'),
      'en_cours' => (Icons.timelapse, AppColors.textWarning, 'en cours'),
      'annulee' => (Icons.block, AppColors.textSecondary, 'annulée'),
      'prevue' => (Icons.event_repeat, AppColors.textSecondary, 'prévue'),
      _ => (Icons.radio_button_unchecked, AppColors.textSecondary, 'à faire'),
    };
    final morts = bac['morts'] as int?;
    final id = bac['activiteId'] as String?;

    return ActionChip(
      avatar: Icon(icone, size: 16, color: couleur),
      label: Text(
        '${bac['bac'] ?? bac['cycle'] ?? 'Cycle'} · $texte${morts == null ? '' : morts == 0 ? ' · 0 mort' : ' · $morts mort${morts > 1 ? 's' : ''}'}',
        style: styleDetail.copyWith(color: AppColors.textPrimary),
      ),
      onPressed: id == null
          ? null
          : () => context.push(RouteNames.patronActivityDetailPath(id)),
    );
  }
}
