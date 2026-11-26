class CycleActif {
  const CycleActif({
    required this.id,
    required this.code,
    required this.espece,
    required this.emplacementNom,
    required this.effectifActuel,
    required this.poidsMoyenG,
    this.dernierePeseeLe,
    this.temperatureRequise = false,
    this.temperatureC,
    this.affectationId,
  });

  /// Bac visé quand le cycle est réparti dans plusieurs bacs ; null pour un cycle sans bac.
  final String? affectationId;

  String get cle => '$id:${affectationId ?? ''}';

  final String id;
  final String code;
  final String espece;
  final String emplacementNom;
  final int effectifActuel;
  final double poidsMoyenG;
  final DateTime? dernierePeseeLe;
  final bool temperatureRequise;
  final double? temperatureC;

  factory CycleActif.fromJson(Map<String, dynamic> json) => CycleActif(
    id: json['id'] as String,
    code: json['code'] as String? ?? '',
    espece: json['espece'] as String? ?? '',
    emplacementNom: json['emplacementNom'] as String? ?? '',
    effectifActuel: (json['effectifActuel'] as num?)?.toInt() ?? 0,
    poidsMoyenG: (json['poidsMoyenG'] as num?)?.toDouble() ?? 0,
    dernierePeseeLe: json['dernierePeseeLe'] == null
        ? null
        : DateTime.parse(json['dernierePeseeLe'] as String).toLocal(),
    temperatureRequise: json['temperatureRequise'] as bool? ?? false,
    temperatureC: (json['temperatureC'] as num?)?.toDouble(),
  );

  /// Une carte par bac : un cycle réparti dans trois bacs donne trois lignes de suivi.
  static List<CycleActif> parBacs(Map<String, dynamic> json) {
    final cycle = CycleActif.fromJson(json);
    final bacs = [
      for (final b in json['affectations'] as List<dynamic>? ?? const [])
        b as Map<String, dynamic>,
    ];
    if (bacs.isEmpty) return [cycle];
    return [
      for (final b in bacs)
        CycleActif(
          id: cycle.id,
          code: cycle.code,
          espece: cycle.espece,
          emplacementNom: b['emplacementNom'] as String? ?? cycle.emplacementNom,
          effectifActuel: (b['effectifActuel'] as num?)?.toInt() ?? 0,
          poidsMoyenG: cycle.poidsMoyenG,
          dernierePeseeLe: cycle.dernierePeseeLe,
          temperatureRequise: cycle.temperatureRequise,
          temperatureC: cycle.temperatureC,
          affectationId: b['id']?.toString(),
        ),
    ];
  }
}

class RationConseillee {
  const RationConseillee({
    required this.poidsMoyenG,
    required this.source,
    required this.joursDepuisPesee,
    required this.peseePerimee,
    required this.effectif,
    required this.biomasseKg,
    this.temperatureRequise = false,
    this.temperatureC,
    this.joursDepuisReleve,
    this.avertissements = const [],
    this.tauxPourcent,
    this.rationJourG,
    this.rationMatinG,
    this.rationSoirG,
    this.message,
    this.rationActuelleG = 0,
    this.ecartPourcent,
    this.aMettreAJour = false,
    this.fixeeParPatron = false,
  });

  /// La ration appliquée est celle du patron : elle n'est plus recalculée après une pesée.
  final bool fixeeParPatron;
  final int rationActuelleG;
  final double? ecartPourcent;
  final bool aMettreAJour;
  final double poidsMoyenG;
  final String source;
  final int? joursDepuisPesee;
  final bool peseePerimee;
  final int effectif;
  final double biomasseKg;
  final bool temperatureRequise;
  final double? temperatureC;
  final int? joursDepuisReleve;
  final List<String> avertissements;
  final double? tauxPourcent;
  final int? rationJourG;
  final int? rationMatinG;
  final int? rationSoirG;
  final String? message;

  bool get disponible => rationJourG != null;

