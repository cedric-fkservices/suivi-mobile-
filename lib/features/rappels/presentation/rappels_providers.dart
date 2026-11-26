import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers/api_providers.dart';
import '../data/rappel_models.dart';
import '../data/rappel_service.dart';

final rappelServiceProvider = Provider<RappelService>(
  (ref) => RappelService(ref.watch(apiClientProvider)),
);

final rappelsProvider = FutureProvider.autoDispose<List<RappelEntity>>(
  (ref) => ref.watch(rappelServiceProvider).lister(),
);
