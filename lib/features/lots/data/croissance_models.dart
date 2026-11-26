class CroissancePoint {
  const CroissancePoint({
    required this.date,
    required this.poidsG,
    required this.initial,
  });

  final DateTime date;
  final double poidsG;
  final bool initial;

  factory CroissancePoint.fromJson(Map<String, dynamic> json) =>
      CroissancePoint(
        date: DateTime.parse(json['date'] as String).toLocal(),
        poidsG: (json['poidsG'] as num).toDouble(),
        initial: json['initial'] as bool? ?? false,
      );
}

class CroissanceCalibrage {
  const CroissanceCalibrage({required this.date, required this.libelle});

  final DateTime date;
  final String libelle;

  factory CroissanceCalibrage.fromJson(Map<String, dynamic> json) =>
      CroissanceCalibrage(
        date: DateTime.parse(json['date'] as String).toLocal(),
        libelle: json['libelle'] as String,
      );
}

class CroissanceRepas {
  const CroissanceRepas({
    required this.date,
    required this.reelG,
    this.conseilleG,
  });

  final DateTime date;
  final int reelG;
  final int? conseilleG;

  factory CroissanceRepas.fromJson(Map<String, dynamic> json) =>
      CroissanceRepas(
        date: DateTime.parse(json['date'] as String),
        reelG: (json['reelG'] as num).toInt(),
        conseilleG: (json['conseilleG'] as num?)?.toInt(),
      );
}

class CroissanceMorts {
  const CroissanceMorts({
    required this.date,
    required this.morts,
    required this.constates,
  });

  final DateTime date;
  final int morts;
  final int constates;

  factory CroissanceMorts.fromJson(Map<String, dynamic> json) =>
      CroissanceMorts(
        date: DateTime.parse(json['date'] as String),
        morts: (json['morts'] as num).toInt(),
        constates: (json['constates'] as num).toInt(),
      );
}

class CroissancePhase {
  const CroissancePhase({
    required this.libelle,
    required this.cycle,
    required this.effectifDebut,
    required this.morts,
    required this.constates,
    required this.tauxPourcent,
    required this.enCours,
  });

  final String libelle;
  final String cycle;
  final int effectifDebut;
  final int morts;
  final int constates;
  final double tauxPourcent;
  final bool enCours;

  factory CroissancePhase.fromJson(Map<String, dynamic> json) =>
      CroissancePhase(
        libelle: json['libelle'] as String,
        cycle: json['cycle'] as String,
        effectifDebut: (json['effectifDebut'] as num).toInt(),
        morts: (json['morts'] as num).toInt(),
        constates: (json['constates'] as num).toInt(),
        tauxPourcent: (json['tauxPourcent'] as num).toDouble(),
        enCours: json['enCours'] as bool? ?? false,
      );
}

/// Un aliment et sa conversion (FCR) sur le cycle.
class ConversionAliment {
  const ConversionAliment({
    required this.nom,
    required this.alimentKg,
    this.fcrEconomique,
    this.fcrBiologique,
    this.coutParKgGainFcfa,
  });

  final String nom;
  final double alimentKg;
  final double? fcrEconomique;
  final double? fcrBiologique;
  final double? coutParKgGainFcfa;

  factory ConversionAliment.fromJson(Map<String, dynamic> json) =>
      ConversionAliment(
        nom: json['nom'] as String? ?? '',
        alimentKg: (json['alimentKg'] as num?)?.toDouble() ?? 0,
        fcrEconomique: (json['fcrEconomique'] as num?)?.toDouble(),
        fcrBiologique: (json['fcrBiologique'] as num?)?.toDouble(),
        coutParKgGainFcfa: (json['coutParKgGainFcfa'] as num?)?.toDouble(),
      );
}

/// Indice de conversion alimentaire du cycle : aliment divisé par le gain de poids.
class Conversion {
  const Conversion({
    required this.disponible,
    this.raison,
    this.alimentKg = 0,
    this.gainKg = 0,
    this.mortsKg = 0,
    this.fcrEconomique,
    this.fcrBiologique,
    this.rendementPourcent,
    this.coutParKgGainFcfa,
    this.aliments = const [],
  });

  final bool disponible;
  final String? raison;
  final double alimentKg;
  final double gainKg;
  final double mortsKg;
  final double? fcrEconomique;
  final double? fcrBiologique;
  final double? rendementPourcent;
  final double? coutParKgGainFcfa;
  final List<ConversionAliment> aliments;

  factory Conversion.fromJson(Map<String, dynamic> json) => Conversion(
    disponible: json['disponible'] as bool? ?? false,
    raison: json['raison'] as String?,
    alimentKg: (json['alimentKg'] as num?)?.toDouble() ?? 0,
    gainKg: (json['gainKg'] as num?)?.toDouble() ?? 0,
    mortsKg: (json['mortsKg'] as num?)?.toDouble() ?? 0,
    fcrEconomique: (json['fcrEconomique'] as num?)?.toDouble(),
    fcrBiologique: (json['fcrBiologique'] as num?)?.toDouble(),
    rendementPourcent: (json['rendementPourcent'] as num?)?.toDouble(),
    coutParKgGainFcfa: (json['coutParKgGainFcfa'] as num?)?.toDouble(),
    aliments: (json['aliments'] as List<dynamic>? ?? [])
        .map((e) => ConversionAliment.fromJson(e as Map<String, dynamic>))
        .toList(),
  );
}

class Croissance {
  const Croissance({
    required this.resume,
    required this.stagnation,
    required this.points,
    required this.calibrages,
    required this.alimentation,
    required this.mortalites,
    required this.phases,
    this.conversion,
  });

  final Conversion? conversion;
  final List<String> resume;
  final bool stagnation;
  final List<CroissancePoint> points;
  final List<CroissanceCalibrage> calibrages;
  final List<CroissanceRepas> alimentation;
  final List<CroissanceMorts> mortalites;
  final List<CroissancePhase> phases;

  factory Croissance.fromJson(Map<String, dynamic> json) {
    List<T> liste<T>(String cle, T Function(Map<String, dynamic>) lire) =>
        (json[cle] as List<dynamic>? ?? [])
            .map((e) => lire(e as Map<String, dynamic>))
            .toList();

    return Croissance(
      resume: (json['resume'] as List<dynamic>? ?? []).cast<String>(),
      stagnation: json['stagnation'] as bool? ?? false,
      points: liste('points', CroissancePoint.fromJson),
      calibrages: liste('calibrages', CroissanceCalibrage.fromJson),
      alimentation: liste('alimentation', CroissanceRepas.fromJson),
      mortalites: liste('mortalites', CroissanceMorts.fromJson),
      phases: liste('phases', CroissancePhase.fromJson),
      conversion: json['conversion'] is Map<String, dynamic>
          ? Conversion.fromJson(json['conversion'] as Map<String, dynamic>)
          : null,
    );
  }
}