  factory RationConseillee.fromJson(Map<String, dynamic> json) =>
      RationConseillee(
        poidsMoyenG: (json['poidsMoyenG'] as num).toDouble(),
        source: json['source'] as String? ?? 'initial',
        joursDepuisPesee: (json['joursDepuisPesee'] as num?)?.toInt(),
        peseePerimee: json['peseePerimee'] as bool? ?? true,
        effectif: (json['effectif'] as num).toInt(),
        biomasseKg: (json['biomasseKg'] as num).toDouble(),
        temperatureRequise: json['temperatureRequise'] as bool? ?? false,
        temperatureC: (json['temperatureC'] as num?)?.toDouble(),
        joursDepuisReleve: (json['joursDepuisReleve'] as num?)?.toInt(),
        avertissements: [
          for (final a in json['avertissements'] as List<dynamic>? ?? const [])
            a as String,
        ],
        tauxPourcent: (json['tauxPourcent'] as num?)?.toDouble(),
        rationJourG: (json['rationJourG'] as num?)?.toInt(),
        rationMatinG: (json['rationMatinG'] as num?)?.toInt(),
        rationSoirG: (json['rationSoirG'] as num?)?.toInt(),
        message: json['message'] as String?,
        rationActuelleG: (json['rationActuelleG'] as num?)?.toInt() ?? 0,
        ecartPourcent: (json['ecartPourcent'] as num?)?.toDouble(),
        aMettreAJour: json['aMettreAJour'] as bool? ?? false,
        fixeeParPatron: json['rationFixeeParPatron'] as bool? ?? false,
      );
}

class PeseeHistorique {
  const PeseeHistorique({
    required this.date,
    required this.poidsMoyenG,
    required this.nombrePesees,
  });

  final DateTime date;
  final double poidsMoyenG;
  final int nombrePesees;

  factory PeseeHistorique.fromJson(Map<String, dynamic> json) =>
      PeseeHistorique(
        date: DateTime.parse(json['datePesee'] as String).toLocal(),
        poidsMoyenG: (json['poidsMoyenG'] as num).toDouble(),
        nombrePesees: (json['nombrePesees'] as num?)?.toInt() ?? 0,
      );
}

enum TypeSaisie { mortalite, pesee, temperature }

class SaisieEnAttente {
  const SaisieEnAttente({
    required this.reference,
    required this.type,
    required this.lotId,
    required this.lotCode,
    required this.corps,
    required this.creeLe,
  });

  final String reference;
  final TypeSaisie type;
  final String lotId;
  final String lotCode;
  final Map<String, dynamic> corps;
  final DateTime creeLe;

  String get chemin =>
      '/lots/$lotId/${switch (type) {
        TypeSaisie.mortalite => 'mortalites',
        TypeSaisie.pesee => 'pesees',
        TypeSaisie.temperature => 'temperatures',
      }}';

  String get resume => switch (type) {
    TypeSaisie.mortalite => '${corps['nombre']} mort(s)',
    TypeSaisie.pesee => 'Pesée de ${corps['nombre_pesees']} poissons',
    TypeSaisie.temperature => 'Eau à ${corps['temperature_c']} °C',
  };

  Map<String, dynamic> toJson() => {
    'reference': reference,
    'type': type.name,
    'lotId': lotId,
    'lotCode': lotCode,
    'corps': corps,
    'creeLe': creeLe.toIso8601String(),
  };

  factory SaisieEnAttente.fromJson(Map<String, dynamic> json) =>
      SaisieEnAttente(
        reference: json['reference'] as String,
        type: TypeSaisie.values.byName(json['type'] as String),
        lotId: json['lotId'] as String,
        lotCode: json['lotCode'] as String? ?? '',
        corps: Map<String, dynamic>.from(json['corps'] as Map),
        creeLe: DateTime.parse(json['creeLe'] as String),
      );
}

enum ResultatEnvoi { envoye, enAttente }
