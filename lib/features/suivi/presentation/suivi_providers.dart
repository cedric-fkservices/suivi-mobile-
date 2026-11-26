import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers/api_providers.dart';
import '../data/suivi_models.dart';
import '../data/suivi_service.dart';

final suiviServiceProvider = Provider<SuiviService>(
  (ref) => SuiviService(ref.watch(apiClientProvider)),
);

final cyclesActifsProvider = FutureProvider.autoDispose<List<CycleActif>>(
  (ref) => ref.watch(suiviServiceProvider).cycles(),
);

final rationConseilleeProvider = FutureProvider.autoDispose
    .family<RationConseillee, (String, String?)>(
      (ref, bac) => ref
          .watch(suiviServiceProvider)
          .rationConseillee(bac.$1, affectationId: bac.$2),
    );

final peseesProvider = FutureProvider.autoDispose
    .family<List<PeseeHistorique>, String>(
      (ref, lotId) => ref.watch(suiviServiceProvider).pesees(lotId),
    );

final saisiesEnAttenteProvider = StreamProvider<List<SaisieEnAttente>>(
  (ref) => ref.watch(suiviServiceProvider).surveiller(),
);
