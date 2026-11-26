import 'package:flutter/material.dart';

/// Date et heure réelles d'une saisie (décision du 17 novembre 2026) : maintenant par défaut, jamais dans le futur.
Future<DateTime?> choisirDateHeure(
  BuildContext context, {
  DateTime? initiale,
  DateTime? auPlusTot,
}) async {
  final maintenant = DateTime.now();
  final depart = initiale ?? maintenant;
  final jour = await showDatePicker(
    context: context,
    helpText: 'Date réelle',
    initialDate: depart.isAfter(maintenant) ? maintenant : depart,
    firstDate: auPlusTot ?? DateTime(maintenant.year - 2),
    lastDate: maintenant,
  );
  if (jour == null || !context.mounted) return null;

  final heure = await showTimePicker(
    context: context,
    helpText: 'Heure réelle',
    initialTime: TimeOfDay.fromDateTime(depart),
  );
  if (heure == null) return null;

  final choisi = DateTime(
    jour.year,
    jour.month,
    jour.day,
    heure.hour,
    heure.minute,
  );
  return choisi.isAfter(maintenant) ? maintenant : choisi;
}

/// Date et heure locales, sans fuseau : le serveur les lit à l'heure de l'exploitation.
String dateHeureLocale(DateTime d) {
  String deux(int v) => v.toString().padLeft(2, '0');
  return '${d.year}-${deux(d.month)}-${deux(d.day)}T${deux(d.hour)}:${deux(d.minute)}:00';
}

/// « 17/11/2026 à 07:45 ».
String dateHeureLisible(DateTime d) {
  String deux(int v) => v.toString().padLeft(2, '0');
  return '${deux(d.day)}/${deux(d.month)}/${d.year} à ${deux(d.hour)}:${deux(d.minute)}';
}

/// Champ qui montre la date et l'heure choisies et ouvre le sélecteur au toucher.
class ChampDateHeure extends StatelessWidget {
  const ChampDateHeure({
    required this.valeur,
    required this.onChanged,
    this.libelle = 'Fait le',
    this.auPlusTot,
    super.key,
  });

  final DateTime valeur;
  final ValueChanged<DateTime> onChanged;
  final String libelle;
  final DateTime? auPlusTot;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: () async {
        final choisi = await choisirDateHeure(
          context,
          initiale: valeur,
          auPlusTot: auPlusTot,
        );
        if (choisi != null) onChanged(choisi);
      },
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: libelle,
          suffixIcon: const Icon(Icons.event),
        ),
        child: Text(dateHeureLisible(valeur)),
      ),
    );
  }
}
