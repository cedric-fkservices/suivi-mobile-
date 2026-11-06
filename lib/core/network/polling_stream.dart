import 'dart:async';

import '../config/api_config.dart';
import 'api_client.dart';

Stream<T> pollingStream<T>({
  required ApiClient client,
  required Set<String> resources,
  required Future<T> Function() fetch,
  Duration interval = ApiConfig.refreshInterval,
}) {
  late final StreamController<T> controller;
  Timer? timer;
  StreamSubscription<String>? changes;
  var hasData = false;
  var busy = false;
  var again = false;

  Future<void> load() async {
    if (busy) {
      again = true;
      return;
    }
    busy = true;
    try {
      final value = await fetch();
      hasData = true;
      if (!controller.isClosed) controller.add(value);
    } catch (error, stack) {
      if (!hasData && !controller.isClosed) controller.addError(error, stack);
    } finally {
      busy = false;
      if (again && !controller.isClosed) {
        again = false;
        unawaited(load());
      }
    }
  }

  controller = StreamController<T>(
    onListen: () {
      unawaited(load());
      timer = Timer.periodic(interval, (_) => load());
      changes = client.changes.where(resources.contains).listen((_) => load());
    },
    onCancel: () async {
      timer?.cancel();
      await changes?.cancel();
    },
  );

  return controller.stream;
}
