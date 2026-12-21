import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/rbac_helper.dart';
import '../../models/crm_lead_model.dart';
import '../../viewmodels/auth_viewmodel.dart';
import '../../viewmodels/leads_viewmodel.dart';
import '../../viewmodels/theme_viewmodel.dart';
import '../widgets/crm_drawer.dart';
import '../widgets/custom_back_button.dart';
import '../widgets/admin_profile_avatar.dart';
import 'create_loan_lead_screen.dart';
import 'loan_leads_cards_screen.dart';

class LoanCategoryFilter {
  final String label;
  final int count;

  const LoanCategoryFilter({required this.label, required this.count});
}

class PipelineStage {
  final String title;
  final int count;
  final int todayCount;
  final String? newBadge;
  final IconData icon;
  final Color iconColor;
  final Color iconBg;

  PipelineStage({
    required this.title,
    required this.count,
    this.todayCount = 0,
    this.newBadge,
    required this.icon,
    required this.iconColor,
    required this.iconBg,
  });
}

class _CategoryDashboardData {
  final int incomingTotal;
  final int incomingToday;
  final int incomingNew;
  final int webEnquiry;
  final int webEnquiryToday;
  final int webEnquiryNew;
  final int callback;
  final int callbackToday;
  final int callbackNew;
  final int manual;
  final int manualToday;
  final int manualNew;
  final int pipelineTotal;
  final Map<String, int> stageCounts;

  const _CategoryDashboardData({
    required this.incomingTotal,
    this.incomingToday = 0,
    required this.incomingNew,
    required this.webEnquiry,
    this.webEnquiryToday = 0,
    required this.webEnquiryNew,
    required this.callback,
    this.callbackToday = 0,
    required this.callbackNew,
    required this.manual,
    this.manualToday = 0,
    required this.manualNew,
    required this.pipelineTotal,
    this.stageCounts = const {},
  });
}

class LeadsListScreen extends StatefulWidget {
  final String? initialType;
  const LeadsListScreen({super.key, this.initialType});

  static const List<String> stageTitles = [
    "Contact Est.",
    "Follow Up",
    "Pick Up",
    "Doc Pending",
    "Doc Received",
    "Sent to Bank",
    "Login",
    "Rejected",
    "Approved",
    "Disbursed",
    "RTO Process (RTO Person)",
    "RTO Done",
    "Payment Requested",
    "Payment In Process",
    "Payment Done (Accounts)",
    "Vehicle Handover",
    "PDD Pending",
    "PDD Submitted",
    "Case Completed",
    "Case Cancellation",
    "Case Cancelled",
  ];

  static bool isIncomingLead(CrmLeadModel lead) {
    final rs = lead.rawStatus.toUpperCase();
    final s = lead.status.toLowerCase();
    return rs == 'NEW_LEAD' || rs == 'NEW' || s == 'new lead' || s == 'new';
  }

  static String stageTitleForLead(CrmLeadModel lead) {
    final rs = lead.rawStatus.toUpperCase();
    switch (rs) {
      case 'CONTACT_EST':
      case 'CONTACT_ESTABLISHED':
        return "Contact Est.";
      case 'FOLLOW_UP':
        return "Follow Up";
      case 'PICK_UP':
      case 'PICKUP':
        return "Pick Up";
      case 'DOC_PENDING':
        return "Doc Pending";
      case 'DOC_RECEIVED':
        return "Doc Received";
      case 'SENT_TO_BANK':
        return "Sent to Bank";
      case 'UNDER_PROCESS':
      case 'LOGIN':
        return "Login";
      case 'REJECTED':
        return "Rejected";
      case 'APPROVED':
        return "Approved";
      case 'DISBURSED':
        return "Disbursed";
      case 'RTO_PROCESS':
        return "RTO Process (RTO Person)";
      case 'RTO_DONE':
        return "RTO Done";
      case 'PAYMENT_REQUESTED':
        return "Payment Requested";
      case 'PAYMENT_IN_PROCESS':
        return "Payment In Process";
      case 'PAYMENT_DONE':
        return "Payment Done (Accounts)";
      case 'VEHICLE_HANDOVER':
        return "Vehicle Handover";
      case 'PDD_PENDING':
        return "PDD Pending";
      case 'PDD_SUBMITTED':
        return "PDD Submitted";
      case 'CASE_COMPLETED':
      case 'COMPLETED':
        return "Case Completed";
      case 'CASE_CANCELLATION':
        return "Case Cancellation";
      case 'CANCEL':
      case 'CASE_CANCELLED':
      case 'CANCELLED':
        return "Case Cancelled";
    }

    final label = lead.status.trim().toLowerCase().replaceAll(' ', '');
    for (final stTitle in stageTitles) {
      if (stTitle.toLowerCase().replaceAll(' ', '') == label) {
        return stTitle;
      }
    }
    return lead.status;
  }

  @override
  State<LeadsListScreen> createState() => _LeadsListScreenState();
}

class _LeadsListScreenState extends State<LeadsListScreen> {
  bool get _isDarkMode => context.watch<ThemeViewModel>().isDarkMode;
  String _activeCategory = "All";
  bool _isFiltersExpanded = false;

