import 'crm_lead_model.dart';

class AdminDashboardModel {
  final int totalCars;
  final int availableCars;
  final int soldCars;
  final int ownerListedCars;
  final int myInventory;
  final int totalBrands;
  final int totalLeads;
  final int totalLogins;
  final int totalDisbursed;
  final int insuranceLeads;
  final int contactEnquiries;
  final int rtoProcessCount;
  final int rtoDoneCount;
  final int pddPendingCount;
  final bool canAddLead;
  final bool canEditLead;
  final bool canAssignLeads;
  final bool canAssignRtoAgent;
  final bool isRto;
  final bool isMd;
  final bool isDealer;
  final bool hasCarAccess;
  final bool hasContactAccess;

  final LoanCategoryStats usedCarLoans;
  final LoanCategoryStats newCarLoans;
  final LoanCategoryStats btTopupLoans;
  final LoanCategoryStats refinanceLoans;
  final LoanCategoryStats personalLoans;
  final LoanCategoryStats businessLoans;
  final LoanCategoryStats homeLoans;
  final LoanCategoryStats lapLoans;

  final List<CrmLeadModel> recentLeads;
  final List<RecentCarItem> recentCars;
  final Map<String, String> availableMonths;
  final bool hasFilterOptions;
  final Map<String, String> leadStatusOptions;
  final Map<String, String> pddDaysOptions;
  final Map<String, String> dealersOptions;
  final Map<String, String> zsmOptions;
  final Map<String, String> rsmOptions;
  final Map<String, String> asmOptions;
  final Map<String, String> smOptions;
  final Map<String, String> agentsOptions;
  final Map<String, String> agentRoleOptions;
  final String? dashboardTitle;
  final List<DashboardCardItem> cards;

  AdminDashboardModel({
    this.totalCars = 0,
    this.availableCars = 0,
    this.soldCars = 0,
    this.ownerListedCars = 0,
    this.myInventory = 0,
    this.totalBrands = 0,
    this.totalLeads = 0,
    this.totalLogins = 0,
    this.totalDisbursed = 0,
    this.insuranceLeads = 0,
    this.contactEnquiries = 0,
    this.rtoProcessCount = 0,
    this.rtoDoneCount = 0,
    this.pddPendingCount = 0,
    this.canAddLead = false,
    this.canEditLead = false,
    this.canAssignLeads = false,
    this.canAssignRtoAgent = false,
    this.isRto = false,
    this.isMd = false,
    this.isDealer = false,
    this.hasCarAccess = false,
    this.hasContactAccess = false,
    LoanCategoryStats? usedCarLoans,
    LoanCategoryStats? newCarLoans,
    LoanCategoryStats? btTopupLoans,
    LoanCategoryStats? refinanceLoans,
    LoanCategoryStats? personalLoans,
    LoanCategoryStats? businessLoans,
    LoanCategoryStats? homeLoans,
    LoanCategoryStats? lapLoans,
    List<CrmLeadModel>? recentLeads,
    List<RecentCarItem>? recentCars,
    Map<String, String>? availableMonths,
    this.hasFilterOptions = false,
    Map<String, String>? leadStatusOptions,
    Map<String, String>? pddDaysOptions,
    Map<String, String>? dealersOptions,
    Map<String, String>? zsmOptions,
    Map<String, String>? rsmOptions,
    Map<String, String>? asmOptions,
    Map<String, String>? smOptions,
    Map<String, String>? agentsOptions,
    Map<String, String>? agentRoleOptions,
    this.dashboardTitle,
    List<DashboardCardItem>? cards,
  })  : usedCarLoans = usedCarLoans ??
            LoanCategoryStats(name: "Used Car Loan", colorHex: "#2563eb"),
        newCarLoans = newCarLoans ??
            LoanCategoryStats(name: "New Car Loan", colorHex: "#059669"),
        btTopupLoans = btTopupLoans ??
            LoanCategoryStats(name: "BT & Top-Up Loan", colorHex: "#7c3aed"),
        refinanceLoans = refinanceLoans ??
            LoanCategoryStats(name: "Car Loan Refinance", colorHex: "#d97706"),
        personalLoans = personalLoans ??
            LoanCategoryStats(name: "Personal Loan", colorHex: "#6366f1"),
        businessLoans = businessLoans ??
            LoanCategoryStats(name: "Business Loan", colorHex: "#ec4899"),
        homeLoans = homeLoans ??
            LoanCategoryStats(name: "Home Loan", colorHex: "#14b8a6"),
        lapLoans = lapLoans ??
            LoanCategoryStats(name: "Loan Against Property", colorHex: "#f59e0b"),
        recentLeads = recentLeads ?? const [],
        recentCars = recentCars ?? const [],
        availableMonths = availableMonths ?? const {},
        leadStatusOptions = leadStatusOptions ?? const {},
        pddDaysOptions = pddDaysOptions ?? const {},
        dealersOptions = dealersOptions ?? const {},
        zsmOptions = zsmOptions ?? const {},
        rsmOptions = rsmOptions ?? const {},
        asmOptions = asmOptions ?? const {},
        smOptions = smOptions ?? const {},
        agentsOptions = agentsOptions ?? const {},
        agentRoleOptions = agentRoleOptions ?? const {},
        cards = cards ?? const [];

