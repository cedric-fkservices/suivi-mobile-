import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers/api_providers.dart';
import '../data/patron_service.dart';

final patronServiceProvider = Provider<PatronService>(
  (ref) => PatronService(ref.watch(apiClientProvider)),
);

final journalProvider = FutureProvider.autoDispose.family<Json, DateTime>(
  (ref, jour) => ref.watch(patronServiceProvider).journal(jour),
);

final ficheBacProvider = FutureProvider.autoDispose.family<Json, String>(
  (ref, id) => ref.watch(patronServiceProvider).ficheBac(id),
);

final rationsProvider = FutureProvider.autoDispose<List<Json>>(
  (ref) => ref.watch(patronServiceProvider).rations(),
);

final reglagesProvider = FutureProvider.autoDispose<Json>(
  (ref) => ref.watch(patronServiceProvider).reglages(),
);

final typesActiviteProvider = FutureProvider.autoDispose<List<Json>>(
  (ref) => ref.watch(patronServiceProvider).typesActivite(),
);

final filieresProvider = FutureProvider.autoDispose<List<Json>>(
  (ref) => ref.watch(patronServiceProvider).filieres(),
);

final typesEmplacementProvider = FutureProvider.autoDispose<List<Json>>(
  (ref) => ref.watch(patronServiceProvider).typesEmplacement(),
);

final ventesProvider = FutureProvider.autoDispose.family<Json, String>(
  (ref, paiement) => ref
      .watch(patronServiceProvider)
      .ventes(paiement: paiement.isEmpty ? null : paiement),
);

final bacsVendablesProvider = FutureProvider.autoDispose<List<Json>>(
  (ref) => ref.watch(patronServiceProvider).bacsVendables(),
);

final historiqueCycleProvider = FutureProvider.autoDispose.family<Json, String>(
  (ref, id) => ref.watch(patronServiceProvider).historiqueCycle(id),
);

final historiqueBacProvider = FutureProvider.autoDispose.family<Json, String>(
  (ref, id) => ref.watch(patronServiceProvider).historiqueBac(id),
);
