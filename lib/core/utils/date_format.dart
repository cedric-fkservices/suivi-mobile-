class DateFr {
  DateFr._();

  static const jours = [
    'Lundi',
    'Mardi',
    'Mercredi',
    'Jeudi',
    'Vendredi',
    'Samedi',
    'Dimanche',
  ];
  static const joursCourts = ['Lun', 'Mar', 'Mer', 'Jeu', 'Ven', 'Sam', 'Dim'];
  static const mois = [
    'janvier',
    'février',
    'mars',
    'avril',
    'mai',
    'juin',
    'juillet',
    'août',
    'septembre',
    'octobre',
    'novembre',
    'décembre',
  ];

  static String _deux(int n) => n.toString().padLeft(2, '0');

  static String heure(DateTime d) => '${_deux(d.hour)}:${_deux(d.minute)}';

  static String date(DateTime d) =>
      '${_deux(d.day)}/${_deux(d.month)}/${d.year}';

  static String jourLong(DateTime d) =>
      '${jours[d.weekday - 1]} ${d.day} ${mois[d.month - 1]}';

  static DateTime debutDuJour(DateTime d) => DateTime(d.year, d.month, d.day);

  static String quand(DateTime d) {
    final ecart = debutDuJour(d).difference(debutDuJour(DateTime.now())).inDays;
    return switch (ecart) {
      0 => "Aujourd'hui",
      -1 => 'Hier',
      1 => 'Demain',
      _ => '${joursCourts[d.weekday - 1]} ${_deux(d.day)}/${_deux(d.month)}',
    };
  }

  static String quandEtHeure(DateTime d) => '${quand(d)} à ${heure(d)}';
}