  factory AdminDashboardModel.fromJson(Map<String, dynamic> json) {
    final rootData = json['data'] is Map ? json['data'] as Map<String, dynamic> : json;
    final stats = rootData['stats'] is Map ? rootData['stats'] as Map<String, dynamic> : rootData;
    final loansData = rootData['loan_types_breakdown'] ?? rootData['loan_types'] ?? rootData['loans'] ?? {};

    // Parse leads if present (supports plain List or paginated {data: [...]})
    List<CrmLeadModel> parsedLeads = [];
    final dynamic rawLeadsSource =
        rootData['leads'] ?? rootData['recent_leads'] ?? json['leads'];
    final dynamic rawLeadsList = (rawLeadsSource is Map)
        ? (rawLeadsSource['data'] ?? rawLeadsSource['items'])
        : rawLeadsSource;
    if (rawLeadsList is List) {
      parsedLeads = rawLeadsList
          .whereType<Map>()
          .map((e) => CrmLeadModel.fromJson(Map<String, dynamic>.from(e)))
          .toList();
    }

    // Parse recent cars if present
    List<RecentCarItem> parsedCars = [];
    if (rootData['recent_cars'] is List) {
      parsedCars = (rootData['recent_cars'] as List)
          .map((e) => RecentCarItem.fromJson(e as Map<String, dynamic>))
          .toList();
    }

    // Parse available_months map if present
    final Map<String, String> parsedMonths = {};
    final rawMonths = rootData['available_months'] ?? json['available_months'];
    if (rawMonths is Map) {
      rawMonths.forEach((k, v) {
        final key = k.toString().trim();
        final val = v?.toString().trim() ?? '';
        if (key.isNotEmpty && val.isNotEmpty) {
          parsedMonths[key] = val;
        }
      });
    }

    // Parse filter_options (role-based maps & hierarchy lists)
    Map<String, String> parseStringMap(dynamic raw) {
      final map = <String, String>{};
      if (raw is Map) {
        raw.forEach((k, v) {
          final key = k.toString().trim();
          final val = v?.toString().trim() ?? '';
          if (key.isNotEmpty && val.isNotEmpty) {
            map[key] = val;
          }
        });
      }
      return map;
    }

    Map<String, String> parseOptionCollection(dynamic raw) {
      if (raw is Map) return parseStringMap(raw);
      final map = <String, String>{};
      if (raw is List) {
        for (final item in raw) {
          if (item is Map) {
            final idVal =
                (item['id'] ?? item['value'] ?? item['code'] ?? item['key'])
                    ?.toString()
                    .trim();
            final labelVal = (item['full_name'] ??
                    item['name'] ??
                    item['company_name'] ??
                    item['dealership_name'] ??
                    item['role_name'] ??
                    item['title'] ??
                    item['label'] ??
                    item['username'])
                ?.toString()
                .trim();
            final key = (idVal != null && idVal.isNotEmpty) ? idVal : labelVal;
            final label =
                (labelVal != null && labelVal.isNotEmpty) ? labelVal : key;
            if (key != null &&
                key.isNotEmpty &&
                label != null &&
                label.isNotEmpty) {
              map[key] = label;
            }
          } else if (item != null) {
            final s = item.toString().trim();
            if (s.isNotEmpty && s.toLowerCase() != 'null') {
              map[s] = s;
            }
          }
        }
      }
      return map;
    }

    final rawFilterOptions = rootData['filter_options'] is Map
        ? rootData['filter_options'] as Map
        : (json['filter_options'] is Map ? json['filter_options'] as Map : null);
    final parsedLeadStatusOptions =
        parseStringMap(rawFilterOptions?['lead_statuses']);
    final parsedPddDaysOptions =
        parseStringMap(rawFilterOptions?['pdd_days_options']);
    final parsedDealersOptions =
        parseOptionCollection(rawFilterOptions?['dealers_list']);
    final parsedZsmOptions =
        parseOptionCollection(rawFilterOptions?['zsm_list']);
    final parsedRsmOptions =
        parseOptionCollection(rawFilterOptions?['rsm_list']);
    final parsedAsmOptions =
        parseOptionCollection(rawFilterOptions?['asm_list']);
    final parsedSmOptions =
        parseOptionCollection(rawFilterOptions?['sm_list']);
    final parsedAgentsOptions =
        parseOptionCollection(rawFilterOptions?['agents_list']);
    final parsedAgentRoleOptions =
        parseOptionCollection(rawFilterOptions?['agent_roles']);

    // Parse dynamic dashboard_title & cards if present
    final rawTitle = rootData['dashboard_title']?.toString().trim();
    final String? parsedDashboardTitle =
        (rawTitle != null && rawTitle.isNotEmpty) ? rawTitle : null;

    List<DashboardCardItem> parsedCards = [];
    if (rootData['cards'] is List) {
      parsedCards = (rootData['cards'] as List)
          .whereType<Map>()
          .map((e) => DashboardCardItem.fromJson(Map<String, dynamic>.from(e)))
          .toList();
    }

    return AdminDashboardModel(
      totalCars: _parseInt(stats['total_cars'], 0),
      availableCars: _parseInt(stats['available_cars'], 0),
      soldCars: _parseInt(stats['sold_cars'], 0),
      ownerListedCars: _parseInt(stats['owner_cars'] ?? stats['owner_listed_cars'], 0),
      myInventory: _parseInt(stats['my_inventory'] ?? stats['total_cars'], 0),
      totalBrands: _parseInt(stats['total_brands'] ?? stats['brands'], 0),
      totalLeads: _parseInt(
          stats['total_leads'] ?? stats['total_loan_leads'], 0),
      totalLogins: _parseInt(
          stats['total_login'] ??
              stats['total_logins'] ??
              stats['files_logged_in'] ??
              stats['logged_in_files'],
          0),
      totalDisbursed: _parseInt(
          stats['total_disbursed'] ?? stats['disbursed_leads'], 0),
      insuranceLeads: _parseInt(
          stats['insurance_leads'] ?? stats['insurance_count'], 0),
      contactEnquiries: _parseInt(
          stats['contact_enquiries'] ??
              stats['contact_leads'] ??
              stats['contacts'] ??
              stats['total_contacts'],
          0),
      rtoProcessCount: _parseInt(
          stats['rto_process_count'] ?? stats['rto_process'], 0),
      rtoDoneCount: _parseInt(stats['rto_done_count'] ?? stats['rto_done'], 0),
      pddPendingCount: _parseInt(
          stats['pdd_pending_count'] ?? stats['pdd_pending'], 0),
      canAddLead: (json['user_role_flags'] is Map &&
          json['user_role_flags']['can_add_lead'] == true),
      canEditLead: (json['user_role_flags'] is Map &&
          json['user_role_flags']['can_edit_lead'] == true),
      canAssignLeads: (json['user_role_flags'] is Map &&
          json['user_role_flags']['can_assign_leads'] == true),
      canAssignRtoAgent: (json['user_role_flags'] is Map &&
          json['user_role_flags']['can_assign_rto_agent'] == true),
      isRto: (json['user_role_flags'] is Map &&
          json['user_role_flags']['is_rto'] == true),
      isMd: (json['user_role_flags'] is Map &&
          json['user_role_flags']['is_md'] == true),
      isDealer: (json['user_role_flags'] is Map &&
          json['user_role_flags']['is_dealer'] == true),
      hasCarAccess: (json['user_role_flags'] is Map &&
          json['user_role_flags']['has_car_access'] == true),
      hasContactAccess: (json['user_role_flags'] is Map &&
          json['user_role_flags']['has_contact_access'] == true),
      usedCarLoans: LoanCategoryStats.fromJson(loansData['USED_CAR_LOAN'] ?? loansData['used_car_loan']),
      newCarLoans: LoanCategoryStats.fromJson(loansData['NEW_CAR_LOAN'] ?? loansData['new_car_loan']),
      btTopupLoans: LoanCategoryStats.fromJson(loansData['BT_TOPUP_LOAN'] ?? loansData['bt_topup_loan']),
      refinanceLoans: LoanCategoryStats.fromJson(loansData['CAR_LOAN_REFINANCE'] ?? loansData['refinance_loan']),
      personalLoans: LoanCategoryStats.fromJson(loansData['PERSONAL_LOAN'] ?? loansData['personal_loan']),
      businessLoans: LoanCategoryStats.fromJson(loansData['BUSINESS_LOAN'] ?? loansData['business_loan']),
      homeLoans: LoanCategoryStats.fromJson(loansData['HOME_LOAN'] ?? loansData['home_loan']),
      lapLoans: LoanCategoryStats.fromJson(loansData['LOAN_AGAINST_PROPERTIES'] ?? loansData['lap_loan']),
      recentLeads: parsedLeads,
      recentCars: parsedCars,
      availableMonths: parsedMonths,
      hasFilterOptions: rawFilterOptions != null,
      leadStatusOptions: parsedLeadStatusOptions,
      pddDaysOptions: parsedPddDaysOptions,
      dealersOptions: parsedDealersOptions,
      zsmOptions: parsedZsmOptions,
      rsmOptions: parsedRsmOptions,
      asmOptions: parsedAsmOptions,
      smOptions: parsedSmOptions,
      agentsOptions: parsedAgentsOptions,
      agentRoleOptions: parsedAgentRoleOptions,
      dashboardTitle: parsedDashboardTitle,
      cards: parsedCards,
    );
  }

