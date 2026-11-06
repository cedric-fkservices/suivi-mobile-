import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../core/router/route_names.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/date_format.dart';
import '../../../../core/widgets/bottom_action_bar.dart';
import '../../../activities/domain/repositories/activity_repository.dart';
import '../../../activities/presentation/providers/activity_providers.dart';

class AgentProofScreen extends ConsumerStatefulWidget {
  const AgentProofScreen({required this.activityId, super.key});

  final String activityId;

  @override
  ConsumerState<AgentProofScreen> createState() => _AgentProofScreenState();
}

class _AgentProofScreenState extends ConsumerState<AgentProofScreen> {
  final _commentaireController = TextEditingController();
  Uint8List? _photo;
  bool _photoError = false;

  @override
  void dispose() {
    _commentaireController.dispose();
    super.dispose();
  }

  Future<void> _choisirPhoto(ImageSource source) async {
    final file = await ImagePicker().pickImage(
      source: source,
      maxWidth: 1600,
      maxHeight: 1600,
      imageQuality: 80,
    );
    if (file == null) return;

    final bytes = await file.readAsBytes();
    setState(() {
      _photo = bytes;
      _photoError = false;
    });
  }

  Future<void> _choisirSource() async {
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.camera_alt_outlined),
              title: const Text('Prendre une photo'),
              onTap: () => Navigator.of(context).pop(ImageSource.camera),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('Choisir dans la galerie'),
              onTap: () => Navigator.of(context).pop(ImageSource.gallery),
            ),
          ],
        ),
      ),
    );
    if (source != null) await _choisirPhoto(source);
  }

  Future<void> _valider({
    required bool photoObligatoire,
    required String titre,
  }) async {
    if (photoObligatoire && _photo == null) {
      setState(() => _photoError = true);
      return;
    }

    final resultat = await ref
        .read(activityControllerProvider.notifier)
        .submitProof(
          id: widget.activityId,
          titre: titre,
          photo: _photo,
          commentaireAgent: _commentaireController.text.trim().isEmpty
              ? null
              : _commentaireController.text.trim(),
        );

    if (resultat != null && mounted) {
      context.push(
        resultat == ProofSubmission.enAttente
            ? '${RouteNames.activityDone}?attente=1'
            : RouteNames.activityDone,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<AsyncValue<void>>(activityControllerProvider, (previous, next) {
      if (next.hasError) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(next.error.toString()),
            backgroundColor: Theme.of(context).colorScheme.error,
          ),
        );
      }
    });

    final activity = ref.watch(activityByIdProvider(widget.activityId)).value;
    final photoObligatoire = activity?.photoPreuveObligatoire ?? true;
    final isSubmitting = ref.watch(activityControllerProvider).isLoading;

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
                    onPressed: () => context.pop(),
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
                  const Text(
                    'Saisie de preuve',
                    style: AppTextStyles.headingMd,
                  ),
                ],
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (activity != null) ...[
                      Text(activity.titre, style: AppTextStyles.headingLg),
                      const SizedBox(height: 16),
                    ],
                    Row(
                      children: [
                        const Text(
                          'Photo de preuve',
                          style: AppTextStyles.bodyMdMedium,
                        ),
                        const SizedBox(width: 4),
                        photoObligatoire
                            ? const Text(
                                '*',
                                style: TextStyle(color: AppColors.textDanger),
                              )
                            : const Text(
                                '(facultative)',
                                style: AppTextStyles.bodySm,
                              ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    GestureDetector(
                      onTap: _choisirSource,
                      child: Container(
                        height: 200,
                        width: double.infinity,
                        clipBehavior: Clip.antiAlias,
                        decoration: BoxDecoration(
                          color: AppColors.bgPrimarySubtle,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: _photoError
                                ? AppColors.textDanger
                                : AppColors.borderDefault,
                            width: 1.5,
                          ),
                        ),
                        child: _photo == null
                            ? Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Container(
                                    width: 48,
                                    height: 48,
                                    alignment: Alignment.center,
                                    decoration: const BoxDecoration(
                                      color: AppColors.bgPrimary,
                                      shape: BoxShape.circle,
                                    ),
                                    child: const Icon(
                                      Icons.camera_alt_outlined,
                                      color: AppColors.textInverse,
                                      size: 22,
                                    ),
                                  ),
                                  const SizedBox(height: 10),
                                  const Text(
                                    'Prendre ou choisir une photo',
                                    style: TextStyle(
                                      fontFamily: AppTextStyles.fontFamily,
                                      fontSize: 14,
                                      fontWeight: FontWeight.w600,
                                      color: AppColors.textAccent,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    photoObligatoire
                                        ? 'Obligatoire pour valider'
                                        : 'Appareil photo ou galerie',
                                    style: AppTextStyles.bodySm,
                                  ),
                                ],
                              )
                            : Stack(
                                fit: StackFit.expand,
                                children: [
                                  Image.memory(_photo!, fit: BoxFit.cover),
                                  Positioned(
                                    right: 10,
                                    bottom: 10,
                                    child: _RetakeButton(onTap: _choisirSource),
                                  ),
                                ],
                              ),
                      ),
                    ),
                    if (_photoError)
                      const Padding(
                        padding: EdgeInsets.only(top: 6),
                        child: Text(
                          'Une photo est obligatoire pour valider cette activité.',
                          style: TextStyle(
                            fontFamily: AppTextStyles.fontFamily,
                            fontSize: 12,
                            color: AppColors.textDanger,
                          ),
                        ),
                      ),
                    const SizedBox(height: 20),
                    const Text(
                      'Commentaire (optionnel)',
                      style: AppTextStyles.bodyMdMedium,
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: _commentaireController,
                      maxLines: 3,
                      decoration: const InputDecoration(
                        hintText: "Ajouter un commentaire sur l'exécution…",
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        const Icon(
                          Icons.schedule_outlined,
                          size: 16,
                          color: AppColors.textSecondary,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Sera enregistrée à ${DateFr.heure(DateTime.now())}, '
                            'même sans réseau (envoi automatique plus tard).',
                            style: AppTextStyles.bodySm,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: BottomActionBar(
        label: 'Valider',
        isLoading: isSubmitting,
        onPressed: () => _valider(
          photoObligatoire: photoObligatoire,
          titre: activity?.titre ?? 'Activité',
        ),
      ),
    );
  }
}

class _RetakeButton extends StatelessWidget {
  const _RetakeButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(999),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: 0.55),
          borderRadius: BorderRadius.circular(999),
        ),
        child: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.refresh, size: 14, color: Colors.white),
            SizedBox(width: 6),
            Text(
              'Changer',
              style: TextStyle(
                fontFamily: AppTextStyles.fontFamily,
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: Colors.white,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
