import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../domain/entities/lot_entity.dart';
import '../providers/lot_providers.dart';
import '../widgets/close_lot_sheet.dart';
import 'create_lot_screen.dart';
import 'lot_detail_screen.dart';

enum _LotFilter { actifs, clotures, tous }

class LotsScreen extends ConsumerStatefulWidget {
  const LotsScreen({super.key});

  @override
  ConsumerState<LotsScreen> createState() => _LotsScreenState();
}

class _LotsScreenState extends ConsumerState<LotsScreen> {
  _LotFilter _filter = _LotFilter.actifs;

  @override
  Widget build(BuildContext context) {
    final lotsAsync = ref.watch(lotsStreamProvider);

    return Scaffold(
      backgroundColor: AppColors.bgCanvas,
      floatingActionButton: FloatingActionButton(
        backgroundColor: AppColors.bgPrimary,
        shape: const CircleBorder(),
        onPressed: () {
          Navigator.of(context).push(
            MaterialPageRoute(builder: (context) => const CreateLotScreen()),
          );
        },
        child: const Icon(Icons.add, color: AppColors.textInverse),
      ),
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 10),
              child: Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Cycles',
                      style: TextStyle(
                        fontFamily: AppTextStyles.fontFamily,
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                  const Icon(
                    Icons.search,
                    size: 22,
                    color: AppColors.textPrimary,
                  ),
                ],
              ),
            ),
            lotsAsync.when(
              data: (lots) {
                final actifs = lots.where((l) => l.isActif).length;
                return Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
                  child: Row(
                    children: [
                      _Chip(
                        label: 'Actifs ($actifs)',
                        isActive: _filter == _LotFilter.actifs,
                        onTap: () =>
                            setState(() => _filter = _LotFilter.actifs),
                      ),
                      const SizedBox(width: 8),
                      _Chip(
                        label: 'Clôturés',
                        isActive: _filter == _LotFilter.clotures,
                        onTap: () =>
                            setState(() => _filter = _LotFilter.clotures),
                      ),
                      const SizedBox(width: 8),
                      _Chip(
                        label: 'Tous',
                        isActive: _filter == _LotFilter.tous,
                        onTap: () => setState(() => _filter = _LotFilter.tous),
                      ),
                    ],
                  ),
                );
              },
              loading: () => const SizedBox.shrink(),
              error: (error, stack) => const SizedBox.shrink(),
            ),
            Expanded(
              child: lotsAsync.when(
                data: (lots) {
                  final visible = switch (_filter) {
                    _LotFilter.actifs => lots.where((l) => l.isActif).toList(),
                    _LotFilter.clotures =>
                      lots.where((l) => l.isCloture).toList(),
                    _LotFilter.tous => lots,
                  };

                  if (visible.isEmpty) {
                    return const Center(
                      child: Text(
                        'Aucun cycle trouvé.',
                        style: TextStyle(
                          fontFamily: AppTextStyles.fontFamily,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    );
                  }

                  return ListView.separated(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 90),
                    itemCount: visible.length,
                    separatorBuilder: (context, index) =>
                        const SizedBox(height: 10),
                    itemBuilder: (context, index) =>
                        _LotCard(lot: visible[index]),
                  );
                },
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

class _LotCard extends StatelessWidget {
  const _LotCard({required this.lot});

  final LotEntity lot;

  (String, Color, Color) get _badge {
    return lot.isActif
        ? ('Actif', AppColors.bgSuccessSubtle, AppColors.textSuccess)
        : ('Clôturé', AppColors.bgNeutralSubtle, AppColors.textSecondary);
  }

  @override
  Widget build(BuildContext context) {
    final (badgeLabel, badgeBg, badgeFg) = _badge;
    final progression = lot.effectifInitial == 0
        ? 0.0
        : lot.effectifActuel / lot.effectifInitial;

    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: () {
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (context) => LotDetailScreen(lotId: lot.id),
          ),
        );
      },
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: AppColors.bgSurface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.borderDefault),
        ),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Cycle ${lot.code}',
                          style: const TextStyle(
                            fontFamily: AppTextStyles.fontFamily,
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${lot.emplacementNom} · ${lot.filiere}',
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
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: badgeBg,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      badgeLabel,
                      style: TextStyle(
                        fontFamily: AppTextStyles.fontFamily,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: badgeFg,
                      ),
                    ),
                  ),
                  if (lot.isActif) ...[
                    const SizedBox(width: 4),
                    IconButton(
                      onPressed: () {
                        showModalBottomSheet(
                          context: context,
                          isScrollControlled: true,
                          builder: (context) => CloseLotSheet(lot: lot),
                        );
                      },
                      icon: const Icon(
                        Icons.flag_outlined,
                        size: 18,
                        color: AppColors.textSecondary,
                      ),
                      tooltip: 'Clôturer le cycle',
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(
                        minWidth: 44,
                        minHeight: 44,
                      ),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 12),
              ClipRRect(
                borderRadius: BorderRadius.circular(999),
                child: LinearProgressIndicator(
                  value: progression.clamp(0, 1),
                  minHeight: 6,
                  backgroundColor: AppColors.bgNeutralSubtle,
                  valueColor: const AlwaysStoppedAnimation(AppColors.bgPrimary),
                ),
              ),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    '${lot.effectifActuel} / ${lot.effectifInitial}',
                    style: const TextStyle(
                      fontFamily: AppTextStyles.fontFamily,
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  Text(
                    'Mortalité ${lot.tauxMortalite.toStringAsFixed(1)} %',
                    style: const TextStyle(
                      fontFamily: AppTextStyles.fontFamily,
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
