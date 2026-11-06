import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/providers/connectivity_providers.dart';
import '../../../../core/router/route_names.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';

class AgentConfirmationScreen extends ConsumerStatefulWidget {
  const AgentConfirmationScreen({this.enAttente = false, super.key});

  final bool enAttente;

  @override
  ConsumerState<AgentConfirmationScreen> createState() =>
      _AgentConfirmationScreenState();
}

class _AgentConfirmationScreenState
    extends ConsumerState<AgentConfirmationScreen> {
  @override
  void initState() {
    super.initState();
    Future.delayed(const Duration(milliseconds: 1400), () {
      if (mounted) context.go(RouteNames.agentHome);
    });
  }

  @override
  Widget build(BuildContext context) {
    final envoyee = !widget.enAttente && ref.watch(isOnlineProvider);

    return Scaffold(
      backgroundColor: AppColors.bgSurface,
      body: GestureDetector(
        onTap: () => context.go(RouteNames.agentHome),
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 88,
                height: 88,
                alignment: Alignment.center,
                decoration: const BoxDecoration(
                  color: AppColors.bgSuccessSubtle,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.check_circle_rounded,
                  size: 48,
                  color: AppColors.textSuccess,
                ),
              ),
              const SizedBox(height: 24),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 40),
                child: Text(
                  'Activité marquée comme réalisée',
                  textAlign: TextAlign.center,
                  style: AppTextStyles.headingMd,
                ),
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: AppColors.bgNeutralSubtle,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      envoyee ? Icons.cloud_done_outlined : Icons.schedule,
                      size: 14,
                      color: AppColors.textSecondary,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      envoyee
                          ? 'Envoyée au serveur'
                          : "En attente d'envoi (sans réseau)",
                      style: AppTextStyles.bodySm,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
