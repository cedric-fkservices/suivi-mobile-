import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/router/route_names.dart';
import '../../../core/theme/app_colors.dart';
import '../data/patron_service.dart';
import 'historique_screen.dart';
import 'patron_providers.dart';
import 'widgets/ecran_patron.dart';

String _jour(String? iso) {
  if (iso == null || iso.length < 10) return '—';
  return '${iso.substring(8, 10)}/${iso.substring(5, 7)}/${iso.substring(0, 4)}';
}

String _nb(num? v, [int d = 1]) =>
    v == null ? '—' : v.toStringAsFixed(d).replaceAll('.', ',');

/// Fiche d'un bac : le cycle qu'il contient, les cycles passés, ses morts, ses pesées, ses rations et ses activités.
class FicheBacScreen extends ConsumerWidget {
  const FicheBacScreen({required this.emplacementId, super.key});

  final String emplacementId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final fiche = ref.watch(ficheBacProvider(emplacementId));

    return EcranPatron(
      titre: fiche.value?['nom'] as String? ?? 'Fiche du bac',
      child: Chargement<Json>(
        valeur: fiche,
        builder: (f) => RefreshIndicator(
          onRefresh: () async => ref.refresh(ficheBacProvider(emplacementId).future),
          child: _Corps(f: f, emplacementId: emplacementId),
        ),
      ),
    );
  }
}

class _Corps extends StatelessWidget {
  const _Corps({required this.f, required this.emplacementId});

  final Json f;
  final String emplacementId;

  @override
  Widget build(BuildContext context) {
    final enCours = f['enCours'] as Json?;
    List<Json> l(String c) => (f[c] as List).cast<Json>();

    Widget section(String titre, List<Widget> enfants, {String? vide}) =>
        Padding(
          padding: const EdgeInsets.only(bottom: 14),
          child: Carte(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(titre, style: styleTitre),
                const SizedBox(height: 8),
                if (enfants.isEmpty)
                  Text(vide ?? 'Rien pour le moment.', style: styleDetail),
                ...enfants,
              ],
            ),
          ),
        );

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
      children: [
        Text('${f['type'] ?? ''}', style: styleDetail),
        const SizedBox(height: 8),
        Align(
          alignment: Alignment.centerLeft,
          child: OutlinedButton.icon(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => HistoriqueScreen.bac(
                  emplacementId: emplacementId,
                  titre: 'Historique · ${f['nom'] ?? 'bac'}',
                ),
              ),
            ),
            icon: const Icon(Icons.history, size: 18),
            label: const Text('Historique du bac'),
          ),
        ),
        const SizedBox(height: 8),
        section(
          'Cycle actuel',
          enCours == null
              ? []
              : [
                  Text('${enCours['cycle']} · ${enCours['espece']}', style: styleTitre),
                  const SizedBox(height: 4),
                  Text(
                    '${enCours['effectifActuel']} poissons (${enCours['effectifInitial']} au départ) depuis le ${_jour(enCours['depuis'] as String?)}',
                    style: styleDetail,
                  ),
                  Text(
                    'Poids moyen : ${enCours['poidsMoyenG'] == null ? '—' : '${_nb(enCours['poidsMoyenG'] as num)} g'}',
                    style: styleDetail,
                  ),
                  Text(
                    'Mortalité depuis l\'arrivée ou le dernier calibrage : ${enCours['mortsDepuisArrivee']} mort(s), ${_nb(enCours['tauxMortalitePourcent'] as num, 2)} %',
                    style: styleDetail,
                  ),
                ],
          vide: 'Ce bac est libre : aucun cycle n\'y est en cours.',
        ),
        section(
          'Rations actives',
          [
            for (final r in l('rations'))
              Text('${r['aliment']} : ${r['grammesJour']} g par jour', style: styleDetail),
          ],
          vide: 'Aucune ration active sur ce bac.',
        ),
        section(
          'Cycles passés par ce bac',
          [
            for (final h in l('historique'))
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Text(
                  '${h['cycle']} · du ${_jour(h['debut'] as String?)} ${h['fin'] == null ? '(en cours)' : 'au ${_jour(h['fin'] as String?)}'}\n'
                  '${h['effectifInitial']} au départ${h['recolte'] != null ? ', ${h['recolte']} récoltés' : ''}${switch ('${h['origine']}') {
                    'calibrage' => ' · issu d\'un calibrage',
                    'tri' => ' · issu d\'un tri',
                    _ => '',
                  }}',
                  style: styleDetail,
                ),
              ),
          ],
        ),
        section(
          'Derniers morts',
          [
            for (final m in l('morts'))
              Text(
                '${_jour(m['date'] as String?)} · ${m['nombre']} mort(s)${m['constateAuCalibrage'] == true ? ' (constatés au calibrage)' : ''}${(m['motif'] ?? '').toString().isEmpty ? '' : ' · ${m['motif']}'}',
                style: styleDetail,
              ),
          ],
          vide: 'Aucun mort enregistré dans ce bac.',
        ),
        section(
          'Dernières pesées',
          [
            for (final p in l('pesees'))
              Text(
                '${_jour(p['date'] as String?)} · ${_nb(p['poidsMoyenG'] as num)} g de moyenne sur ${p['nombrePesees']} poissons',
                style: styleDetail,
              ),
          ],
          vide: 'Aucune pesée dans ce bac.',
        ),
        section(
          'Activités du bac',
          [
            for (final a in l('activites'))
              InkWell(
                onTap: () => context.push(
                  RouteNames.patronActivityDetailPath('${a['id']}'),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 5),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          '${a['titre']}\n${_jour((a['heurePrevue'] as String).substring(0, 10))} · ${a['agent'] ?? '—'}',
                          style: styleDetail.copyWith(color: AppColors.textPrimary),
                        ),
                      ),
                      Text(
                        switch ('${a['status']}') {
                          'realisee' => a['nombreMorts'] == 0
                              ? 'faite · aucun mort déclaré'
                              : 'faite',
                          'enCours' => 'en cours',
                          'annulee' => 'annulée',
                          _ => 'à faire',
                        },
                        style: styleDetail,
                      ),
                    ],
                  ),
                ),
              ),
          ],
          vide: 'Aucune activité sur ce bac.',
        ),
      ],
    );
  }
}
