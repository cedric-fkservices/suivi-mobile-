import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';

/// Gabarit commun des écrans du patron : barre de titre avec retour, actions et contenu.
class EcranPatron extends StatelessWidget {
  const EcranPatron({
    required this.titre,
    required this.child,
    this.actions = const [],
    this.bouton,
    super.key,
  });

  final String titre;
  final Widget child;
  final List<Widget> actions;
  final Widget? bouton;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bgCanvas,
      floatingActionButton: bouton,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
              child: Row(
                children: [
                  IconButton(
                    onPressed: () => Navigator.of(context).maybePop(),
                    icon: const Icon(
                      Icons.chevron_left,
                      color: AppColors.textPrimary,
                    ),
                    tooltip: 'Retour',
                  ),
                  Expanded(
                    child: Text(
                      titre,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontFamily: AppTextStyles.fontFamily,
                        fontSize: 17,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                  ...actions,
                ],
              ),
            ),
            Expanded(child: child),
          ],
        ),
      ),
    );
  }
}

/// Affichage d'une requête : chargement, erreur lisible, ou le contenu.
class Chargement<T> extends StatelessWidget {
  const Chargement({required this.valeur, required this.builder, super.key});

  final AsyncValue<T> valeur;
  final Widget Function(T data) builder;

  @override
  Widget build(BuildContext context) {
    return valeur.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Text(
            e.toString(),
            textAlign: TextAlign.center,
            style: const TextStyle(color: AppColors.textDanger),
          ),
        ),
      ),
      data: builder,
    );
  }
}

/// Carte blanche à bord fin, utilisée par toutes les listes du patron.
class Carte extends StatelessWidget {
  const Carte({required this.child, this.onTap, super.key});

  final Widget child;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.bgSurface,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Ink(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.borderDefault),
          ),
          child: child,
        ),
      ),
    );
  }
}

const styleTitre = TextStyle(
  fontFamily: AppTextStyles.fontFamily,
  fontSize: 14,
  fontWeight: FontWeight.w600,
  color: AppColors.textPrimary,
);

const styleDetail = TextStyle(
  fontFamily: AppTextStyles.fontFamily,
  fontSize: 12,
  color: AppColors.textSecondary,
);

/// Message d'erreur ou de confirmation en bas d'écran.
void message(BuildContext context, String texte, {bool erreur = false}) {
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text(texte),
      backgroundColor: erreur ? AppColors.textDanger : null,
    ),
  );
}

/// Demande confirmation avant une action qu'on ne peut pas défaire.
Future<bool> confirmer(
  BuildContext context,
  String titre, {
  String action = 'Supprimer',
}) async {
  final ok = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(titre),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text('Annuler'),
        ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(true),
          style: TextButton.styleFrom(foregroundColor: AppColors.textDanger),
          child: Text(action),
        ),
      ],
    ),
  );
  return ok == true;
}

/// Saisie d'un seul texte (renommer, ajouter) dans une boîte de dialogue.
Future<String?> saisirTexte(
  BuildContext context, {
  required String titre,
  String initial = '',
  String libelle = 'Nom',
}) {
  final controleur = TextEditingController(text: initial);
  return showDialog<String>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(titre),
      content: TextField(
        controller: controleur,
        autofocus: true,
        decoration: InputDecoration(labelText: libelle),
        textCapitalization: TextCapitalization.sentences,
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Annuler'),
        ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(controleur.text.trim()),
          child: const Text('Enregistrer'),
        ),
      ],
    ),
  );
}
