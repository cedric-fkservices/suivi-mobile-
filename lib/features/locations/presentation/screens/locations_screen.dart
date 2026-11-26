import '../../../patron/presentation/fiche_bac_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../domain/entities/location_entity.dart';
import '../providers/location_providers.dart';
import 'create_location_screen.dart';

enum _LocationFilter { tous, bacs, batiments }

class LocationsScreen extends ConsumerStatefulWidget {
  const LocationsScreen({super.key});

  @override
  ConsumerState<LocationsScreen> createState() => _LocationsScreenState();
}

class _LocationsScreenState extends ConsumerState<LocationsScreen> {
  _LocationFilter _filter = _LocationFilter.tous;

  @override
  Widget build(BuildContext context) {
    final locationsAsync = ref.watch(locationsStreamProvider);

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
                    onPressed: () => Navigator.of(context).maybePop(),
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
                    child: Text(
                      'Emplacements',
                      style: TextStyle(
                        fontFamily: AppTextStyles.fontFamily,
                        fontSize: 17,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (context) => const CreateLocationScreen(),
                        ),
                      );
                    },
                    icon: const Icon(Icons.add, color: AppColors.textPrimary),
                    tooltip: 'Ajouter un emplacement',
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(
                      minWidth: 44,
                      minHeight: 44,
                    ),
                  ),
                ],
              ),
            ),
            locationsAsync.when(
              data: (locations) => Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
                child: Row(
                  children: [
                    _Chip(
                      label: 'Tous (${locations.length})',
                      isActive: _filter == _LocationFilter.tous,
                      onTap: () =>
                          setState(() => _filter = _LocationFilter.tous),
                    ),
                    const SizedBox(width: 8),
                    _Chip(
                      label: 'Bacs',
                      isActive: _filter == _LocationFilter.bacs,
                      onTap: () =>
                          setState(() => _filter = _LocationFilter.bacs),
                    ),
                    const SizedBox(width: 8),
                    _Chip(
                      label: 'Bâtiments',
                      isActive: _filter == _LocationFilter.batiments,
                      onTap: () =>
                          setState(() => _filter = _LocationFilter.batiments),
                    ),
                  ],
                ),
              ),
              loading: () => const SizedBox.shrink(),
              error: (error, stack) => const SizedBox.shrink(),
            ),
            Expanded(
              child: locationsAsync.when(
                data: (locations) {
                  final visible = switch (_filter) {
                    _LocationFilter.tous => locations,
                    _LocationFilter.bacs =>
                      locations.where((l) => l.type.isBac).toList(),
                    _LocationFilter.batiments =>
                      locations.where((l) => l.type.isBatiment).toList(),
                  };

                  if (visible.isEmpty) {
                    return const Center(
                      child: Text(
                        'Aucun emplacement trouvé.',
                        style: TextStyle(
                          fontFamily: AppTextStyles.fontFamily,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    );
                  }

                  return ListView.separated(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                    itemCount: visible.length,
                    separatorBuilder: (context, index) =>
                        const SizedBox(height: 10),
                    itemBuilder: (context, index) =>
                        _LocationCard(location: visible[index]),
                  );
                },
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (error, stack) => Center(
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Text(
                      'Erreur lors du chargement : $error',
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: AppColors.textDanger),
                    ),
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

class _Chip extends StatelessWidget {
  const _Chip({
    required this.label,
    required this.isActive,
    required this.onTap,
  });

  final String label;
  final bool isActive;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(999),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: isActive ? AppColors.bgPrimary : AppColors.bgSurface,
          borderRadius: BorderRadius.circular(999),
          border: isActive ? null : Border.all(color: AppColors.borderDefault),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontFamily: AppTextStyles.fontFamily,
            fontSize: 12,
            fontWeight: FontWeight.w500,
            color: isActive ? AppColors.textInverse : AppColors.textSecondary,
          ),
        ),
      ),
    );
  }
}

