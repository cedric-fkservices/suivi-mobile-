class RouteNames {
  RouteNames._();

  static const splash = '/splash';
  static const login = '/login';
  static const home = '/home';
  static const agentHome = '/agent/home';
  static const activities = '/activities';
  static const lots = '/lots';
  static const stocks = '/stocks';
  static const more = '/more';
  static const activityDetail = '/activity/:id';
  static const proofCapture = '/activity/:id/proof';
  static const activityDone = '/activity-done';
  static const syncStatus = '/sync';
  static const profile = '/profile';

  static const locations = '/more/locations';
  static const users = '/more/users';
  static const exploitations = '/more/exploitations';
  static const adminPatrons = '/admin/patrons';

  static String activityDetailPath(String id) => '/activity/$id';
  static String proofCapturePath(String id) => '/activity/$id/proof';
}