  static int _parseInt(dynamic val, int defaultVal) {
    if (val == null) return defaultVal;
    if (val is int) return val;
    return int.tryParse(val.toString()) ?? defaultVal;
  }
}

class DashboardCardItem {
  final String key;
  final String label;
  final String value;
  final String icon;
  final String color;
  final String? subtitle;

  DashboardCardItem({
    required this.key,
    required this.label,
    required this.value,
    this.icon = '',
    this.color = 'primary',
    this.subtitle,
  });

  factory DashboardCardItem.fromJson(Map<String, dynamic> json) {
    return DashboardCardItem(
      key: json['key']?.toString() ?? '',
      label: json['label']?.toString() ?? json['title']?.toString() ?? '',
      value: json['value']?.toString() ?? '0',
      icon: json['icon']?.toString() ?? '',
      color: json['color']?.toString() ?? 'primary',
      subtitle: json['subtitle']?.toString(),
    );
  }
}

class LoanCategoryStats {
  final int totalFiles;
  final int inBankLogin;
  final int approved;
  final int disbursed;
  final int totalLeads;
  final String? name;
  final String? colorHex;

  LoanCategoryStats({
    int files = 0,
    this.inBankLogin = 0,
    this.approved = 0,
    this.disbursed = 0,
    int? totalLeads,
    this.name,
    this.colorHex,
  })  : totalFiles = files,
        totalLeads = totalLeads ?? files;

