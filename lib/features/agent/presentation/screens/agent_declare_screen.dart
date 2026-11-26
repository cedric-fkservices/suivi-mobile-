import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/network/api_client.dart';
import '../../../../core/providers/api_providers.dart';
import '../../../../core/router/route_names.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../activities/presentation/providers/activity_providers.dart';
import '../../../suivi/presentation/suivi_providers.dart';

class AgentDeclareScreen extends ConsumerStatefulWidget {
  const AgentDeclareScreen({super.key});

  @override
  ConsumerState<AgentDeclareScreen> createState() => _AgentDeclareScreenState();
}

class _AgentDeclareScreenState extends ConsumerState<AgentDeclareScreen> {
  final _noteController = TextEditingController();
  String? _type;
  String? _lotId;
  String? _erreur;
  bool _envoi = false;

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _declarer({required bool maintenant}) async {
    if (_type == null || _lotId == null) {
      setState(() => _erreur = "Choisissez le type d'intervention et le cycle.");
      return;
    }

    setState(() {
      _envoi = true;
      _erreur = null;
    });

    try {
      final client = ref.read(apiClientProvider);
      final json =
          await client.post(
                '/activities/declarer',
                body: {
                  'type': _type,
                  'lot_id': _lotId,
                  if (_noteController.text.trim().isNotEmpty)
                    'note': _noteController.text.trim(),
                },
              )
              as Map<String, dynamic>;
      client.notifyChanged(ApiResources.activities);
      final id = (json['data'] as Map<String, dynamic>)['id'].toString();

      if (!mounted) return;
      if (maintenant) {
        context.pushReplacement(RouteNames.activityDetailPath(id));
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              "Le patron est prévenu. L'intervention reste dans vos tâches.",
            ),
          ),
        );
        context.canPop() ? context.pop() : context.go(RouteNames.agentHome);
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _envoi = false;
          _erreur = e.toString();
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final types = ref.watch(activityTypesProvider);
    final cycles = ref.watch(cyclesActifsProvider);

    return Scaffold(
      backgroundColor: AppColors.bgCanvas,
      appBar: AppBar(
        title: const Text('Déclarer une intervention'),
        leading: IconButton(
          icon: const Icon(Icons.chevron_left),
          onPressed: () =>
              context.canPop() ? context.pop() : context.go(RouteNames.agentHome),
        ),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            const Text(
              "Vous avez vu quelque chose sur le terrain, sans tâche prévue ? Déclarez-le : le patron est prévenu.",
              style: AppTextStyles.bodyMd,
            ),
            const SizedBox(height: 20),
            const Text("Type d'intervention", style: AppTextStyles.bodyMdMedium),
            const SizedBox(height: 8),
            types.when(
              loading: () => const LinearProgressIndicator(),
              error: (e, _) => Text('Erreur : $e'),
              data: (liste) => DropdownButtonFormField<String>(
                initialValue: _type,
                hint: const Text('Choisir'),
                items: [
                  for (final t in liste)
                    DropdownMenuItem(value: t.nom, child: Text(t.nom)),
                ],
                onChanged: (v) => setState(() => _type = v),
              ),
            ),
            const SizedBox(height: 20),
            const Text('Cycle concerné', style: AppTextStyles.bodyMdMedium),
            const SizedBox(height: 8),
            cycles.when(
              loading: () => const LinearProgressIndicator(),
              error: (e, _) => Text('Erreur : $e'),
              data: (liste) => DropdownButtonFormField<String>(
                initialValue: _lotId,
                hint: const Text('Choisir'),
                items: [
                  for (final c in liste)
                    DropdownMenuItem(
                      value: c.id,
                      child: Text('${c.code} · ${c.emplacementNom}'),
                    ),
                ],
                onChanged: (v) => setState(() => _lotId = v),
              ),
            ),
            const SizedBox(height: 20),
            const Text(
              'Ce que vous avez vu (facultatif)',
              style: AppTextStyles.bodyMdMedium,
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _noteController,
              maxLines: 3,
              decoration: const InputDecoration(
                hintText: "Ex. : un poisson mort près de l'entrée du bac",
              ),
            ),
            if (_erreur != null) ...[
              const SizedBox(height: 12),
              Text(
                _erreur!,
                style: const TextStyle(color: AppColors.textDanger),
              ),
            ],
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _envoi ? null : () => _declarer(maintenant: true),
                child: const Text("Je m'en occupe maintenant"),
              ),
            ),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton(
                onPressed: _envoi ? null : () => _declarer(maintenant: false),
                child: const Text('Prévenir le patron seulement'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
