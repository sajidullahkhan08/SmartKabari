abstract final class AppRoutes {
  static const login = '/login',
      signup = '/signup',
      pending = '/pending',
      suspended = '/suspended';
  static const customerHome = '/customer/home',
      catalog = '/customer/catalog',
      estimate = '/customer/estimate',
      request = '/customer/request',
      pickups = '/customer/pickups',
      customerProfile = '/customer/profile';
  static const collectorJobs = '/collector/jobs',
      collectorActive = '/collector/active',
      collectorEarnings = '/collector/earnings',
      collectorProfile = '/collector/profile',
      devGallery = '/dev/gallery';
  static String materialDetail(String id) => '$catalog/$id';
  static String pickupDetail(String id) => '$pickups/$id';
  static String receipt(String id) => '${pickupDetail(id)}/receipt';
  static String collectorJobDetail(String id) => '$collectorJobs/$id';
  static String collectorWeigh(String id) => '$collectorActive/$id';
}
