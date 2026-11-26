class RouteNames {
  RouteNames._();

  static const splash = '/splash';
  static const login = '/login';
  static const home = '/home';
  static const agentHome = '/agent/home';
  static const agentSuivi = '/agent/suivi';
  static const agentDeclare = '/agent/declarer';
  static const saisieFaite = '/saisir-intervention';
  static const agentSync = '/agent/sync';
  static const agentProfile = '/agent/profile';
  static const activities = '/activities';
  static const lots = '/lots';
  static const stocks = '/stocks';
  static const more = '/more';
  static const activityDetail = '/activity/:id';
  static const patronActivityDetail = '/patron/activity/:id';
  static const proofCapture = '/activity/:id/proof';
  static const activityDone = '/activity-done';
  static const syncStatus = '/sync';
  static const suivi = '/suivi';
  static const profile = '/profile';

  static const locations = '/more/locations';
  static const users = '/more/users';
  static const rappels = '/more/rappels';
  static const exploitations = '/more/exploitations';
  static const adminPatrons = '/admin/patrons';

  static String activityDetailPath(String id) => '/activity/$id';
  static String patronActivityDetailPath(String id) => '/patron/activity/$id';
  static String proofCapturePath(String id) => '/activity/$id/proof';
}
