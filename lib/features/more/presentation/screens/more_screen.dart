import 'package:aqua_gestion/core/router/route_names.dart';
import 'package:aqua_gestion/core/site/site_providers.dart';
import 'package:aqua_gestion/core/theme/app_colors.dart';
import 'package:aqua_gestion/core/theme/app_text_styles.dart';
import 'package:aqua_gestion/features/activities/presentation/screens/activity_templates_screen.dart';
import 'package:aqua_gestion/features/activities/presentation/screens/agent_stats_screen.dart';
import 'package:aqua_gestion/features/activities/presentation/screens/planning_screen.dart';
import 'package:aqua_gestion/features/auth/presentation/providers/auth_providers.dart';
import 'package:aqua_gestion/features/patron/presentation/journal_screen.dart';
import 'package:aqua_gestion/features/patron/presentation/parametres_screens.dart';
import 'package:aqua_gestion/features/patron/presentation/rations_screen.dart';
import 'package:aqua_gestion/features/patron/presentation/ventes_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

class MoreScreen extends ConsumerWidget {
  const MoreScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      backgroundColor: AppColors.bgCanvas,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(20, 8, 20, 12),
              child: Text('Plus', style: AppTextStyles.headingLg),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                children: [
                  const _SectionLabel('SITE'),
                  const SizedBox(height: 8),
                  const _SitePicker(),
                  const SizedBox(height: 14),
                  const _SectionLabel('GESTION'),
                  const SizedBox(height: 8),
                  _MenuCard(
                    children: [
                      _MenuItem(
                        icon: Icons.location_on_outlined,
                        label: 'Emplacements',
                        onTap: () => context.push(RouteNames.locations),
                      ),
                      _MenuItem(
                        icon: Icons.scale_outlined,
                        label: 'Suivi des cycles et rations',
                        onTap: () => context.push(RouteNames.suivi),
                      ),
                      _MenuItem(
                        icon: Icons.calendar_view_week_outlined,
                        label: 'Planning de la semaine',
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => const PlanningScreen(),
                          ),
                        ),
                      ),
                      _MenuItem(
                        icon: Icons.menu_book_outlined,
                        label: 'Journal du jour',
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute(builder: (_) => const JournalScreen()),
                        ),
                      ),
                      _MenuItem(
                        icon: Icons.set_meal_outlined,
                        label: 'Alimentation et repas',
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute(builder: (_) => const RationsScreen()),
                        ),
                      ),
                      _MenuItem(
                        icon: Icons.sell_outlined,
                        label: 'Ventes',
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute(builder: (_) => const VentesScreen()),
                        ),
                      ),
                      _MenuItem(
                        icon: Icons.notifications_active_outlined,
                        label: 'Rappels',
                        onTap: () => context.push(RouteNames.rappels),
                      ),
                      _MenuItem(
                        icon: Icons.repeat,
                        label: 'Répétitions',
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => const ActivityTemplatesScreen(),
                          ),
                        ),
                      ),
                      _MenuItem(
                        icon: Icons.bar_chart_outlined,
                        label: 'Statistiques des agents',
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => const AgentStatsScreen(),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  const _SectionLabel('PARAMÈTRES'),
                  const SizedBox(height: 8),
                  _MenuCard(
                    children: [
                      _MenuItem(
                        icon: Icons.tune,
                        label: 'Réglages, types et espèces',
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute(builder: (_) => const ParametresScreen()),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  const _SectionLabel('ADMINISTRATION'),
                  const SizedBox(height: 8),
                  _MenuCard(
                    children: [
                      _MenuItem(
                        icon: Icons.business_outlined,
                        label: 'Exploitations & sites',
                        onTap: () => context.push(RouteNames.exploitations),
                      ),
                      _MenuItem(
                        icon: Icons.people_outline,
                        label: 'Utilisateurs',
                        onTap: () => context.push(RouteNames.users),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  const _SectionLabel('COMPTE'),
                  const SizedBox(height: 8),
                  _MenuCard(
                    children: [
                      _MenuItem(
                        icon: Icons.person_outline,
                        label: 'Profil',
                        onTap: () => context.push(RouteNames.profile),
                      ),
                      _MenuItem(
                        icon: Icons.logout,
                        label: 'Déconnexion',
                        color: AppColors.textDanger,
                        onTap: () =>
                            ref.read(authControllerProvider.notifier).logout(),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SitePicker extends ConsumerWidget {
  const _SitePicker();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sites = ref.watch(sitesProvider).value ?? const <SiteEntity>[];
    final choisi = ref.watch(selectedSiteProvider).value;
    final courant = sites.where((s) => s.id == choisi).firstOrNull;
    final label = courant != null
        ? '${courant.nom} (${courant.code})'
        : sites.length > 1
        ? 'Tous les sites'
        : sites.isEmpty
        ? 'Aucun site'
        : '${sites.first.nom} (${sites.first.code})';

    return _MenuCard(
      children: [
        _MenuItem(
          icon: Icons.place_outlined,
          label: label,
          onTap: () async {
            final selection = await showModalBottomSheet<String>(
              context: context,
              isScrollControlled: true,
              builder: (context) => SafeArea(
                child: ListView(
                  shrinkWrap: true,
                  children: [
                    if (sites.length > 1)
                      ListTile(
                        title: const Text('Tous les sites'),
                        selected: courant == null,
                        onTap: () => Navigator.of(context).pop(''),
                      ),
                    for (final site in sites)
                      ListTile(
                        title: Text(site.nom),
                        subtitle: Text(
                          '${site.exploitationNom} · ${site.code}',
                        ),
                        selected: courant?.id == site.id,
                        onTap: () => Navigator.of(context).pop(site.id),
                      ),
                  ],
                ),
              ),
            );
            if (selection != null) {
              await ref
                  .read(selectedSiteProvider.notifier)
                  .select(selection.isEmpty ? null : selection);
            }
          },
        ),
      ],
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(
        fontFamily: AppTextStyles.fontFamily,
        fontSize: 11,
        fontWeight: FontWeight.w600,
        color: AppColors.textSecondary,
      ),
    );
  }
}

class _MenuCard extends StatelessWidget {
  const _MenuCard({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.bgSurface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.borderDefault),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14),
        child: Column(children: children),
      ),
    );
  }
}

class _MenuItem extends StatelessWidget {
  const _MenuItem({
    required this.icon,
    required this.label,
    required this.onTap,
    this.color,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final itemColor = color ?? AppColors.textPrimary;
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 11),
        child: Row(
          children: [
            Icon(icon, size: 18, color: color ?? AppColors.iconNeutral),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  fontFamily: AppTextStyles.fontFamily,
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  color: itemColor,
                ),
              ),
            ),
            if (color == null)
              const Icon(
                Icons.chevron_right,
                size: 18,
                color: AppColors.iconNeutral,
              ),
          ],
        ),
      ),
    );
  }
}
