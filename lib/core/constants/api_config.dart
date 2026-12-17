class ApiConfig {
  static const String siteUrl = "https://awsdemo.co.in/findmycarz";
  static const String baseUrl = "$siteUrl/api/admin";

  // Auth Endpoints
  static const String authLogin = "/auth/login";
  static const String authMe = "/auth/me";
  static const String authLogout = "/auth/logout";

  // Profile & Security Endpoints
  static const String profile = "/profile";
  static const String profileUpdate = "/profile/update";
  static const String changePassword = "/profile/change-password";

  // Dashboard & Leads Endpoints
  static const String dashboard = "/dashboard";
  static const String administrators = "/administrators";
  static const String administratorsMeta = "/administrators/meta/options";
  static const String roles = "/roles";
  static const String users = "/users";
  static const String usersHierarchy = "/users/meta/hierarchy";
  static const String crmLeads = "/leads";
  static const String crmLeadsStats = "/leads/stats";
  static const String leadsExportRto = "/leads/export-rto";
  static const String insuranceLeads = "/leads/insurance";
  static const String contactLeads = "/leads/contact";
  static const String updateLeadStatus = "/leads/update-status";
  static const String leadsStaffAdministrators = "/leads/staff/administrators";
  static const String leadAjaxCars = "$siteUrl/fmc@1357admin/leads/ajax/cars";
  static const String leadAjaxCities =
      "$siteUrl/fmc@1357admin/leads/ajax/cities";
  static const String leadUpdateCardSeen =
      "$siteUrl/fmc@1357admin/leads/loan/update-card-seen";
  static String leadDocuments(String leadId) =>
      "$siteUrl/administrators/leads/loan/$leadId/documents";

  // Legacy / Master Fallbacks
  static const String cars = "/cars";
  static String carWebUpdate(String id) => "$siteUrl/fmc@1357admin/cars/$id";
  static String carGallery(String id) => "/cars/$id/gallery";
  static String carGalleryImageDelete(String imageId) =>
      "/cars/gallery/$imageId";
  static String carToggleField(String id) => "/cars/$id/toggle-field";
  static const String carsStats = "/cars/stats";
  static const String carsExport = "/cars/export";
  static const String carsMyInventory = "/cars/my-inventory";
  static const String carsOwnerListed = "/cars/owner-listed";
  static const String outwardPayouts = "/payout/outward-list";
  static const String disbursementReport = "/payout/disbursement-report";
  static const String inwardRules = "/payout/inward-rules";
  static const String inwardPayouts = "/payout/inward-list";
  static const String cmsBlogs = "/cms/blogs";
  static const String cmsTestimonials = "/cms/testimonials";
  static String cmsTestimonialToggleStatus(String id) =>
      "$cmsTestimonials/$id/toggle-status";
  static const String cmsFlashNews = "/cms/flash-news";
  static const String cmsCarLoans = "/cms/car-loans";
  static String cmsCarLoanToggleStatus(String id) =>
      "$cmsCarLoans/$id/toggle-status";
  static const String masterBrands = "/master/brands";
  static const String masterModels = "/master/models";
  static const String masterCities = "/master/cities";
  static const String masterColors = "/master/colors";
  static const String masterBodyTypes = "/master/body-types";
  static const String masterFeatures = "/master/features";
  static const String masterRtoRules = "/master/rto-rules";
  static const String masterTcsRules = "/master/tcs-rules";
  static const String masterHomeSections = "/master/home-sections";
  static const String masterPublishingOptions = "/master/publishing-options";

  // Timeouts
  static const int connectTimeout = 15000;
  static const int receiveTimeout = 15000;
}
