import 'package:equatable/equatable.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../network/api_client.dart';
import '../providers/api_providers.dart';

class SiteEntity extends Equatable {
  const SiteEntity({
    required this.id,
    required this.code,
    required this.nom,
    required this.exploitationCode,
    required this.exploitationNom,
  });

  final String id;
  final String code;
  final String nom;
  final String exploitationCode;
  final String exploitationNom;

  @override
  List<Object?> get props => [id, code, nom, exploitationCode, exploitationNom];
}

final sitesProvider = FutureProvider<List<SiteEntity>>((ref) async {
  final json = await ref.watch(apiClientProvider).get('/sites');
  return (json['data'] as List<dynamic>)
      .map((s) => s as Map<String, dynamic>)
      .map(
        (s) => SiteEntity(
          id: s['id'].toString(),
          code: s['code'] as String,
          nom: s['nom'] as String,
          exploitationCode: s['exploitationCode'] as String,
          exploitationNom: s['exploitationNom'] as String,
        ),
      )
      .toList();
});

class SelectedSiteController extends AsyncNotifier<String?> {
  @override
  Future<String?> build() async {
    final client = ref.watch(apiClientProvider);
    final enregistre = await client.siteId;
    if (enregistre != null) return enregistre;

    final sites = await ref.watch(sitesProvider.future);
    if (sites.length > 1) {
      await client.setSite(sites.first.id);
      return sites.first.id;
    }
    return null;
  }

  Future<void> select(String? id) async {
    final client = ref.read(apiClientProvider);
    await client.setSite(id);
    state = AsyncData(id);
    for (final resource in [
      ApiResources.activities,
      ApiResources.templates,
      ApiResources.lots,
      ApiResources.locations,
      ApiResources.stocks,
      ApiResources.users,
    ]) {
      client.notifyChanged(resource);
    }
  }
}

final selectedSiteProvider =
    AsyncNotifierProvider<SelectedSiteController, String?>(
      SelectedSiteController.new,
    );

class SiteDetail extends Equatable {
  const SiteDetail({
    required this.id,
    required this.code,
    required this.nom,
    this.adresse,
    this.cyclesActifs = 0,
    this.activitesEnCours = 0,
  });

  final String id;
  final String code;
  final String nom;
  final String? adresse;
  final int cyclesActifs;
  final int activitesEnCours;

  @override
  List<Object?> get props => [
    id,
    code,
    nom,
    adresse,
    cyclesActifs,
    activitesEnCours,
  ];
}

class ExploitationDetail extends Equatable {
  const ExploitationDetail({
    required this.id,
    required this.code,
    required this.nom,
    required this.sites,
  });

  final String id;
  final String code;
  final String nom;
  final List<SiteDetail> sites;

  @override
  List<Object?> get props => [id, code, nom, sites];
}

class PatronDetail extends Equatable {
  const PatronDetail({
    required this.id,
    required this.nom,
    required this.telephone,
    required this.actif,
    required this.agents,
    required this.exploitations,
  });

  final String id;
  final String nom;
  final String telephone;
  final bool actif;
  final int agents;
  final List<ExploitationDetail> exploitations;

  @override
  List<Object?> get props => [id, nom, telephone, actif, agents, exploitations];
}

ExploitationDetail _exploitation(Map<String, dynamic> e) => ExploitationDetail(
  id: e['id'].toString(),
  code: e['code'] as String,
  nom: e['nom'] as String,
  sites: (e['sites'] as List<dynamic>)
      .map((s) => s as Map<String, dynamic>)
      .map(
        (s) => SiteDetail(
          id: s['id'].toString(),
          code: s['code'] as String,
          nom: s['nom'] as String,
          adresse: s['adresse'] as String?,
          cyclesActifs: s['cyclesActifs'] as int? ?? 0,
          activitesEnCours: s['activitesEnCours'] as int? ?? 0,
        ),
      )
      .toList(),
);

final exploitationsProvider = FutureProvider<List<ExploitationDetail>>((
  ref,
) async {
  final json = await ref.watch(apiClientProvider).get('/exploitations');
  return (json['data'] as List<dynamic>)
      .map((e) => _exploitation(e as Map<String, dynamic>))
      .toList();
});

final adminPatronsProvider = FutureProvider<List<PatronDetail>>((ref) async {
  final json = await ref.watch(apiClientProvider).get('/admin/patrons');
  return (json['data'] as List<dynamic>).map((p) {
    final m = p as Map<String, dynamic>;
    return PatronDetail(
      id: m['id'].toString(),
      nom: m['nom'] as String,
      telephone: m['telephone'] as String,
      actif: m['actif'] as bool,
      agents: m['agents'] as int? ?? 0,
      exploitations: (m['exploitations'] as List<dynamic>)
          .map((e) => _exploitation(e as Map<String, dynamic>))
          .toList(),
    );
  }).toList();
});