  @override
  void initState() {
    super.initState();
    if (widget.initialType != null && widget.initialType!.isNotEmpty) {
      final initial = widget.initialType!.toLowerCase();
      for (final label in _categoryLabels) {
        if (label.toLowerCase().contains(initial) ||
            initial.contains(label.toLowerCase())) {
          _activeCategory = label;
          break;
        }
      }
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        context.read<LeadsViewModel>().fetchLeads();
      }
    });
  }

  static const List<String> _categoryLabels = [
    "All",
    "Used Car - Sale Purchase",
    "New Car Loan",
    "Bt Topup Loan",
    "Car Loan Refinance",
    "Business Loan",
    "Home Loan",
    "Loan Against Property",
    "Personal Loan",
  ];

  static String _categoryForLead(CrmLeadModel lead) {
    switch (lead.rawLoanType.toUpperCase()) {
      case 'USED_CAR_LOAN':
        return "Used Car - Sale Purchase";
      case 'NEW_CAR_LOAN':
        return "New Car Loan";
      case 'BT_TOPUP_LOAN':
        return "Bt Topup Loan";
      case 'CAR_LOAN_REFINANCE':
        return "Car Loan Refinance";
      case 'BUSINESS_LOAN':
        return "Business Loan";
      case 'HOME_LOAN':
        return "Home Loan";
      case 'LOAN_AGAINST_PROPERTIES':
      case 'LOAN_AGAINST_PROPERTY':
        return "Loan Against Property";
      case 'PERSONAL_LOAN':
        return "Personal Loan";
      default:
        return lead.type;
    }
  }

  _CategoryDashboardData _computeDashboardData(
      List<CrmLeadModel> leads, LeadsViewModel vm) {
    final filtered = _activeCategory == "All"
        ? leads
        : leads.where((l) => _categoryForLead(l) == _activeCategory).toList();

    int webEnquiry = 0;
    int callback = 0;
    int manual = 0;
    int incomingTotal = 0;
    int pipelineTotal = 0;
    final stageCounts = <String, int>{};

    for (final lead in filtered) {
      if (LeadsListScreen.isIncomingLead(lead)) {
        incomingTotal++;
        final src = lead.leadSource;
        if (src == 'callback') {
          callback++;
        } else if (src == 'manual') {
          manual++;
        } else {
          webEnquiry++;
        }
      } else {
        pipelineTotal++;
        final stage = LeadsListScreen.stageTitleForLead(lead);
        stageCounts[stage] = (stageCounts[stage] ?? 0) + 1;
      }
    }

    final srcStats = vm.statsSources;
    final hasSrcStats = srcStats.isNotEmpty;
    final enqStats = srcStats['enquiry'] ?? const {};
    final cbStats = srcStats['callback'] ?? const {};
    final manStats = srcStats['manual'] ?? const {};

    final webCount = hasSrcStats ? (enqStats['total'] ?? webEnquiry) : webEnquiry;
    final cbCount = hasSrcStats ? (cbStats['total'] ?? callback) : callback;
    final manCount = hasSrcStats ? (manStats['total'] ?? manual) : manual;
    final newLeadCard = vm.statsCards['NEW_LEAD'] ?? const {};

    final webToday = enqStats['today'] ?? 0;
    final webNew = enqStats['new'] ?? webToday;
    final cbToday = cbStats['today'] ?? 0;
    final cbNew = cbStats['new'] ?? cbToday;
    final manToday = manStats['today'] ?? 0;
    final manNew = manStats['new'] ?? manToday;

    final incTotal = hasSrcStats
        ? (newLeadCard['total'] ?? (webCount + cbCount + manCount))
        : incomingTotal;
    final incToday = hasSrcStats
        ? (newLeadCard['today'] ?? (webToday + cbToday + manToday))
        : 0;
    final incNew = hasSrcStats
        ? (newLeadCard['new'] ?? (webNew + cbNew + manNew))
        : 0;

    return _CategoryDashboardData(
      incomingTotal: incTotal,
      incomingToday: incToday,
      incomingNew: incNew,
      webEnquiry: webCount,
      webEnquiryToday: webToday,
      webEnquiryNew: webNew,
      callback: cbCount,
      callbackToday: cbToday,
      callbackNew: cbNew,
      manual: manCount,
      manualToday: manToday,
      manualNew: manNew,
      pipelineTotal: pipelineTotal,
      stageCounts: stageCounts,
    );
  }

  final List<PipelineStage> _stages = [
    PipelineStage(
      title: "Contact Est.",
      count: 0,
      todayCount: 0,
      icon: Icons.person_outline,
      iconColor: AppColors.paletteBlue,
      iconBg: AppColors.paletteBlue,
    ),
    PipelineStage(
      title: "Follow Up",
      count: 0,
      todayCount: 0,
      icon: Icons.phone_callback_outlined,
      iconColor: AppColors.paletteGreen,
      iconBg: AppColors.paletteGreen,
    ),
    PipelineStage(
      title: "Pick Up",
      count: 0,
      todayCount: 0,
      icon: Icons.directions_car_outlined,
      iconColor: AppColors.paletteOrange,
      iconBg: AppColors.paletteOrange,
    ),
    PipelineStage(
      title: "Doc Pending",
      count: 0,
      todayCount: 0,
      icon: Icons.description_outlined,
      iconColor: AppColors.paletteCyan,
      iconBg: AppColors.paletteCyan,
    ),
    PipelineStage(
      title: "Doc Received",
      count: 0,
      todayCount: 0,
      icon: Icons.task_outlined,
      iconColor: AppColors.palettePurple,
      iconBg: AppColors.palettePurple,
    ),
    PipelineStage(
      title: "Sent to Bank",
      count: 0,
      todayCount: 0,
      icon: Icons.account_balance_outlined,
      iconColor: AppColors.paletteBlue,
      iconBg: AppColors.paletteBlue,
    ),
    PipelineStage(
      title: "Login",
      count: 0,
      todayCount: 0,
      icon: Icons.login_outlined,
      iconColor: AppColors.paletteCyan,
      iconBg: AppColors.paletteCyan,
    ),
    PipelineStage(
      title: "Rejected",
      count: 0,
      todayCount: 0,
      icon: Icons.cancel_outlined,
      iconColor: AppColors.paletteRed,
      iconBg: AppColors.paletteRed,
    ),
    PipelineStage(
      title: "Approved",
      count: 0,
      todayCount: 0,
      icon: Icons.check_circle_outline,
      iconColor: AppColors.paletteGreen,
      iconBg: AppColors.paletteGreen,
    ),
    PipelineStage(
      title: "Disbursed",
      count: 0,
      todayCount: 0,
      icon: Icons.verified_outlined,
      iconColor: AppColors.paletteGreen,
      iconBg: AppColors.paletteGreen,
    ),
    PipelineStage(
      title: "RTO Process (RTO Person)",
      count: 0,
      todayCount: 0,
      icon: Icons.commute_outlined,
      iconColor: AppColors.paletteBlue,
      iconBg: AppColors.paletteBlue,
    ),
    PipelineStage(
      title: "RTO Done",
      count: 0,
      todayCount: 0,
      icon: Icons.assignment_turned_in_outlined,
      iconColor: AppColors.paletteGreen,
      iconBg: AppColors.paletteGreen,
    ),
    PipelineStage(
      title: "Payment Requested",
      count: 0,
      todayCount: 0,
      icon: Icons.payments_outlined,
      iconColor: AppColors.paletteOrange,
      iconBg: AppColors.paletteOrange,
    ),
    PipelineStage(
      title: "Payment In Process",
      count: 0,
      todayCount: 0,
      icon: Icons.hourglass_top_outlined,
      iconColor: AppColors.paletteCyan,
      iconBg: AppColors.paletteCyan,
    ),
    PipelineStage(
      title: "Payment Done (Accounts)",
      count: 0,
      todayCount: 0,
      icon: Icons.price_check_outlined,
      iconColor: AppColors.paletteGreen,
      iconBg: AppColors.paletteGreen,
    ),
    PipelineStage(
      title: "Vehicle Handover",
      count: 0,
      todayCount: 0,
      icon: Icons.key_outlined,
      iconColor: AppColors.palettePurple,
      iconBg: AppColors.palettePurple,
    ),
    PipelineStage(
      title: "PDD Pending",
      count: 0,
      todayCount: 0,
      icon: Icons.pending_actions_outlined,
      iconColor: AppColors.paletteOrange,
      iconBg: AppColors.paletteOrange,
    ),
    PipelineStage(
      title: "PDD Submitted",
      count: 0,
      todayCount: 0,
      icon: Icons.cloud_done_outlined,
      iconColor: AppColors.paletteCyan,
      iconBg: AppColors.paletteCyan,
    ),
    PipelineStage(
      title: "Case Completed",
      count: 0,
      todayCount: 0,
      icon: Icons.done_all_outlined,
      iconColor: AppColors.paletteGreen,
      iconBg: AppColors.paletteGreen,
    ),
    PipelineStage(
      title: "Case Cancellation",
      count: 0,
      todayCount: 0,
      icon: Icons.remove_circle_outline,
      iconColor: AppColors.neutralMuted,
      iconBg: AppColors.neutralMuted,
    ),
    PipelineStage(
      title: "Case Cancelled",
      count: 0,
      todayCount: 0,
      icon: Icons.block_outlined,
      iconColor: AppColors.paletteRed,
      iconBg: AppColors.paletteRed,
    ),
  ];

  void _showCreateLeadModal() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const CreateLoanLeadScreen(),
      ),
    );
  }

  static String? _loanTypeCodeForCategory(String category) {
    switch (category) {
      case "Used Car - Sale Purchase":
        return "USED_CAR_LOAN";
      case "New Car Loan":
        return "NEW_CAR_LOAN";
      case "Bt Topup Loan":
        return "BT_TOPUP_LOAN";
      case "Car Loan Refinance":
        return "CAR_LOAN_REFINANCE";
      case "Business Loan":
        return "BUSINESS_LOAN";
      case "Home Loan":
        return "HOME_LOAN";
      case "Loan Against Property":
        return "LOAN_AGAINST_PROPERTIES";
      case "Personal Loan":
        return "PERSONAL_LOAN";
      default:
        return null;
    }
  }

  static String _cardKeyForStage(String title) {
    switch (title) {
      case "Contact Est.":
        return "CONTACT_ESTABLISHED";
      case "Follow Up":
        return "FOLLOW_UP";
      case "Pick Up":
        return "PICK_UP";
      case "Doc Pending":
        return "DOC_PENDING";
      case "Doc Received":
        return "DOC_RECEIVED";
      case "Sent to Bank":
        return "SENT_TO_BANK";
      case "Login":
        return "UNDER_PROCESS";
      case "Rejected":
        return "REJECTED";
      case "Approved":
        return "APPROVED";
      case "Disbursed":
        return "DISBURSED";
      case "RTO Process (RTO Person)":
        return "RTO_PROCESS";
      case "RTO Done":
        return "RTO_DONE";
      case "Payment Requested":
        return "PAYMENT_REQUESTED";
      case "Payment In Process":
        return "PAYMENT_IN_PROCESS";
      case "Payment Done (Accounts)":
        return "PAYMENT_DONE";
      case "Vehicle Handover":
        return "VEHICLE_HANDOVER";
      case "PDD Pending":
        return "PDD_PENDING";
      case "PDD Submitted":
        return "PDD_SUBMITTED";
      case "Case Completed":
        return "COMPLETED";
      case "Case Cancellation":
        return "CASE_CANCELLATION";
      case "Case Cancelled":
        return "CANCEL";
      case "Total New Leads":
        return "NEW_LEAD";
      case "Web Enquiry":
        return "enquiry";
      case "Callback":
        return "callback";
      case "Manual":
        return "manual";
      default:
        return title.toUpperCase().replaceAll(' ', '_');
    }
  }

  void _onStageTap(PipelineStage stage) {
    unawaited(
      context.read<LeadsViewModel>().markCardSeen(
            card: _cardKeyForStage(stage.title),
            type: _loanTypeCodeForCategory(_activeCategory),
          ),
    );
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => LoanLeadsCardsScreen(
          initialType: _activeCategory,
          initialStage: stage.title,
        ),
      ),
    );
  }

  void _onIncomingTap(String incomingLabel) {
    unawaited(
      context.read<LeadsViewModel>().markCardSeen(
            card: _cardKeyForStage(incomingLabel),
            type: _loanTypeCodeForCategory(_activeCategory),
          ),
    );
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => LoanLeadsCardsScreen(
          initialType: _activeCategory,
          initialIncomingFilter: incomingLabel,
        ),
      ),
    );
  }

  Widget _buildCategoryChip(LoanCategoryFilter cat) {
    final isActive = _activeCategory == cat.label;
    return InkWell(
      onTap: () {
        setState(() => _activeCategory = cat.label);
        unawaited(
          context.read<LeadsViewModel>().fetchLeadsStats(
                type: _loanTypeCodeForCategory(cat.label),
              ),
        );
      },
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: isActive
              ? AppColors.heroNavyStart
              : (_isDarkMode
                  ? const Color(0xFF1E293B)
                  : AppColors.neutralBadgeBg),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isActive
                ? AppColors.heroNavyStart
                : (_isDarkMode
                    ? const Color(0xFF334155)
                    : AppColors.cardBorder),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              cat.label,
              style: GoogleFonts.poppins(
                fontSize: 12,
                fontWeight: isActive ? FontWeight.bold : FontWeight.w500,
                color: isActive
                    ? Colors.white
                    : (_isDarkMode
                        ? Colors.grey.shade300
                        : AppColors.neutralText),
              ),
            ),
            const SizedBox(width: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1.5),
              decoration: BoxDecoration(
                color: isActive
                    ? Colors.white.withValues(alpha: 0.2)
                    : (_isDarkMode
                        ? const Color(0xFF334155)
                        : AppColors.cardBorder),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                "${cat.count}",
                style: GoogleFonts.poppins(
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                  color: isActive
                      ? Colors.white
                      : (_isDarkMode ? Colors.white70 : AppColors.neutralMuted),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<LeadsViewModel>(
      builder: (context, vm, _) {
        final effectiveRole = RbacHelper.effectiveRoleName(context, listen: true);
        final isEffectiveSuperAdmin =
            RbacHelper.isEffectiveSuperAdmin(context, listen: true);

        bool canViewLoanCategory(String label) {
          if (isEffectiveSuperAdmin || label == "All") return true;
          switch (label) {
            case "Used Car - Sale Purchase":
              return RbacHelper.hasModuleAccess(context, "Sale Purchase Enquiries",
                  listen: true);
            case "New Car Loan":
              return RbacHelper.hasModuleAccess(context, "New Car Loan Enquiries",
                  listen: true);
            case "Bt Topup Loan":
              return RbacHelper.hasModuleAccess(context, "BT Topup Enquiries",
                  listen: true);
            case "Car Loan Refinance":
              return RbacHelper.hasModuleAccess(context, "Refinance Enquiries",
                  listen: true);
            case "Business Loan":
              return RbacHelper.hasModuleAccess(context, "Business Loan Enquiries",
                  listen: true);
            case "Home Loan":
              return RbacHelper.hasModuleAccess(context, "Home Loan Enquiries",
                  listen: true);
            case "Loan Against Property":
              return RbacHelper.hasModuleAccess(
                  context, "Loan Against Property Enquiries",
                  listen: true);
            case "Personal Loan":
              return RbacHelper.hasModuleAccess(context, "Personal Loan Enquiries",
                  listen: true);
            default:
              return true;
          }
        }

        final visibleCategoryLabels =
            _categoryLabels.where(canViewLoanCategory).toList();
        final filteredCategories = visibleCategoryLabels.length <= 1
            ? _categoryLabels
            : visibleCategoryLabels;

        final categories = filteredCategories.map((label) {
          final code = _loanTypeCodeForCategory(label) ?? 'all';
          final count = vm.statsTypeCounts.containsKey(code)
              ? (vm.statsTypeCounts[code] ?? 0)
              : (label == "All"
                  ? vm.leads.length
                  : vm.leads.where((l) => _categoryForLead(l) == label).length);
          return LoanCategoryFilter(label: label, count: count);
        }).toList();

        final isRtoAgent = effectiveRole.toLowerCase().contains('rto');
        final visibleStages = isRtoAgent
            ? _stages.where((stage) =>
                stage.title == "Disbursed" ||
                stage.title == "RTO Process (RTO Person)" ||
                stage.title == "RTO Done")
            : _stages;

        final activeData = _computeDashboardData(vm.leads, vm);
        final activeStages = visibleStages.map((stage) {
          final cardKey = _cardKeyForStage(stage.title);
          final altKey = cardKey == 'PAYMENT_REQUESTED'
              ? 'PAYMENT_CONFIRMATION'
              : cardKey;
          final statCard = vm.statsCards[cardKey] ?? vm.statsCards[altKey];
          final stageCount = statCard != null
              ? (statCard['total'] ?? 0)
              : (activeData.stageCounts[stage.title] ?? 0);
          final todayCount = statCard?['today'] ?? 0;
          final newCount = statCard?['new'] ?? 0;
          return PipelineStage(
            title: stage.title,
            count: stageCount,
            todayCount: todayCount,
            newBadge: newCount > 0 ? "+$newCount New" : null,
            icon: stage.icon,
            iconColor: stage.iconColor,
            iconBg: stage.iconBg,
          );
        }).toList();

        return Scaffold(
          backgroundColor:
              _isDarkMode ? const Color(0xFF0F172A) : AppColors.background,
          drawer: const CrmDrawer(),
          appBar: AppBar(
            backgroundColor:
                _isDarkMode ? const Color(0xFF1E293B) : Colors.white,
            elevation: 0.5,
            leading: CustomBackButton(isDarkMode: _isDarkMode),
            title: Text(
              "Loan Pipeline",
              style: GoogleFonts.poppins(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: _isDarkMode ? Colors.white : const Color(0xFF0F172A),
              ),
            ),
            actions: [
              const AdminProfileAvatar(),
              const SizedBox(width: 14),
            ],
          ),
          body: vm.isLoading && vm.leads.isEmpty
              ? const Center(
                  child: CircularProgressIndicator(color: AppColors.primary),
                )
              : vm.errorMessage != null && vm.leads.isEmpty
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.error_outline,
                              size: 44,
                              color: AppColors.paletteRed,
                            ),
                            const SizedBox(height: 12),
                            Text(
                              vm.errorMessage!,
                              textAlign: TextAlign.center,
                              style: GoogleFonts.poppins(
                                fontSize: 13,
                                color: _isDarkMode
                                    ? Colors.white70
                                    : const Color(0xFF334155),
                              ),
                            ),
                            const SizedBox(height: 14),
                            ElevatedButton.icon(
                              onPressed: vm.fetchLeads,
                              icon: const Icon(Icons.refresh, size: 16),
                              label: const Text("Retry"),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.heroNavyStart,
                                foregroundColor: Colors.white,
                              ),
                            ),
                          ],
                        ),
                      ),
                    )
                  : Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Fixed Top Section (Create Lead and Filters)
                            Container(
                              color: _isDarkMode
                                  ? const Color(0xFF0F172A)
                                  : AppColors.background,
                              padding: const EdgeInsets.only(
                                  left: 14, right: 14, top: 14, bottom: 8),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  // 1. Compact Header Row: "Filters" (Left) & "+ Create Lead" pill (Right)
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      InkWell(
                                        onTap: () {
                                          setState(() {
                                            _isFiltersExpanded =
                                                !_isFiltersExpanded;
                                          });
                                        },
                                        borderRadius: BorderRadius.circular(8),
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 10, vertical: 7),
                                          decoration: BoxDecoration(
                                            color: _isDarkMode
                                                ? const Color(0xFF1E293B)
                                                : Colors.white,
                                            borderRadius:
                                                BorderRadius.circular(9),
                                            border: Border.all(
                                              color: _isDarkMode
                                                  ? const Color(0xFF334155)
                                                  : const Color(0xFFE2E8F0),
                                            ),
                                          ),
                                          child: Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Icon(
                                                Icons.filter_alt_outlined,
                                                size: 15,
                                                color: _isDarkMode
                                                    ? Colors.grey.shade300
                                                    : const Color(0xFF475569),
                                              ),
                                              const SizedBox(width: 5),
                                              Text(
                                                "Filters",
                                                style: GoogleFonts.poppins(
                                                  fontSize: 12,
                                                  fontWeight: FontWeight.w600,
                                                  color: _isDarkMode
                                                      ? Colors.grey.shade300
                                                      : const Color(0xFF334155),
                                                ),
                                              ),
                                              const SizedBox(width: 2),
                                              AnimatedRotation(
                                                turns: _isFiltersExpanded
                                                    ? 0.5
                                                    : 0.0,
                                                duration: const Duration(
                                                    milliseconds: 350),
                                                curve: Curves.easeInOut,
                                                child: Icon(
                                                  Icons
                                                      .keyboard_arrow_down_rounded,
                                                  size: 17,
                                                  color: _isDarkMode
                                                      ? Colors.grey.shade400
                                                      : const Color(0xFF64748B),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                      if (RbacHelper.hasActionAccess(
                                          context, 'leads', 'create',
                                          listen: true))
                                        InkWell(
                                          onTap: () {
                                            Navigator.push(
                                              context,
                                              MaterialPageRoute(
                                                builder: (_) =>
                                                    const CreateLoanLeadScreen(),
                                              ),
                                            );
                                          },
                                          borderRadius:
                                              BorderRadius.circular(9),
                                          child: Container(
                                            padding: const EdgeInsets.symmetric(
                                                horizontal: 12, vertical: 7),
                                            decoration: BoxDecoration(
                                              color: const Color(0xFF003366),
                                              borderRadius:
                                                  BorderRadius.circular(9),
                                            ),
                                            child: Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                const Icon(
                                                  Icons.add,
                                                  size: 15,
                                                  color: Colors.white,
                                                ),
                                                const SizedBox(width: 4),
                                                Text(
                                                  "Create Lead",
                                                  style: GoogleFonts.poppins(
                                                    fontSize: 12,
                                                    fontWeight: FontWeight.w600,
                                                    color: Colors.white,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ),
                                    ],
                                  ),
                                  const SizedBox(height: 10),

                                  // 2. Category Chips (Animated Scrollable or Expanded Wrap)
                                  AnimatedSize(
                                    duration: const Duration(milliseconds: 420),
                                    curve: Curves.easeInOutCubic,
                                    alignment: Alignment.topLeft,
                                    child: AnimatedSwitcher(
                                      duration:
                                          const Duration(milliseconds: 350),
                                      switchInCurve: Curves.easeOutCubic,
                                      switchOutCurve: Curves.easeInCubic,
                                      layoutBuilder:
                                          (currentChild, previousChildren) {
                                        return Stack(
                                          alignment: Alignment.topLeft,
                                          children: <Widget>[
                                            ...previousChildren,
                                            if (currentChild != null)
                                              currentChild,
                                          ],
                                        );
                                      },
                                      child: !_isFiltersExpanded
                                          ? SingleChildScrollView(
                                              key: const ValueKey(
                                                  'collapsed_filters'),
                                              scrollDirection: Axis.horizontal,
                                              child: Row(
                                                children: categories.map((cat) {
                                                  return Padding(
                                                    padding:
                                                        const EdgeInsets.only(
                                                            right: 8),
                                                    child:
                                                        _buildCategoryChip(cat),
                                                  );
                                                }).toList(),
                                              ),
                                            )
                                          : Wrap(
                                              key: const ValueKey(
                                                  'expanded_filters'),
                                              spacing: 8,
                                              runSpacing: 8,
                                              children: categories.map((cat) {
                                                return _buildCategoryChip(cat);
                                              }).toList(),
                                            ),
                                    ),
                                  ),
                                  const SizedBox(height: 14),

                                  // 3. INCOMING LEADS Section Title
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(
                                        "INCOMING LEADS",
                                        style: GoogleFonts.poppins(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w700,
                                          color: _isDarkMode
                                              ? Colors.white70
                                              : AppColors.sectionHeading,
                                          letterSpacing: 0.7,
                                        ),
                                      ),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 8, vertical: 2),
                                        decoration: BoxDecoration(
                                          color: AppColors.heroNavyStart
                                              .withValues(
                                                  alpha:
                                                      _isDarkMode ? 0.35 : 0.1),
                                          borderRadius:
                                              BorderRadius.circular(10),
                                        ),
                                        child: Text(
                                          "${activeData.incomingTotal}",
                                          style: GoogleFonts.poppins(
                                            fontSize: 11,
                                            fontWeight: FontWeight.w700,
                                            color: _isDarkMode
                                                ? const Color(0xFF93C5FD)
                                                : AppColors.heroNavyStart,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 8),

                                  // Total New Leads Premium Hero Banner
                                  InkWell(
                                    onTap: () =>
                                        _onIncomingTap("Total New Leads"),
                                    borderRadius: BorderRadius.circular(14),
                                    child: Container(
                                      clipBehavior: Clip.antiAlias,
                                      decoration: BoxDecoration(
                                        gradient: const LinearGradient(
                                          colors: [
                                            AppColors.heroNavyStart,
                                            AppColors.heroNavyEnd,
                                          ],
                                          begin: Alignment.topLeft,
                                          end: Alignment.bottomRight,
                                        ),
                                        borderRadius: BorderRadius.circular(14),
                                        boxShadow: [
                                          BoxShadow(
                                            color: AppColors.heroNavyStart
                                                .withValues(alpha: 0.24),
                                            blurRadius: 14,
                                            offset: const Offset(0, 6),
                                          ),
                                        ],
                                      ),
                                      child: Stack(
                                        children: [
                                          Positioned(
                                            right: -24,
                                            top: -28,
                                            child: Container(
                                              width: 108,
                                              height: 108,
                                              decoration: BoxDecoration(
                                                shape: BoxShape.circle,
                                                color: Colors.white
                                                    .withValues(alpha: 0.06),
                                              ),
                                            ),
                                          ),
                                          Padding(
                                            padding: const EdgeInsets.symmetric(
                                                horizontal: 16, vertical: 13),
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Row(
                                                  mainAxisAlignment:
                                                      MainAxisAlignment
                                                          .spaceBetween,
                                                  children: [
                                                    Row(
                                                      children: [
                                                        Container(
                                                          width: 7,
                                                          height: 7,
                                                          decoration:
                                                              const BoxDecoration(
                                                            color: Color(
                                                                0xFF34D399),
                                                            shape:
                                                                BoxShape.circle,
                                                          ),
                                                        ),
                                                        const SizedBox(
                                                            width: 7),
                                                        Text(
                                                          "TOTAL NEW LEADS",
                                                          style: GoogleFonts
                                                              .poppins(
                                                            fontSize: 10.5,
                                                            fontWeight:
                                                                FontWeight.w700,
                                                            color: Colors.white
                                                                .withValues(
                                                                    alpha: 0.9),
                                                            letterSpacing: 0.7,
                                                          ),
                                                        ),
                                                      ],
                                                    ),
                                                    Container(
                                                      padding: const EdgeInsets
                                                          .symmetric(
                                                          horizontal: 9,
                                                          vertical: 2.5),
                                                      decoration: BoxDecoration(
                                                        color: activeData
                                                                    .incomingNew >
                                                                0
                                                            ? const Color(
                                                                    0xFF10B981)
                                                                .withValues(
                                                                    alpha: 0.25)
                                                            : Colors.white
                                                                .withValues(
                                                                    alpha:
                                                                        0.16),
                                                        borderRadius:
                                                            BorderRadius
                                                                .circular(20),
                                                        border: Border.all(
                                                          color: Colors.white
                                                              .withValues(
                                                                  alpha: 0.22),
                                                        ),
                                                      ),
                                                      child: Text(
                                                        activeData.incomingNew >
                                                                0
                                                            ? "+${activeData.incomingNew} New"
                                                            : "0 New",
                                                        style:
                                                            GoogleFonts.poppins(
                                                          fontSize: 10,
                                                          fontWeight:
                                                              FontWeight.w700,
                                                          color: Colors.white,
                                                        ),
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                                const SizedBox(height: 8),
                                                Row(
                                                  crossAxisAlignment:
                                                      CrossAxisAlignment.end,
                                                  mainAxisAlignment:
                                                      MainAxisAlignment
                                                          .spaceBetween,
                                                  children: [
                                                    Text(
                                                      "${activeData.incomingTotal}",
                                                      style:
                                                          GoogleFonts.poppins(
                                                        fontSize: 30,
                                                        fontWeight:
                                                            FontWeight.w700,
                                                        color: Colors.white,
                                                        height: 1.0,
                                                      ),
                                                    ),
                                                    Container(
                                                      padding: const EdgeInsets
                                                          .symmetric(
                                                          horizontal: 10,
                                                          vertical: 4),
                                                      decoration: BoxDecoration(
                                                        color: Colors.white
                                                            .withValues(
                                                                alpha: 0.14),
                                                        borderRadius:
                                                            BorderRadius
                                                                .circular(8),
                                                      ),
                                                      child: Text(
                                                        "Today  •  ${activeData.incomingToday}",
                                                        style:
                                                            GoogleFonts.poppins(
                                                          fontSize: 11,
                                                          fontWeight:
                                                              FontWeight.w600,
                                                          color: Colors.white
                                                              .withValues(
                                                                  alpha: 0.95),
                                                        ),
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ],
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),

                            // Scrollable Content Below
                            Expanded(
                              child: RefreshIndicator(
                                color: AppColors.primary,
                                onRefresh: () =>
                                    vm.fetchLeads(forceRefresh: true),
                                child: SingleChildScrollView(
                                  physics:
                                      const AlwaysScrollableScrollPhysics(),
                                  padding: const EdgeInsets.only(
                                      left: 14, right: 14, top: 4, bottom: 20),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      // 3 Incoming Sub-Cards Row: WEB ENQUIRY, CALLBACK, MANUAL
                                      Row(
                                        children: [
                                          Expanded(
                                            child: _buildIncomingSubCard(
                                              title: "WEB ENQUIRY",
                                              titleColor: _isDarkMode
                                                  ? Colors.grey.shade300
                                                  : AppColors.sectionHeading,
                                              count: activeData.webEnquiry,
                                              pillText: activeData
                                                          .webEnquiryNew >
                                                      0
                                                  ? "+${activeData.webEnquiryNew} New"
                                                  : "0 New",
                                              todayCount:
                                                  activeData.webEnquiryToday,
                                              newCount:
                                                  activeData.webEnquiryNew,
                                              newColor: AppColors.paletteGreen,
                                              onTap: () =>
                                                  _onIncomingTap("Web Enquiry"),
                                            ),
                                          ),
                                          const SizedBox(width: 8),
                                          Expanded(
                                            child: _buildIncomingSubCard(
                                              title: "CALLBACK",
                                              titleColor: _isDarkMode
                                                  ? Colors.grey.shade300
                                                  : AppColors.sectionHeading,
                                              count: activeData.callback,
                                              pillText: activeData.callbackNew >
                                                      0
                                                  ? "+${activeData.callbackNew} New"
                                                  : "0 New",
                                              todayCount:
                                                  activeData.callbackToday,
                                              newCount: activeData.callbackNew,
                                              newColor: AppColors.paletteOrange,
                                              onTap: () =>
                                                  _onIncomingTap("Callback"),
                                            ),
                                          ),
                                          const SizedBox(width: 8),
                                          Expanded(
                                            child: _buildIncomingSubCard(
                                              title: "MANUAL",
                                              titleColor: _isDarkMode
                                                  ? Colors.grey.shade300
                                                  : AppColors.sectionHeading,
                                              count: activeData.manual,
                                              pillText: activeData.manualNew > 0
                                                  ? "+${activeData.manualNew} New"
                                                  : "0 New",
                                              todayCount:
                                                  activeData.manualToday,
                                              newCount: activeData.manualNew,
                                              newColor: AppColors.paletteBlue,
                                              onTap: () =>
                                                  _onIncomingTap("Manual"),
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 20),

                                      // 4. PROCESSING PIPELINE Section
                                      Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.spaceBetween,
                                        children: [
                                          Text(
                                            "PROCESSING PIPELINE",
                                            style: GoogleFonts.poppins(
                                              fontSize: 11,
                                              fontWeight: FontWeight.w700,
                                              color: _isDarkMode
                                                  ? Colors.white70
                                                  : AppColors.sectionHeading,
                                              letterSpacing: 0.7,
                                            ),
                                          ),
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                                horizontal: 8, vertical: 2),
                                            decoration: BoxDecoration(
                                              color: _isDarkMode
                                                  ? const Color(0xFF1E293B)
                                                  : const Color(0xFFE2E8F0),
                                              borderRadius:
                                                  BorderRadius.circular(10),
                                            ),
                                            child: Text(
                                              "${activeData.pipelineTotal}",
                                              style: GoogleFonts.poppins(
                                                fontSize: 11,
                                                fontWeight: FontWeight.w700,
                                                color: _isDarkMode
                                                    ? Colors.white70
                                                    : const Color(0xFF334155),
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 10),

                                      // 2-Column Grid of Pipeline Stages
                                      ListView.builder(
                                        shrinkWrap: true,
                                        physics:
                                            const NeverScrollableScrollPhysics(),
                                        itemCount:
                                            (activeStages.length / 2).ceil(),
                                        itemBuilder: (ctx, rowIndex) {
                                          final leftIndex = rowIndex * 2;
                                          final rightIndex = leftIndex + 1;

                                          final leftStage =
                                              activeStages[leftIndex];
                                          final rightStage =
                                              rightIndex < activeStages.length
                                                  ? activeStages[rightIndex]
                                                  : null;

                                          return Padding(
                                            padding: const EdgeInsets.only(
                                                bottom: 8),
                                            child: Row(
                                              children: [
                                                Expanded(
                                                    child: _buildStageCard(
                                                        leftStage)),
                                                const SizedBox(width: 8),
                                                Expanded(
                                                  child: rightStage != null
                                                      ? _buildStageCard(
                                                          rightStage)
                                                      : const SizedBox(),
                                                ),
                                              ],
                                            ),
                                          );
                                        },
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
        );
      },
    );
  }

  // Incoming Leads 3 Small Cards Widget (Clean, No Duplicate New Badge)
  Widget _buildIncomingSubCard({
    required String title,
    required Color titleColor,
    required int count,
    required String pillText,
    required int todayCount,
    required int newCount,
    required Color newColor,
    VoidCallback? onTap,
  }) {
    final hasNew = newCount > 0;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.all(11),
        decoration: BoxDecoration(
          color: _isDarkMode ? const Color(0xFF1E293B) : Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: hasNew
                ? newColor.withValues(alpha: 0.35)
                : (_isDarkMode ? const Color(0xFF334155) : AppColors.cardBorder),
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: _isDarkMode ? 0.2 : 0.03),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: GoogleFonts.poppins(
                fontSize: 9.5,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.4,
                color: titleColor,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 6),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Text(
                  "$count",
                  style: GoogleFonts.poppins(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    color: count > 0
                        ? newColor
                        : (_isDarkMode
                            ? Colors.grey.shade500
                            : const Color(0xFF94A3B8)),
                  ),
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: hasNew
                        ? newColor.withValues(alpha: _isDarkMode ? 0.22 : 0.12)
                        : (_isDarkMode
                            ? const Color(0xFF0F172A)
                            : const Color(0xFFF1F5F9)),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    pillText,
                    style: GoogleFonts.poppins(
                      fontSize: 8.5,
                      fontWeight: FontWeight.w700,
                      color: hasNew
                          ? newColor
                          : (_isDarkMode
                              ? Colors.grey.shade400
                              : const Color(0xFF64748B)),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Divider(
              height: 1,
              thickness: 1,
              color: _isDarkMode
                  ? const Color(0xFF334155)
                  : const Color(0xFFF1F5F9),
            ),
            const SizedBox(height: 6),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  "Today",
                  style: GoogleFonts.poppins(
                    fontSize: 9.5,
                    fontWeight: FontWeight.w500,
                    color: _isDarkMode
                        ? Colors.grey.shade400
                        : const Color(0xFF64748B),
                  ),
                ),
                Text(
                  "$todayCount",
                  style: GoogleFonts.poppins(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: todayCount > 0
                        ? newColor
                        : (_isDarkMode
                            ? Colors.grey.shade400
                            : const Color(0xFF64748B)),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // Processing Pipeline Stage Card (2-Column Executive Grid Item)
  Widget _buildStageCard(PipelineStage stage) {
    final hasCount = stage.count > 0;
    return InkWell(
      onTap: () => _onStageTap(stage),
      borderRadius: BorderRadius.circular(13),
      child: Container(
        padding: const EdgeInsets.all(11),
        decoration: BoxDecoration(
          color: _isDarkMode ? const Color(0xFF1E293B) : Colors.white,
          borderRadius: BorderRadius.circular(13),
          border: Border.all(
            color: stage.newBadge != null
                ? stage.iconColor.withValues(alpha: 0.35)
                : (_isDarkMode
                    ? const Color(0xFF334155)
                    : AppColors.cardBorder),
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: _isDarkMode ? 0.2 : 0.03),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Container(
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(
                    color: stage.iconColor
                        .withValues(alpha: _isDarkMode ? 0.2 : 0.11),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  alignment: Alignment.center,
                  child: Icon(
                    stage.icon,
                    size: 15,
                    color: stage.iconColor,
                  ),
                ),
                Text(
                  "${stage.count}",
                  style: GoogleFonts.poppins(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: hasCount
                        ? stage.iconColor
                        : (_isDarkMode
                            ? Colors.grey.shade600
                            : const Color(0xFF94A3B8)),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            SizedBox(
              height: 30,
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  stage.title,
                  style: GoogleFonts.poppins(
                    fontSize: 11,
                    height: 1.25,
                    fontWeight: FontWeight.w600,
                    color: _isDarkMode ? Colors.white : const Color(0xFF0F172A),
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ),
            const SizedBox(height: 6),
            Divider(
              height: 1,
              thickness: 1,
              color: _isDarkMode
                  ? const Color(0xFF334155)
                  : const Color(0xFFF1F5F9),
            ),
            const SizedBox(height: 6),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  "Today: ${stage.todayCount}",
                  style: GoogleFonts.poppins(
                    fontSize: 9.5,
                    fontWeight: stage.todayCount > 0
                        ? FontWeight.w600
                        : FontWeight.w400,
                    color: stage.todayCount > 0
                        ? stage.iconColor
                        : (_isDarkMode
                            ? Colors.grey.shade400
                            : const Color(0xFF64748B)),
                  ),
                ),
                if (stage.newBadge != null)
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 6, vertical: 1.5),
                    decoration: BoxDecoration(
                      color: stage.iconColor
                          .withValues(alpha: _isDarkMode ? 0.22 : 0.12),
                      borderRadius: BorderRadius.circular(5),
                    ),
                    child: Text(
                      stage.newBadge!,
                      style: GoogleFonts.poppins(
                        fontSize: 8.5,
                        fontWeight: FontWeight.w700,
                        color: stage.iconColor,
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
