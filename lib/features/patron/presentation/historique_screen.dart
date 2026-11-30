import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../data/patron_service.dart';
import 'patron_providers.dart';
import 'widgets/ecran_patron.dart';

String _nb(num? v, [int d = 1]) =>
    v == null ? '—' : v.toStringAsFixed(d).replaceAll('.', ',');

String _jour(String? iso) {
  if (iso == null || iso.length < 10) return '—';
  return '${iso.substring(8, 10)}/${iso.substring(5, 7)}/${iso.substring(0, 4)}';
}

String _fcfa(num? v) {
  final entier = (v ?? 0).round().toString();
  final tampon = StringBuffer();
  for (var i = 0; i < entier.length; i++) {
    if (i > 0 && (entier.length - i) % 3 == 0) tampon.write(' ');
    tampon.write(entier[i]);
  }
  return '$tampon FCFA';
}

/// Historique d'un cycle (avec son bilan) ou d'un bac : ce qui s'est passé, dans l'ordre, comme sur le web.
class HistoriqueScreen extends ConsumerWidget {
  const HistoriqueScreen.cycle({required String this.lotId, this.titre, super.key})
    : emplacementId = null;

  const HistoriqueScreen.bac({required String this.emplacementId, this.titre, super.key})
    : lotId = null;

  final String? lotId;
  final String? emplacementId;
  final String? titre;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final donnees = lotId != null
        ? ref.watch(historiqueCycleProvider(lotId!))
        : ref.watch(historiqueBacProvider(emplacementId!));

    return EcranPatron(
      titre: titre ?? (lotId != null ? 'Historique du cycle' : 'Historique du bac'),
      child: Chargement<Json>(
        valeur: donnees,
        builder: (d) {
          final bilan = d['bilan'] as Json?;
          final evenements = (d['evenements'] as List).cast<Json>();

          return ListView(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
            children: [
              if (bilan != null) _Bilan(b: bilan),
              if (evenements.isEmpty)
                const Padding(
                  padding: EdgeInsets.all(24),
                  child: Text('Rien à raconter pour l\'instant.', textAlign: TextAlign.center, style: styleDetail),
                ),
              for (final e in evenements) _Evenement(e: e),
            ],
          );
        },
      ),
    );
  }
}

class _Bilan extends StatelessWidget {
  const _Bilan({required this.b});

  final Json b;

  @override
  Widget build(BuildContext context) {
    final fin = b['fin'] as String?;
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Carte(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Bilan du cycle', style: styleTitre),
            const SizedBox(height: 6),
            Text(
              'Du ${_jour(b['debut'] as String?)}${fin == null ? ' à ce jour' : ' au ${_jour(fin)}'} · ${b['dureeJours']} jours',
              style: styleDetail,
            ),
            Text('${b['depart']} poissons au départ · ${b['presents']} présents', style: styleDetail),
            Text(
              'Vendus : ${b['vendus']} (${_nb(b['vendusPourcent'] as num)} %) · morts : ${b['morts']} (${_nb(b['mortsPourcent'] as num)} %)',
              style: styleDetail,
            ),
            if ((b['sortisSansVente'] as num) > 0)
              Text('Sortis sans vente : ${b['sortisSansVente']}', style: styleDetail),
            Text(
              '${_nb(b['kg'] as num)} kg vendus pour ${_fcfa(b['montantFcfa'] as num)}',
              style: styleDetail,
            ),
            if (b['prixMoyenKg'] != null)
              Text(
                'Prix moyen : ${_fcfa(b['prixMoyenKg'] as num)}/kg${b['poidsMoyenVenteG'] == null ? '' : ' · ${_nb(b['poidsMoyenVenteG'] as num, 0)} g par poisson vendu'}',
                style: styleDetail,
              ),
          ],
        ),
      ),
    );
  }
}

class _Evenement extends StatelessWidget {
  const _Evenement({required this.e});

  final Json e;

  static const _couleurs = <String, Color>{
    'debut': AppColors.textPrimary,
    'affectation': AppColors.textPrimary,
    'calibrage': AppColors.textWarning,
    'tri': AppColors.textWarning,
    'vente': AppColors.textSuccess,
    'paiement': AppColors.textSuccess,
    'correction': AppColors.textSecondary,
    'annulation': AppColors.textDanger,
    'vide': AppColors.textSecondary,
    'cloture': AppColors.textPrimary,
  };

  @override
  Widget build(BuildContext context) {
    final quand = '${e['quand']}';
    final heure = e['heureConnue'] == true && quand.length >= 16
        ? quand.substring(11, 16)
        : 'heure non notée';
    final couleur = _couleurs['${e['type']}'] ?? AppColors.textPrimary;

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 84,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(_jour(quand), style: styleTitre),
                Text(heure, style: styleDetail),
              ],
            ),
          ),
          Container(width: 3, height: 48, margin: const EdgeInsets.only(right: 10), color: couleur),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${e['titre']}${e['cycle'] == null ? '' : ' · ${e['cycle']}'}',
                  style: styleTitre.copyWith(color: couleur),
                ),
                for (final d in (e['details'] as List)) Text('$d', style: styleDetail),
                if (e['auteur'] != null) Text('par ${e['auteur']}', style: styleDetail),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
