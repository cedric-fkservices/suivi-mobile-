import 'package:aqua_gestion/core/router/route_names.dart';
import 'package:aqua_gestion/core/widgets/bottom_nav_bar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:aqua_gestion/features/activities/presentation/screens/activities_screen.dart';
import 'package:aqua_gestion/features/activities/presentation/screens/activity_detail_screen.dart';
import 'package:aqua_gestion/features/agent/presentation/screens/agent_activity_detail_screen.dart';
import 'package:aqua_gestion/features/agent/presentation/screens/agent_confirmation_screen.dart';
import 'package:aqua_gestion/features/agent/presentation/screens/agent_declare_screen.dart';
import 'package:aqua_gestion/features/activities/presentation/screens/saisie_faite_screen.dart';
import 'package:aqua_gestion/features/agent/presentation/screens/agent_home_screen.dart';
import 'package:aqua_gestion/features/agent/presentation/screens/agent_proof_screen.dart';
import 'package:aqua_gestion/features/agent/presentation/screens/agent_sync_screen.dart';
import 'package:aqua_gestion/features/auth/presentation/providers/auth_providers.dart';
import 'package:aqua_gestion/features/auth/presentation/screens/login_screen.dart';
import 'package:aqua_gestion/features/auth/presentation/screens/splash_screen.dart';
import 'package:aqua_gestion/features/home/presentation/screens/home_screen.dart';
import 'package:aqua_gestion/features/locations/presentation/screens/locations_screen.dart';
import 'package:aqua_gestion/features/lots/presentation/screens/lots_screen.dart';
import 'package:aqua_gestion/features/more/presentation/screens/more_screen.dart';
import 'package:aqua_gestion/features/profile/presentation/screens/profile_screen.dart';
import 'package:aqua_gestion/features/stocks/presentation/screens/stocks_screen.dart';
import 'package:aqua_gestion/features/suivi/presentation/suivi_screen.dart';
import 'package:aqua_gestion/features/sites/presentation/screens/admin_patrons_screen.dart';
import 'package:aqua_gestion/features/sites/presentation/screens/exploitations_screen.dart';
import 'package:aqua_gestion/features/rappels/presentation/rappels_screen.dart';
import 'package:aqua_gestion/features/users/presentation/screens/users_screen.dart';

