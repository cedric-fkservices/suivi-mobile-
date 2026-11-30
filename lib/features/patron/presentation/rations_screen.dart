import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../data/patron_service.dart';
import 'patron_providers.dart';
import 'ration_form_screen.dart';
import 'widgets/ecran_patron.dart';

/// Alimentation : l'aliment, les repas (heure et part de chacun) et les agents qui nourrissent, bac par bac.
class RationsScreen extends ConsumerWidget {
  const RationsScreen({super.key});

  /// Texte des bols (« 3 bols de 500 g + 3 bols de 100 g ») quand le patron a défini ses bols, sinon rien.
  static String _texteBols(Object? repas) {
    final bols = repas is Map ? repas['bols'] : null;
    final texte = bols is Map ? bols['texte'] as String? : null;
    return texte == null || texte.isEmpty ? '' : '\n$texte';
  }

  Future<void> _agir(
    BuildContext context,
    WidgetRef ref,
    Future<void> Function() action,
    String ok,
  ) async {
    try {
      await action();
      ref.invalidate(rationsProvider);
      if (context.mounted) message(context, ok);
    } catch (e) {
      if (context.mounted) message(context, e.toString(), erreur: true);
    }
  }

  void _formulaire(BuildContext context, [Json? ration]) {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => RationFormScreen(ration: ration)),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final rations = ref.watch(rationsProvider);
    final service = ref.read(patronServiceProvider);

    return EcranPatron(
      titre: 'Alimentation',
      bouton: FloatingActionButton.extended(
        onPressed: () => _formulaire(context),
        icon: const Icon(Icons.add),
        label: const Text('Ration'),
      ),
      child: Chargement<List<Json>>(
        valeur: rations,
        builder: (liste) {
          if (liste.isEmpty) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'Aucune ration.\nAppuyez sur « Ration » pour choisir l\'aliment et les repas d\'un bac : le grammage vient de la ration conseillée du cycle.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: AppColors.textSecondary),
                ),
              ),
            );
          }
          return RefreshIndicator(
            onRefresh: () async => ref.refresh(rationsProvider.future),
            child: ListView.separated(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 90),
              itemCount: liste.length,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (context, i) {
                final r = liste[i];
                final actif = r['actif'] == true;
                final repas = (r['repas'] as List).cast<Json>();
                final id = '${r['id']}';
                return Opacity(
                  opacity: actif ? 1 : .55,
                  child: Carte(
                    onTap: () => _formulaire(context, r),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                '${r['emplacement']} · ${r['aliment']}',
                                style: styleTitre,
                              ),
                            ),
                            Text(
                              '${r['grammesJour']} g/jour',
                              style: styleTitre,
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          [
                            if (r['conseilleG'] != null)
                              'Conseillé : ${r['conseilleG']} g/jour',
                            if (r['fixeeParPatron'] == true)
                              'fixée par vous',
                            if (!actif) 'en pause',
                          ].join(' · '),
                          style: styleDetail,
                        ),
                        const SizedBox(height: 6),
                        Wrap(
                          spacing: 6,
                          runSpacing: 4,
                          children: [
                            for (final m in repas)
                              Chip(
                                visualDensity: VisualDensity.compact,
                                label: Text(
                                  '${m['heure']} · ${m['part']} % · ${m['grammes']} g'
                                  '${_texteBols(m)}',
                                  style: styleDetail.copyWith(
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                              ),
                          ],
                        ),
                        Wrap(
                          children: [
                            TextButton(
                              onPressed: () => _agir(
                                context,
                                ref,
                                () => service.basculerRation(id),
                                actif ? 'Ration mise en pause.' : 'Ration reprise.',
                              ),
                              child: Text(actif ? 'Pause' : 'Reprendre'),
                            ),
                            TextButton(
                              onPressed: () => _agir(
                                context,
                                ref,
                                () => service.recalculerRation(id),
                                'Grammage recalculé sur la ration conseillée.',
                              ),
                              child: const Text('Recalculer'),
                            ),
                            TextButton(
                              onPressed: () async {
                                if (await confirmer(
                                      context,
                                      'Supprimer cette ration et ses nourrissages à venir ?',
                                    ) &&
                                    context.mounted) {
                                  await _agir(
                                    context,
                                    ref,
                                    () => service.supprimerRation(id),
                                    'Ration supprimée.',
                                  );
                                }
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
          );
        },
      ),
    );
  }
}