  factory LoanCategoryStats.fromJson(dynamic json) {
    if (json == null || json is! Map) {
      return LoanCategoryStats();
    }

    final total = json['total'] ?? json['files'] ?? json['total_leads'] ?? 0;
    final inLogin = json['login_count'] ?? json['in_bank_login'] ?? json['login'] ?? 0;
    final app = json['approved_count'] ?? json['approved'] ?? 0;
    final disb = json['disbursed_count'] ?? json['disbursed'] ?? 0;

    return LoanCategoryStats(
      files: int.tryParse(total.toString()) ?? 0,
      inBankLogin: int.tryParse(inLogin.toString()) ?? 0,
      approved: int.tryParse(app.toString()) ?? 0,
      disbursed: int.tryParse(disb.toString()) ?? 0,
      totalLeads: int.tryParse(total.toString()) ?? 0,
      name: json['name']?.toString(),
      colorHex: json['color']?.toString(),
    );
  }
}

class RecentCarItem {
  final int id;
  final String carName;
  final String? registrationNumber;
  final String? brand;
  final double? price;
  final String carStatus;

  RecentCarItem({
    required this.id,
    required this.carName,
    this.registrationNumber,
    this.brand,
    this.price,
    this.carStatus = 'Available',
  });

  factory RecentCarItem.fromJson(Map<String, dynamic> json) {
    return RecentCarItem(
      id: json['id'] is int ? json['id'] : int.tryParse(json['id']?.toString() ?? '0') ?? 0,
      carName: json['car_name']?.toString() ?? 'Car',
      registrationNumber: json['registration_number']?.toString(),
      brand: json['brand']?.toString(),
      price: double.tryParse(json['used_price']?.toString() ?? '0'),
      carStatus: json['car_status']?.toString() ?? 'Available',
    );
  }
}
