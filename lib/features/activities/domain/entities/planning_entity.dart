import 'activity_entity.dart';

class PlanningEntree {
  final String? agentId;
  final String agentNom;
  final DateTime heurePrevue;
  final String titre;
  final String? lieu;
  final String? bac;
  final bool prevue;
  final ActivityEntity? activite;

  const PlanningEntree({
    this.agentId,
    required this.agentNom,
    required this.heurePrevue,
    required this.titre,
    this.lieu,
    this.bac,
    required this.prevue,
    this.activite,
  });
}

class PlanningSemaine {
  final DateTime lundi;
  final List<PlanningEntree> entrees;

  const PlanningSemaine({required this.lundi, required this.entrees});
}
