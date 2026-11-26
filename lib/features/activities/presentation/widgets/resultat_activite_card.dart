import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers/api_providers.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';

class ResultatActivite {
  const ResultatActivite({
    required this.titre,
    required this.lignes,
    required this.attendu,
  });

  final String titre;
  final List<(String, String)> lignes;
  final bool attendu;

  factory ResultatActivite.fromJson(Map<String, dynamic> json) =>
      ResultatActivite(
        titre: json['titre'] as String? ?? '',
        attendu: json['attendu'] as bool? ?? false,
        lignes: (json['lignes'] as List<dynamic>? ?? [])
            .map((l) => (l as List<dynamic>))
            .where((l) => l.length >= 2)
            .map((l) => (l[0].toString(), l[1].toString()))
            .toList(),
      );
}

final resultatActiviteProvider = FutureProvider.autoDispose
    .family<ResultatActivite?, String>((ref, cle) async {
      final id = cle.split('|').first;
      final json =
          await ref.watch(apiClientProvider).get('/activities/$id')
              as Map<String, dynamic>;
      final data = json['data'] as Map<String, dynamic>?;
      final resultat = data?['resultat'];
      return resultat is Map<String, dynamic>
          ? ResultatActivite.fromJson(resultat)
          : null;
    });

class ResultatActiviteCard extends ConsumerWidget {
  const ResultatActiviteCard({
    required this.activityId,
    required this.etat,
    super.key,
  });

  final String activityId;
  final String etat;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final resultat = ref
        .watch(resultatActiviteProvider('$activityId|$etat'))
        .value;
    if (resultat == null || resultat.lignes.isEmpty) {
      return const SizedBox.shrink();
    }

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(top: 16),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.bgSurface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: resultat.attendu
              ? AppColors.borderDefault
              : AppColors.bgPrimary,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(resultat.titre, style: AppTextStyles.bodyMdMedium),
          const SizedBox(height: 8),
          for (final (libelle, valeur) in resultat.lignes)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    flex: 4,
                    child: Text(libelle, style: AppTextStyles.bodySm),
                  ),
                  Expanded(
                    flex: 5,
                    child: Text(valeur, style: AppTextStyles.bodyMdMedium),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
