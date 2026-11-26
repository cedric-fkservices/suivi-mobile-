import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/providers/connectivity_providers.dart';
import '../../../../core/router/route_names.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/bottom_action_bar.dart';
import '../../../../core/utils/date_format.dart';
import '../../../activities/domain/repositories/activity_repository.dart';
import '../../../activities/presentation/providers/activity_providers.dart';

class AgentSyncScreen extends ConsumerStatefulWidget {
  const AgentSyncScreen({super.key});

  @override
  ConsumerState<AgentSyncScreen> createState() => _AgentSyncScreenState();
}

class _AgentSyncScreenState extends ConsumerState<AgentSyncScreen> {
  bool _retrying = false;

  Future<void> _toutReessayer() async {
    setState(() => _retrying = true);
    try {
      final restantes = await ref
          .read(activityRepositoryProvider)
          .flushPendingProofs();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              restantes == 0 ? 'Synchronisation effectuée.' : 'Toujours hors ligne — nouvelle tentative au retour du réseau.',
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _retrying = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isOnline = ref.watch(isOnlineProvider);
    final pending =
        ref.watch(pendingSyncStreamProvider).value ??
        const <PendingProofInfo>[];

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
                    onPressed: () => context.canPop()
                        ? context.pop()
                        : context.go(RouteNames.agentHome),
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
                  const Text('Synchronisation', style: AppTextStyles.headingMd),
                ],
              ),
            ),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
              color: isOnline
                  ? AppColors.bgSuccessSubtle
                  : AppColors.bgPrimarySubtle,
              child: Row(
                children: [
                  Icon(
                    isOnline ? Icons.wifi : Icons.wifi_off,
                    size: 16,
                    color: isOnline
                        ? AppColors.textSuccess
                        : AppColors.textAccent,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    isOnline
                        ? (pending.isEmpty
                              ? 'En ligne — tout est synchronisé'
                              : 'En ligne — envoi en cours (${pending.length})')
                        : 'Mode hors ligne — ${pending.length} élément(s) en attente',
                    style: AppTextStyles.bodySm.copyWith(
                      color: isOnline
                          ? AppColors.textSuccess
                          : AppColors.textAccent,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: pending.isEmpty
                  ? const Center(
                      child: Padding(
                        padding: EdgeInsets.all(24),
                        child: Text(
                          "Rien à synchroniser : toutes vos activités sont à jour sur le serveur.",
                          textAlign: TextAlign.center,
                          style: AppTextStyles.bodySm,
                        ),
                      ),
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.all(20),
                      itemCount: pending.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 10),
                      itemBuilder: (context, index) {
                        final activite = pending[index];
                        return Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 12,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.bgSurface,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: AppColors.borderDefault),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                isOnline ? Icons.sync : Icons.schedule,
                                size: 18,
                                color: isOnline
                                    ? AppColors.textAccent
                                    : AppColors.textSecondary,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      activite.titre,
                                      style: AppTextStyles.bodyMdMedium,
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      'Réalisée ${DateFr.quandEtHeure(activite.realiseeLe).toLowerCase()} · '
                                      '${isOnline ? "envoi en cours" : "en attente du réseau"}',
                                      style: AppTextStyles.bodySm.copyWith(
                                        color: isOnline
                                            ? AppColors.textAccent
                                            : AppColors.textSecondary,
                                      ),
                                    ),
                                  ],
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
      ),
      bottomNavigationBar: pending.isEmpty
          ? null
          : BottomActionBar(
              label: 'Tout réessayer',
              isLoading: _retrying,
              onPressed: _toutReessayer,
            ),
    );
  }
}
