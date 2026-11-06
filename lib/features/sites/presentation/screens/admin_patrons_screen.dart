import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers/api_providers.dart';
import '../../../../core/site/site_providers.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/form_dialog.dart';
import '../../../auth/presentation/providers/auth_providers.dart';

class AdminPatronsScreen extends ConsumerWidget {
  const AdminPatronsScreen({super.key});

  Future<void> _run(
    BuildContext context,
    WidgetRef ref,
    Future<dynamic> Function() action,
  ) async {
    try {
      await action();
      ref.invalidate(adminPatronsProvider);
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final client = ref.watch(apiClientProvider);
    final patrons = ref.watch(adminPatronsProvider);

    return Scaffold(
      backgroundColor: AppColors.bgCanvas,
      appBar: AppBar(
        title: const Text('Patrons & exploitations'),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            tooltip: 'Déconnexion',
            onPressed: () => ref.read(authControllerProvider.notifier).logout(),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () async {
          final values = await showFormDialog(
            context,
            title: 'Nouveau patron',
            fields: const [
              DialogField('Nom'),
              DialogField('Téléphone', keyboard: TextInputType.phone),
              DialogField('Mot de passe provisoire', obscure: true),
            ],
            confirmLabel: 'Créer',
          );
          if (values == null || !context.mounted) return;
          await _run(
            context,
            ref,
            () => client.post(
              '/admin/patrons',
              body: {
                'nom': values[0],
                'telephone': values[1],
                'password': values[2],
              },
            ),
          );
        },
        icon: const Icon(Icons.person_add_alt),
        label: const Text('Patron'),
      ),
      body: patrons.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Erreur : $e')),
        data: (list) => RefreshIndicator(
          onRefresh: () async => ref.refresh(adminPatronsProvider.future),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
            children: [
              if (list.isEmpty)
                const Padding(
                  padding: EdgeInsets.all(32),
                  child: Text('Aucun patron.', textAlign: TextAlign.center),
                ),
              for (final p in list)
                Card(
                  child: ExpansionTile(
                    title: Text(p.nom),
                    subtitle: Text(
                      '${p.telephone} · ${p.agents} agent(s) · ${p.actif ? 'Actif' : 'Désactivé'}',
                    ),
                    children: [
                      for (final e in p.exploitations) ...[
                        ListTile(
                          dense: true,
                          title: Text('${e.nom} (${e.code})'),
                        ),
                        for (final s in e.sites)
                          ListTile(
                            dense: true,
                            contentPadding: const EdgeInsets.only(left: 32),
                            title: Text('${s.nom} (${s.code})'),
                            subtitle: Text(
                              '${s.cyclesActifs} cycle(s) actif(s) · ${s.activitesEnCours} activité(s) en cours',
                            ),
                          ),
                      ],
                      if (p.exploitations.isEmpty)
                        const ListTile(
                          dense: true,
                          title: Text("Pas encore d'exploitation"),
                        ),
                      Align(
                        alignment: Alignment.centerRight,
                        child: TextButton(
                          onPressed: () => _run(
                            context,
                            ref,
                            () => client.patch(
                              '/admin/patrons/${p.id}',
                              body: {'actif': !p.actif},
                            ),
                          ),
                          child: Text(p.actif ? 'Désactiver' : 'Réactiver'),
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
}
