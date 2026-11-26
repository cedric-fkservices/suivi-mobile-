import 'dart:async';
import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

class PendingProof {
  final String activityId;
  final String titre;
  final List<int>? photo;
  final String? commentaire;
  final int? grammesReels;
  final String? motifNourrissage;
  final int? nombreMorts;
  final double? poidsTotalKg;
  final int? nombrePesees;
  final String? produitId;
  final double? quantiteProduit;

  final DateTime realiseeLe;

  const PendingProof({
    required this.activityId,
    required this.titre,
    this.photo,
    this.commentaire,
    this.grammesReels,
    this.motifNourrissage,
    this.nombreMorts,
    this.poidsTotalKg,
    this.nombrePesees,
    this.produitId,
    this.quantiteProduit,
    required this.realiseeLe,
  });

  Map<String, dynamic> toJson() => {
    'activityId': activityId,
    'titre': titre,
    'photo': photo == null ? null : base64Encode(photo!),
    'commentaire': commentaire,
    'grammesReels': grammesReels,
    'motifNourrissage': motifNourrissage,
    'nombreMorts': nombreMorts,
    'poidsTotalKg': poidsTotalKg,
    'nombrePesees': nombrePesees,
    'produitId': produitId,
    'quantiteProduit': quantiteProduit,
    'realiseeLe': realiseeLe.toIso8601String(),
  };

  factory PendingProof.fromJson(Map<String, dynamic> json) => PendingProof(
    activityId: json['activityId'] as String,
    titre: json['titre'] as String? ?? '',
    photo: json['photo'] == null ? null : base64Decode(json['photo'] as String),
    commentaire: json['commentaire'] as String?,
    grammesReels: (json['grammesReels'] as num?)?.toInt(),
    motifNourrissage: json['motifNourrissage'] as String?,
    nombreMorts: (json['nombreMorts'] as num?)?.toInt(),
    poidsTotalKg: (json['poidsTotalKg'] as num?)?.toDouble(),
    nombrePesees: (json['nombrePesees'] as num?)?.toInt(),
    produitId: json['produitId'] as String?,
    quantiteProduit: (json['quantiteProduit'] as num?)?.toDouble(),
    realiseeLe: DateTime.parse(json['realiseeLe'] as String),
  );
}

class ProofQueue {
  static const _key = 'preuves_en_attente';

  final _changes = StreamController<List<PendingProof>>.broadcast();
  List<PendingProof>? _cache;

  Future<List<PendingProof>> all() async {
    if (_cache != null) return _cache!;
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key);
    _cache = raw == null
        ? []
        : (jsonDecode(raw) as List<dynamic>)
              .map((p) => PendingProof.fromJson(p as Map<String, dynamic>))
              .toList();
    return _cache!;
  }

  Future<void> add(PendingProof preuve) async {
    final liste = [...await all()]
      ..removeWhere((p) => p.activityId == preuve.activityId);
    await _save([...liste, preuve]);
  }

  Future<void> remove(String activityId) async {
    final liste = [...await all()]
      ..removeWhere((p) => p.activityId == activityId);
    await _save(liste);
  }

  Stream<List<PendingProof>> watch() async* {
    yield await all();
    yield* _changes.stream;
  }

  Future<void> _save(List<PendingProof> liste) async {
    _cache = liste;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _key,
      jsonEncode(liste.map((p) => p.toJson()).toList()),
    );
    _changes.add(liste);
  }
}
