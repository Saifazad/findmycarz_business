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
  static const String administratorsMetaRoles = "/administrators/meta/roles";
  static const String administratorsMetaStates = "/administrators/meta/states";
  static const String administratorsMetaModularAccess =
      "/administrators/meta/modular-access";
  static const String roles = "/roles";
  static const String users = "/users";
  static const String usersHierarchy = "/users/meta/hierarchy";
  static const String crmLeads = "/leads";
  static const String crmLeadsStats = "/leads/stats";
  static const String leadsExportRto = "/leads/export-rto";
  static const String insuranceLeads = "/leads/insurance";
  static const String contactLeads = "/leads/contact";
  static const String updateLeadStatus = "/leads/workflow/save-followup";
  static const String leadWorkflowSaveFollowup = "/leads/workflow/save-followup";
  static String leadFollowup(String leadId) => "/leads/$leadId/followup";
  static const String leadWorkflowSavePayment = "/leads/workflow/save-payment";
  static const String leadWorkflowSendOtp = "/leads/workflow/send-otp";
  static const String leadWorkflowCheckOtp = "/leads/workflow/check-otp-status";
  static const String leadWorkflowUndertaking =
      "/leads/workflow/send-undertaking-link";
  static const String leadsStaffAdministrators = "/leads/staff/administrators";
  static const String leadAjaxCars = "/leads/meta/cars";
  static const String leadAjaxCities = "/leads/meta/cities";
  static const String leadsMetaOptions = "/leads/meta/options";
  static const String leadsMetaStatuses = "/leads/meta/statuses";
  static const String leadsLeadControls = "/leads/lead-controls";
  static const String leadUpdateCardSeen = "/leads/mark-card-seen";
  static String leadAssign(String leadId) => "/leads/$leadId/assign";
  static const String leadWorkflowAssign = "/leads/workflow/assign";
  static String leadDocuments(String leadId) => "/leads/$leadId/documents";
  static String leadDocumentDelete(String docId) => "/leads/documents/$docId";
  static String leadContactStatus(String id) => "/leads/contact/$id/status";
  static const String dealers = "/dealers";
  static const String dealersStats = "/dealers/stats";
  static String dealerLimit(String id) => "/dealers/$id/limit";
  static String dealerPayoutRates(String id) => "/dealers/$id/payout-rates";
  static String dealerLeads(String id) => "/dealers/$id/leads";
  static String dealerCars(String id) => "/dealers/$id/cars";

  // Legacy / Master Fallbacks
  static const String cars = "/cars";
  static const String carsMeta = "/cars/meta/options";
  static const String carsVerifyRc = "/cars/verify-rc";
  static String carAssign(String id) => "/cars/$id/assign";
  static const String carsReorder = "/cars/reorder";
  static String carWebUpdate(String id) => "/cars/$id";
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
  static const String inwardRulesSave = "/payout/inward-rules/save";
  static String inwardRuleDetail(String id) => "/payout/inward-rules/rule/$id";
  static const String inwardPayouts = "/payout/inward-list";
  static const String payoutStats = "/payout/stats";
  static const String payoutOptions = "/payout/meta/options";
  static const String payoutCalculate = "/payout/calculate";
  static const String payoutRecords = "/payout/records";
  static const String payoutSlabs = "/payout/slabs";
  static const String payoutApprovals = "/payout/approvals";
  static const String payoutTargets = "/payout/targets";
  static const String payoutSettings = "/payout/settings";
  static const String payoutPddPending = "/payout/pdd-pending";
  static const String payoutDealerDashboard = "/payout/dealer-dashboard";
  static const String payoutDealerInvoices = "/payout/dealer-invoices";
  static const String cmsBlogs = "/cms/blogs";
  static const String cmsTestimonials = "/cms/testimonials";
  static String cmsTestimonialToggleStatus(String id) =>
      "$cmsTestimonials/$id/toggle-status";
  static const String cmsFlashNews = "/cms/flash-news";
  static String cmsFlashNewsToggleStatus(String id) =>
      "$cmsFlashNews/$id/toggle-status";
  static const String cmsCarLoans = "/cms/car-loans";
  static String cmsCarLoanToggleStatus(String id) =>
      "$cmsCarLoans/$id/toggle-status";
  static const String rolesToggleReorder = "/roles/reorder";
  static String roleToggleStatus(String id) => "/roles/$id/toggle-status";
  static const String masterBrands = "/master/brands";
  static const String masterModels = "/master/models";
  static const String masterCities = "/administrators/meta/cities";
  static const String masterDataStore = "/master-data/store";
  static const String masterDataDelete = "/master-data/delete";
  static const String masterColors = "/master/colors";
  static const String masterBodyTypes = "/master/body-types";
  static const String masterFeatures = "/master/features";
  static const String masterRtoRules = "/master/rto-rules";
  static const String masterTcsRules = "/master/tcs-rules";
  static const String masterHomeSections = "/master/home-sections";
  static const String masterPublishingOptions = "/master/publishing-options";
  static const String masterFuelTypes = "/master/fuel-types";

  // Timeouts
  static const int connectTimeout = 15000;
  static const int receiveTimeout = 15000;
}
