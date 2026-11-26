import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/router/route_names.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../auth/domain/entities/user_entity.dart';
import '../../../auth/presentation/providers/auth_providers.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final userAsync = ref.watch(authStateChangesProvider);

    return Scaffold(
      backgroundColor: AppColors.bgCanvas,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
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
                  const Expanded(
                    child: Text('Profil', style: AppTextStyles.headingMd),
                  ),
                ],
              ),
            ),
            Expanded(
              child: userAsync.when(
                data: (user) => user == null
                    ? const Center(child: Text('Aucun utilisateur connecté.'))
                    : _ProfileBody(user: user),
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (error, stack) => Center(
                  child: Text(
                    'Erreur : $error',
                    style: const TextStyle(color: AppColors.textDanger),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ProfileBody extends ConsumerWidget {
  const _ProfileBody({required this.user});

  final UserEntity user;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final initiales = user.nom.trim().isEmpty
        ? '?'
        : user.nom
              .trim()
              .split(RegExp(r'\s+'))
              .map((mot) => mot[0])
              .take(2)
              .join()
              .toUpperCase();

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
      children: [
        Center(
          child: Column(
            children: [
              Container(
                width: 72,
                height: 72,
                alignment: Alignment.center,
                decoration: const BoxDecoration(
                  color: AppColors.bgPrimarySubtle,
                  shape: BoxShape.circle,
                ),
                child: Text(
                  initiales,
                  style: AppTextStyles.headingLg.copyWith(
                    color: AppColors.textAccent,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Text(user.nom, style: AppTextStyles.headingMd),
              const SizedBox(height: 4),
              Text(
                user.isPatron ? 'Patron' : 'Agent',
                style: AppTextStyles.bodySm,
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),
        DecoratedBox(
          decoration: BoxDecoration(
            color: AppColors.bgSurface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.borderDefault),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: Column(
              children: [
                _InfoRow(
                  icon: Icons.phone_outlined,
                  label: 'Téléphone',
                  value: user.telephone,
                ),
                const Divider(height: 1, color: AppColors.borderDefault),
                if (user.isPatron)
                  _InfoRow(
                    icon: Icons.verified_user_outlined,
                    label: 'Statut du compte',
                    value: user.actif ? 'Actif' : 'Inactif',
                  )
                else
                  const _InfoRow(
                    icon: Icons.info_outline,
                    label: "Version de l'application",
                    value: '1.0.0 (MVP)',
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 24),
        SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            onPressed: () => ref.read(authControllerProvider.notifier).logout(),
            icon: const Icon(Icons.logout, color: AppColors.textDanger),
            label: const Text(
              'Déconnexion',
              style: TextStyle(color: AppColors.textDanger),
            ),
            style: OutlinedButton.styleFrom(
              side: const BorderSide(color: AppColors.textDanger),
            ),
          ),
        ),
      ],
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        children: [
          Icon(icon, size: 16, color: AppColors.textSecondary),
          const SizedBox(width: 12),
          Expanded(child: Text(label, style: AppTextStyles.bodySm)),
          Text(value, style: AppTextStyles.bodyMdMedium),
        ],
      ),
    );
  }
}
