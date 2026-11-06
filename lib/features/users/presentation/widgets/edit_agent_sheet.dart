import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/widgets/required_label.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../auth/domain/entities/user_entity.dart';
import '../../../auth/presentation/providers/auth_providers.dart';

class EditAgentSheet extends ConsumerStatefulWidget {
  const EditAgentSheet({required this.agent, super.key});

  final UserEntity agent;

  @override
  ConsumerState<EditAgentSheet> createState() => _EditAgentSheetState();
}

class _EditAgentSheetState extends ConsumerState<EditAgentSheet> {
  final _formKey = GlobalKey<FormState>();
  late final _nom = TextEditingController(text: widget.agent.nom);
  late final _telephone = TextEditingController(text: widget.agent.telephone);
  late final _email = TextEditingController(text: widget.agent.email ?? '');
  final _password = TextEditingController();
  late bool _actif = widget.agent.actif;
  bool _masque = true;

  @override
  void dispose() {
    _nom.dispose();
    _telephone.dispose();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _enregistrer() async {
    if (!_formKey.currentState!.validate()) return;
    final a = widget.agent;
    final email = _email.text.trim();

    final ok = await ref
        .read(authControllerProvider.notifier)
        .updateUser(
          uid: a.uid,
          nom: _nom.text.trim() == a.nom ? null : _nom.text.trim(),
          telephone: _telephone.text.trim() == a.telephone
              ? null
              : _telephone.text.trim(),
          email: email.isEmpty || email == a.email ? null : email,
          clearEmail: email.isEmpty && (a.email ?? '').isNotEmpty,
          password: _password.text,
          actif: _actif == a.actif ? null : _actif,
        );
    if (!ok || !mounted) return;

    Navigator.of(context).pop();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          _password.text.isNotEmpty
              ? "Agent modifié. Nouveau mot de passe enregistré : l'agent doit se reconnecter."
              : 'Agent modifié.',
        ),
        backgroundColor: AppColors.textSuccess,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(authControllerProvider, (previous, next) {
      if (next.hasError) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('${next.error}'),
            backgroundColor: Theme.of(context).colorScheme.error,
          ),
        );
      }
    });
    final isLoading = ref.watch(authControllerProvider).isLoading;

    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text("Modifier l'agent", style: AppTextStyles.headingMd),
              const SizedBox(height: 16),
              TextFormField(
                controller: _nom,
                decoration: const InputDecoration(label: RequiredLabel('Nom')),
                validator: (v) => (v ?? '').trim().isEmpty ? 'Requis' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _telephone,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(
                  label: RequiredLabel('Téléphone (identifiant de connexion)'),
                ),
                validator: (v) => (v ?? '').trim().isEmpty ? 'Requis' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _email,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(
                  labelText: 'Email (facultatif, pour les notifications)',
                ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _password,
                obscureText: _masque,
                decoration: InputDecoration(
                  labelText: 'Nouveau mot de passe',
                  hintText: 'Laisser vide pour ne pas changer',
                  suffixIcon: IconButton(
                    icon: Icon(
                      _masque
                          ? Icons.visibility_outlined
                          : Icons.visibility_off_outlined,
                    ),
                    onPressed: () => setState(() => _masque = !_masque),
                  ),
                ),
                validator: (v) => (v ?? '').isNotEmpty && v!.length < 6
                    ? '6 caractères minimum'
                    : null,
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Compte actif'),
                subtitle: const Text(
                  "Désactivé : l'agent ne peut plus se connecter (déconnexion immédiate).",
                ),
                value: _actif,
                activeTrackColor: AppColors.bgPrimary,
                onChanged: (v) => setState(() => _actif = v),
              ),
              const SizedBox(height: 8),
              ElevatedButton(
                onPressed: isLoading ? null : _enregistrer,
                child: isLoading
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: AppColors.textInverse,
                        ),
                      )
                    : const Text('Enregistrer'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