class _LocationCard extends StatelessWidget {
  const _LocationCard({required this.location});

  final LocationEntity location;

  (String, Color, Color) get _statut {
    if (location.type.isBatiment) {
      return ('—', AppColors.bgNeutralSubtle, AppColors.textSecondary);
    }
    if (location.disponiblePourNouveauLot) {
      return ('Libre', AppColors.bgSuccessSubtle, AppColors.textSuccess);
    }
    return ('Occupé', AppColors.bgInfoSubtle, AppColors.textInfo);
  }

  Color get _iconBg {
    if (location.type.isBatiment) {
      return AppColors.bgNeutralSubtle;
    }
    return location.disponiblePourNouveauLot
        ? AppColors.bgSuccessSubtle
        : AppColors.bgInfoSubtle;
  }

  Color get _iconFg {
    if (location.type.isBatiment) {
      return AppColors.iconNeutral;
    }
    return location.disponiblePourNouveauLot
        ? AppColors.iconSuccess
        : AppColors.textInfo;
  }

  @override
  Widget build(BuildContext context) {
    final (statutLabel, statutBg, statutFg) = _statut;
    final sousTitre = location.type.isBatiment
        ? location.description
        : '${location.type.label} · ${location.capaciteMax} animaux max';

    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: () => _actions(context),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: AppColors.bgSurface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.borderDefault),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: _iconBg,
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: Icon(
                  Icons.location_on_outlined,
                  size: 18,
                  color: _iconFg,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      location.nom,
                      style: const TextStyle(
                        fontFamily: AppTextStyles.fontFamily,
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      sousTitre,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontFamily: AppTextStyles.fontFamily,
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: statutBg,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 6,
                      height: 6,
                      decoration: BoxDecoration(
                        color: statutFg,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Text(
                      statutLabel,
                      style: TextStyle(
                        fontFamily: AppTextStyles.fontFamily,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: statutFg,
                      ),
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

  Future<void> _actions(BuildContext context) async {
    final action = await showModalBottomSheet<String>(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(title: Text(location.nom, style: AppTextStyles.headingMd)),
            ListTile(
              leading: const Icon(Icons.dashboard_outlined),
              title: const Text('Fiche du bac'),
              subtitle: const Text('Cycle, historique, morts, pesées, activités'),
              onTap: () => Navigator.of(context).pop('fiche'),
            ),
            ListTile(
              leading: const Icon(Icons.edit_outlined),
              title: const Text('Modifier'),
              onTap: () => Navigator.of(context).pop('modifier'),
            ),
            ListTile(
              leading: const Icon(
                Icons.delete_outline,
                color: AppColors.textDanger,
              ),
              title: const Text(
                'Supprimer',
                style: TextStyle(color: AppColors.textDanger),
              ),
              onTap: () => Navigator.of(context).pop('supprimer'),
            ),
          ],
        ),
      ),
    );
    if (!context.mounted || action == null) return;

    if (action == 'fiche') {
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => FicheBacScreen(emplacementId: location.id),
        ),
      );
      return;
    }

    if (action == 'modifier') {
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => CreateLocationScreen(location: location),
        ),
      );
      return;
    }

    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Supprimer l'emplacement"),
        content: Text(
          'Supprimer « ${location.nom} » ? Ses rations d\'alimentation seront aussi supprimées.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Retour'),
          ),
          TextButton(
            style: TextButton.styleFrom(foregroundColor: AppColors.textDanger),
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Supprimer'),
          ),
        ],
      ),
    );
    if (ok != true || !context.mounted) return;

    final container = ProviderScope.containerOf(context);
    final supprime = await container
        .read(locationControllerProvider.notifier)
        .deleteLocation(location.id);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          supprime
              ? 'Emplacement supprimé.'
              : '${container.read(locationControllerProvider).error}',
        ),
        backgroundColor: supprime
            ? AppColors.textSuccess
            : AppColors.textDanger,
      ),
    );
  }
}
