import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../notifications/push_service.dart';
import 'api_providers.dart';

final pushServiceProvider = Provider<PushService>((ref) {
  final service = PushService(ref.watch(apiClientProvider));
  ref.onDispose(service.dispose);
  return service;
});
