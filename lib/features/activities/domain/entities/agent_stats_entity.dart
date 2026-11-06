class StatsIndicateurs {
  final int dues;
  final int realisees;

  final int? taux;
  final int aLHeure;
  final int realiseesEnRetard;
  final int? retardMoyenMinutes;
  final int nonFaites;
  final int refus;

  const StatsIndicateurs({
    required this.dues,
    required this.realisees,
    this.taux,
    required this.aLHeure,
    required this.realiseesEnRetard,
    this.retardMoyenMinutes,
    required this.nonFaites,
    required this.refus,
  });

  factory StatsIndicateurs.fromJson(Map<String, dynamic> json) =>
      StatsIndicateurs(
        dues: (json['dues'] as num?)?.toInt() ?? 0,
        realisees: (json['realisees'] as num?)?.toInt() ?? 0,
        taux: (json['taux'] as num?)?.toInt(),
        aLHeure: (json['aLHeure'] as num?)?.toInt() ?? 0,
        realiseesEnRetard: (json['realiseesEnRetard'] as num?)?.toInt() ?? 0,
        retardMoyenMinutes: (json['retardMoyenMinutes'] as num?)?.toInt(),
        nonFaites: (json['nonFaites'] as num?)?.toInt() ?? 0,
        refus: (json['refus'] as num?)?.toInt() ?? 0,
      );
}

class AgentStatsLigne {
  final String agentId;
  final String agentNom;
  final bool actif;
  final StatsIndicateurs indicateurs;

  const AgentStatsLigne({
    required this.agentId,
    required this.agentNom,
    required this.actif,
    required this.indicateurs,
  });
}

class AgentStatsEntity {
  final DateTime du;
  final DateTime au;
  final int toleranceMinutes;
  final StatsIndicateurs total;
  final List<AgentStatsLigne> agents;

  const AgentStatsEntity({
    required this.du,
    required this.au,
    required this.toleranceMinutes,
    required this.total,
    required this.agents,
  });

  factory AgentStatsEntity.fromJson(Map<String, dynamic> json) =>
      AgentStatsEntity(
        du: DateTime.parse(json['du'] as String),
        au: DateTime.parse(json['au'] as String),
        toleranceMinutes: (json['toleranceMinutes'] as num?)?.toInt() ?? 30,
        total: StatsIndicateurs.fromJson(json['total'] as Map<String, dynamic>),
        agents: (json['agents'] as List<dynamic>)
            .map((a) => a as Map<String, dynamic>)
            .map(
              (a) => AgentStatsLigne(
                agentId: a['agentId'].toString(),
                agentNom: a['agentNom'] as String? ?? '',
                actif: a['actif'] as bool? ?? true,
                indicateurs: StatsIndicateurs.fromJson(a),
              ),
            )
            .toList(),
      );
}

String formaterDuree(int? minutes) {
  if (minutes == null) return '—';
  if (minutes < 60) return '$minutes min';
  final reste = minutes % 60;
  return '${minutes ~/ 60} h${reste == 0 ? '' : ' ${reste.toString().padLeft(2, '0')}'}';
}