final appRouterProvider = Provider<GoRouter>((ref) {
  final authState = ref.watch(authStateChangesProvider);

  return GoRouter(
    initialLocation: RouteNames.splash,
    debugLogDiagnostics: false,
    redirect: (context, state) {
      final isSplash = state.matchedLocation == RouteNames.splash;
      if (authState.isLoading && isSplash) return null;

      final user = authState.value;
      final isLoggedIn = user != null;
      final isLoggingIn = state.matchedLocation == RouteNames.login;

      if (!isLoggedIn && !isLoggingIn) return RouteNames.login;
      if (isLoggedIn && (isLoggingIn || isSplash)) {
        return user.isSuperAdmin
            ? RouteNames.adminPatrons
            : user.isPatron
            ? RouteNames.home
            : RouteNames.agentHome;
      }
      if (!isLoggedIn && isSplash) return RouteNames.login;

      if (isLoggedIn) {
        if (user.isSuperAdmin &&
            state.matchedLocation != RouteNames.adminPatrons &&
            state.matchedLocation != RouteNames.profile) {
          return RouteNames.adminPatrons;
        }
        if (!user.isSuperAdmin &&
            state.matchedLocation == RouteNames.adminPatrons) {
          return user.isPatron ? RouteNames.home : RouteNames.agentHome;
        }
        if (!user.isPatron && state.matchedLocation == RouteNames.home) {
          return RouteNames.agentHome;
        }
        if (user.isPatron && state.matchedLocation == RouteNames.agentHome) {
          return RouteNames.home;
        }
      }
      return null;
    },
    routes: [
      GoRoute(
        path: RouteNames.splash,
        name: 'splash',
        builder: (context, state) => const SplashScreen(),
      ),
      GoRoute(
        path: RouteNames.login,
        name: 'login',
        builder: (context, state) => const LoginScreen(),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          return Scaffold(
            body: navigationShell,
            bottomNavigationBar: AppBottomNavBar(
              currentIndex: navigationShell.currentIndex,
              onTap: navigationShell.goBranch,
              items: const [
                AppBottomNavBarItem(
                  icon: Icons.home_outlined,
                  activeIcon: Icons.home,
                  label: 'Accueil',
                ),
                AppBottomNavBarItem(
                  icon: Icons.calendar_month_outlined,
                  activeIcon: Icons.calendar_month,
                  label: 'Activités',
                ),
                AppBottomNavBarItem(
                  icon: Icons.layers_outlined,
                  activeIcon: Icons.layers,
                  label: 'Cycles',
                ),
                AppBottomNavBarItem(
                  icon: Icons.inventory_2_outlined,
                  activeIcon: Icons.inventory_2,
                  label: 'Stocks',
                ),
                AppBottomNavBarItem(
                  icon: Icons.more_horiz,
                  activeIcon: Icons.more_horiz,
                  label: 'Plus',
                ),
              ],
            ),
          );
        },
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: RouteNames.home,
                name: 'home',
                builder: (context, state) => const HomeScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: RouteNames.activities,
                name: 'activities',
                builder: (context, state) => const ActivitiesScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: RouteNames.lots,
                name: 'lots',
                builder: (context, state) => const LotsScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: RouteNames.stocks,
                name: 'stocks',
                builder: (context, state) => const StocksScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: RouteNames.more,
                name: 'more',
                builder: (context, state) => const MoreScreen(),
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: RouteNames.locations,
        name: 'locations',
        builder: (context, state) => const LocationsScreen(),
      ),
      GoRoute(
        path: RouteNames.exploitations,
        name: 'exploitations',
        builder: (context, state) => const ExploitationsScreen(),
      ),
      GoRoute(
        path: RouteNames.adminPatrons,
        name: 'admin-patrons',
        builder: (context, state) => const AdminPatronsScreen(),
      ),
      GoRoute(
        path: RouteNames.rappels,
        name: 'rappels',
        builder: (context, state) => const RappelsScreen(),
      ),
      GoRoute(
        path: RouteNames.users,
        name: 'users',
        builder: (context, state) => const UsersScreen(),
      ),
      GoRoute(
        path: RouteNames.profile,
        name: 'profile',
        builder: (context, state) => const ProfileScreen(),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          return Scaffold(
            body: navigationShell,
            bottomNavigationBar: AppBottomNavBar(
              currentIndex: navigationShell.currentIndex,
              onTap: (i) => navigationShell.goBranch(
                i,
                initialLocation: i == navigationShell.currentIndex,
              ),
              items: const [
                AppBottomNavBarItem(
                  icon: Icons.checklist_outlined,
                  activeIcon: Icons.checklist,
                  label: 'Tâches',
                ),
                AppBottomNavBarItem(
                  icon: Icons.scale_outlined,
                  activeIcon: Icons.scale,
                  label: 'Suivi',
                ),
                AppBottomNavBarItem(
                  icon: Icons.cloud_outlined,
                  activeIcon: Icons.cloud,
                  label: 'Synchro',
                ),
                AppBottomNavBarItem(
                  icon: Icons.person_outline,
                  activeIcon: Icons.person,
                  label: 'Profil',
                ),
              ],
            ),
          );
        },
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: RouteNames.agentHome,
                name: 'agent-home',
                builder: (context, state) => const AgentHomeScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: RouteNames.agentSuivi,
                name: 'agent-suivi',
                builder: (context, state) => const SuiviScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: RouteNames.agentSync,
                name: 'agent-sync',
                builder: (context, state) => const AgentSyncScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: RouteNames.agentProfile,
                name: 'agent-profile',
                builder: (context, state) => const ProfileScreen(),
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: RouteNames.agentDeclare,
        name: 'agent-declare',
        builder: (context, state) => const AgentDeclareScreen(),
      ),
      GoRoute(
        path: RouteNames.saisieFaite,
        name: 'saisie-faite',
        builder: (context, state) => const SaisieFaiteScreen(),
      ),
      GoRoute(
        path: RouteNames.activityDetail,
        name: 'agent-activity-detail',
        builder: (context, state) =>
            AgentActivityDetailScreen(activityId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: RouteNames.patronActivityDetail,
        name: 'patron-activity-detail',
        builder: (context, state) =>
            ActivityDetailScreen(activityId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: RouteNames.proofCapture,
        name: 'agent-proof-capture',
        builder: (context, state) =>
            AgentProofScreen(activityId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: RouteNames.activityDone,
        name: 'agent-activity-done',
        builder: (context, state) => AgentConfirmationScreen(
          enAttente: state.uri.queryParameters['attente'] == '1',
        ),
      ),
      GoRoute(
        path: RouteNames.suivi,
        name: 'suivi',
        builder: (context, state) => const SuiviScreen(),
      ),
      GoRoute(
        path: RouteNames.syncStatus,
        name: 'agent-sync-status',
        builder: (context, state) => const AgentSyncScreen(),
      ),
    ],
  );
});
