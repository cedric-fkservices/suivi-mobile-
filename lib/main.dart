import 'dart:async';
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';

import 'core/providers/connectivity_providers.dart';
import 'core/providers/push_providers.dart';
import 'core/router/app_router.dart';
import 'core/router/route_names.dart';
import 'core/theme/app_theme.dart';
import 'features/auth/domain/entities/user_entity.dart';
import 'features/auth/presentation/providers/auth_providers.dart';
import 'features/suivi/presentation/suivi_providers.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  PlatformDispatcher.instance.onError = (erreur, pile) => true;
  GoogleFonts.inter();
  runApp(const ProviderScope(child: MyApp()));
}

class MyApp extends ConsumerStatefulWidget {
  const MyApp({super.key});

  @override
  ConsumerState<MyApp> createState() => _MyAppState();
}

class _MyAppState extends ConsumerState<MyApp> {
  StreamSubscription<Map<String, String>>? _taps;

  Map<String, String>? _enAttente;

  @override
  void initState() {
    super.initState();
    final push = ref.read(pushServiceProvider);
    unawaited(push.init());
    _taps = push.taps.listen(_ouvrir);
  }

  @override
  void dispose() {
    _taps?.cancel();
    super.dispose();
  }

  void _ouvrir(Map<String, String> donnees) {
    final user = ref.read(authStateChangesProvider).value;
    if (user == null) {
      _enAttente = donnees;
      return;
    }

    final chemin = _destination(user, donnees);
    if (chemin != null) ref.read(appRouterProvider).push(chemin);
  }

  String? _destination(UserEntity user, Map<String, String> donnees) {
    final activityId = donnees['activity_id'];

    if (donnees['type'] == 'stock_bas') return RouteNames.stocks;
    if (donnees['type'] == 'rappel_patron') return RouteNames.rappels;
    if (donnees['type'] == 'activites_assignees') {
      return user.isAgent ? RouteNames.agentHome : RouteNames.activities;
    }
    if (activityId != null && activityId.isNotEmpty) {
      return user.isPatron
          ? RouteNames.patronActivityDetailPath(activityId)
          : RouteNames.activityDetailPath(activityId);
    }
    return user.isAgent ? RouteNames.agentHome : null;
  }

  @override
  Widget build(BuildContext context) {
    final router = ref.watch(appRouterProvider);

    ref.listen(authStateChangesProvider, (_, suivant) {
      final user = suivant.value;
      if (user == null) return;

      unawaited(ref.read(pushServiceProvider).register());
      unawaited(ref.read(suiviServiceProvider).envoyerEnAttente());

      final attente = _enAttente;
      if (attente != null) {
        _enAttente = null;
        WidgetsBinding.instance.addPostFrameCallback((_) => _ouvrir(attente));
      }
    });

    ref.listen(isOnlineProvider, (_, enLigne) {
      if (enLigne && ref.read(authStateChangesProvider).value != null) {
        unawaited(ref.read(suiviServiceProvider).envoyerEnAttente());
      }
    });

    return MaterialApp.router(
      title: 'Gestion',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      routerConfig: router,
      locale: const Locale('fr', 'FR'),
      supportedLocales: const [Locale('fr', 'FR')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
    );
  }
}
