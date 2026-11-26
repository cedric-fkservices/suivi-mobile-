import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/utils/date_heure.dart';
import '../data/rappel_models.dart';
import 'rappel_form_screen.dart';
import 'rappels_providers.dart';

class RappelsScreen extends ConsumerWidget {
  const RappelsScreen({super.key});

  Future<void> _supprimer(
    BuildContext context,
    WidgetRef ref,
    RappelEntity rappel,
  ) async {
    final confirme = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Supprimer « ${rappel.titre} » ?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Annuler'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: TextButton.styleFrom(foregroundColor: AppColors.textDanger),
            child: const Text('Supprimer'),
          ),
        ],
      ),
    );
    if (confirme != true || !context.mounted) return;

    final messageur = ScaffoldMessenger.of(context);
    try {
      await ref.read(rappelServiceProvider).supprimer(rappel.id);
      ref.invalidate(rappelsProvider);
      messageur.showSnackBar(const SnackBar(content: Text('Rappel supprimé.')));
    } catch (e) {
      messageur.showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }

  void _ouvrirFormulaire(BuildContext context, [RappelEntity? rappel]) {
    Navigator.of(
      context,
    ).push(MaterialPageRoute(builder: (_) => RappelFormScreen(rappel: rappel)));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final rappelsAsync = ref.watch(rappelsProvider);

    return Scaffold(
      backgroundColor: AppColors.bgCanvas,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
              child: Row(
                children: [
                  IconButton(
                    onPressed: () => Navigator.of(context).maybePop(),
                    icon: const Icon(
                      Icons.chevron_left,
                      color: AppColors.textPrimary,
                    ),
                    tooltip: 'Retour',
                  ),
                  const Expanded(
                    child: Text(
                      'Rappels',
                      style: TextStyle(
                        fontFamily: AppTextStyles.fontFamily,
                        fontSize: 17,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () => _ouvrirFormulaire(context),
                    icon: const Icon(Icons.add, color: AppColors.textPrimary),
                    tooltip: 'Nouveau rappel',
                  ),
                ],
              ),
            ),
            Expanded(
              child: rappelsAsync.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (error, _) => Center(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Text(
                      error.toString(),
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: AppColors.textDanger),
                    ),
                  ),
                ),
                data: (rappels) {
                  if (rappels.isEmpty) {
                    return const Center(
                      child: Padding(
                        padding: EdgeInsets.all(24),
                        child: Text(
                          'Aucun rappel.\nAppuyez sur + pour en programmer un : il arrivera en notification sur votre téléphone.',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: AppColors.textSecondary),
                        ),
                      ),
                    );
                  }
                  return RefreshIndicator(
                    onRefresh: () async => ref.refresh(rappelsProvider.future),
                    child: ListView.separated(
                      padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
                      itemCount: rappels.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 10),
                      itemBuilder: (context, i) => _CarteRappel(
                        rappel: rappels[i],
                        onModifier: () =>
                            _ouvrirFormulaire(context, rappels[i]),
                        onSupprimer: () => _supprimer(context, ref, rappels[i]),
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CarteRappel extends StatelessWidget {
  const _CarteRappel({
    required this.rappel,
    required this.onModifier,
    required this.onSupprimer,
  });

  final RappelEntity rappel;
  final VoidCallback onModifier;
  final VoidCallback onSupprimer;

  @override
  Widget build(BuildContext context) {
    final lieux = rappel.emplacementNoms.join(', ');

    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.bgSurface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.borderDefault),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onModifier,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 4, 14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                rappel.envoye
                    ? Icons.notifications_none
                    : Icons.notifications_active_outlined,
                color: rappel.envoye
                    ? AppColors.textSecondary
                    : AppColors.bgPrimary,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      rappel.titre,
                      style: const TextStyle(
                        fontFamily: AppTextStyles.fontFamily,
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      dateHeureLisible(rappel.dateHeure),
                      style: const TextStyle(
                        fontFamily: AppTextStyles.fontFamily,
                        fontSize: 13,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    if (lieux.isNotEmpty)
                      Text(
                        lieux,
                        style: const TextStyle(
                          fontFamily: AppTextStyles.fontFamily,
                          fontSize: 13,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    Text(
                      rappel.envoye
                          ? 'Notification envoyée'
                          : rappel.avanceLibelle,
                      style: const TextStyle(
                        fontFamily: AppTextStyles.fontFamily,
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                onPressed: onSupprimer,
                icon: const Icon(
                  Icons.delete_outline,
                  color: AppColors.textDanger,
                ),
                tooltip: 'Supprimer',
              ),
            ],
          ),
        ),
      ),
    );
  }
}
