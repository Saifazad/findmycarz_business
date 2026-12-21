import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../../core/utils/rbac_helper.dart';
import '../../models/admin_dashboard_model.dart';
import '../../models/administrator_model.dart';
import '../../models/crm_lead_model.dart';
import '../../viewmodels/admin_dashboard_viewmodel.dart';
import '../../viewmodels/administrators_viewmodel.dart';
import '../../viewmodels/auth_viewmodel.dart';
import '../../viewmodels/leads_viewmodel.dart';
import '../../viewmodels/theme_viewmodel.dart';
import '../widgets/crm_drawer.dart';
import '../widgets/admin_profile_avatar.dart';
import '../leads/leads_list_screen.dart';
import '../leads/edit_loan_lead_screen.dart';
import '../leads/lead_documents_screen.dart';
import '../leads/lead_timeline_screen.dart';
import '../cars/cars_screen.dart';
import '../cars/owner_listed_cars_screen.dart';
import '../profile/admin_profile_screen.dart';
import '../auth/login_screen.dart';

class AdministratorDashboardScreen extends StatefulWidget {
  final bool isImpersonating;
  final AdministratorItem? impersonatedAdmin;

  const AdministratorDashboardScreen({
    super.key,
    this.isImpersonating = false,
    this.impersonatedAdmin,
  });

  @override
  State<AdministratorDashboardScreen> createState() =>
      _AdministratorDashboardScreenState();
}

class _AdministratorDashboardScreenState
    extends State<AdministratorDashboardScreen> {
  bool get _isDarkMode => context.read<ThemeViewModel>().isDarkMode;
  bool _isInitialDashboardLoad = true;
  bool _isLoadingDashboardLeads = false;
  bool _leadsInitialized = false;
  bool _isApplyingFilter = false;
  bool _isFiltersExpanded = false;
  String _selectedDepartmentView = 'All Overview';
  final Set<String> _expandedLeadKeys = {};

  // Pending dashboard filter inputs
  String? _selectedLeadStatus;
  String? _selectedPddDays;
  String? _selectedDealerId;
  String? _selectedZsmId;
  String? _selectedRsmId;
  String? _selectedAsmId;
  String? _selectedSmId;
  String? _selectedAgentId;
  String? _selectedAgentRole;
  DateTime? _fromDate;
  DateTime? _toDate;

  // Applied dashboard filter values
  String? _appliedLeadStatus;
  String? _appliedPddDays;
  String? _appliedDealerId;
  String? _appliedZsmId;
  String? _appliedRsmId;
  String? _appliedAsmId;
  String? _appliedSmId;
  String? _appliedAgentId;
  String? _appliedAgentRole;
  DateTime? _appliedFromDate;
  DateTime? _appliedToDate;

  @override
  void initState() {
    super.initState();
    final dashVM = context.read<AdminDashboardViewModel>();
    final adminVM = context.read<AdministratorsViewModel>();
    final isImpersonating = widget.isImpersonating || adminVM.isImpersonating;
    if (dashVM.hasData && (!isImpersonating || !adminVM.isImpersonatingLoading)) {
      _isInitialDashboardLoad = false;
    }

    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final staff = widget.impersonatedAdmin ?? adminVM.impersonatedAdmin;
      if (staff != null && adminVM.impersonatedAdminModularAccess == null) {
        await adminVM.autoLogin(staff);
        if (!mounted) return;
      }
      await _refreshDashboardData();
    });
  }

  bool _needsLeadEnrichment(List<CrmLeadModel> recentLeads) {
    if (recentLeads.isEmpty) return false;
    for (final l in recentLeads) {
      if (l.phone.isNotEmpty || l.assignedTo != null) return false;
    }
    return true;
  }

  Future<void> _refreshDashboardData({bool forceRefresh = false}) async {
    final dashVM = context.read<AdminDashboardViewModel>();
    final leadsVM = context.read<LeadsViewModel>();
    await dashVM.fetchDashboardStats(forceRefresh: forceRefresh);
    if (!mounted) return;
    if (_isInitialDashboardLoad) {
      setState(() {
        _isInitialDashboardLoad = false;
      });
    }

    if (dashVM.data.recentLeads.isNotEmpty) {
      setState(() {
        _leadsInitialized = true;
        _isLoadingDashboardLeads = false;
      });
      // Enrich slim dashboard leads in the background when /dashboard omits detail fields.
      if (_needsLeadEnrichment(dashVM.data.recentLeads)) {
        await leadsVM.fetchLeads();
      }
      return;
    }

    int dashboardLeadCount = dashVM.data.totalLeads;
    if (dashboardLeadCount <= 0 && dashVM.data.cards.isNotEmpty) {
      for (final card in dashVM.data.cards) {
        final k = card.key.toLowerCase();
        if (k == 'total_leads' || k == 'total_rto_leads') {
          dashboardLeadCount = int.tryParse(card.value.trim()) ?? 0;
          break;
        }
      }
    }

    if (dashboardLeadCount <= 0) {
      setState(() {
        _leadsInitialized = false;
        _isLoadingDashboardLeads = false;
      });
      return;
    }

    setState(() {
      _isLoadingDashboardLeads = true;
    });
    await leadsVM.fetchLeads();
    if (!mounted) return;
    setState(() {
      _isLoadingDashboardLeads = false;
      _leadsInitialized = true;
    });
  }

  void _navigateToLeads(String initialType) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => LeadsListScreen(initialType: initialType),
      ),
    );
  }

  bool get _hasActiveFilters =>
      (_appliedLeadStatus != null && _appliedLeadStatus!.isNotEmpty) ||
      (_appliedPddDays != null && _appliedPddDays!.isNotEmpty) ||
      (_appliedDealerId != null && _appliedDealerId!.isNotEmpty) ||
      (_appliedZsmId != null && _appliedZsmId!.isNotEmpty) ||
      (_appliedRsmId != null && _appliedRsmId!.isNotEmpty) ||
      (_appliedAsmId != null && _appliedAsmId!.isNotEmpty) ||
      (_appliedSmId != null && _appliedSmId!.isNotEmpty) ||
      (_appliedAgentId != null && _appliedAgentId!.isNotEmpty) ||
      (_appliedAgentRole != null && _appliedAgentRole!.isNotEmpty) ||
      _appliedFromDate != null ||
      _appliedToDate != null;

  Widget _buildDashboardDatePickerTheme(BuildContext ctx, Widget? child) {
    final isDark = _isDarkMode;
    final bg = isDark ? const Color(0xFF1E293B) : Colors.white;
    final headerBg =
        isDark ? const Color(0xFF0F2744) : const Color(0xFF003366);
    final primaryAccent = const Color(0xFF0284C7);
    final textPrimary = isDark ? Colors.white : const Color(0xFF0F172A);
    final textMuted = isDark ? Colors.white60 : const Color(0xFF64748B);
    final dividerClr =
        isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0);

    return Theme(
      data: ThemeData(
        useMaterial3: true,
        brightness: isDark ? Brightness.dark : Brightness.light,
        colorScheme: isDark
            ? ColorScheme.dark(
                primary: primaryAccent,
                onPrimary: Colors.white,
                surface: bg,
                onSurface: Colors.white,
              )
            : ColorScheme.light(
                primary: primaryAccent,
                onPrimary: Colors.white,
                surface: bg,
                onSurface: textPrimary,
              ),
        datePickerTheme: DatePickerThemeData(
          backgroundColor: bg,
          surfaceTintColor: Colors.transparent,
          elevation: 10,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: BorderSide(color: dividerClr),
          ),
          headerBackgroundColor: headerBg,
          headerForegroundColor: Colors.white,
          headerHelpStyle: GoogleFonts.poppins(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: Colors.white70,
            letterSpacing: 0.4,
          ),
          headerHeadlineStyle: GoogleFonts.poppins(
            fontSize: 22,
            fontWeight: FontWeight.w700,
            color: Colors.white,
          ),
          dividerColor: dividerClr,
          weekdayStyle: GoogleFonts.poppins(
            fontSize: 11.5,
            fontWeight: FontWeight.w600,
            color: textMuted,
          ),
          dayStyle: GoogleFonts.poppins(
            fontSize: 12.5,
            fontWeight: FontWeight.w500,
          ),
          yearStyle: GoogleFonts.poppins(
            fontSize: 13,
            fontWeight: FontWeight.w600,
          ),
          dayForegroundColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.selected)) return Colors.white;
            if (states.contains(WidgetState.disabled)) {
              return textMuted.withValues(alpha: 0.45);
            }
            return textPrimary;
          }),
          dayBackgroundColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.selected)) return primaryAccent;
            return null;
          }),
          todayBorder: const BorderSide(color: Color(0xFF10B981), width: 1.4),
          todayForegroundColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.selected)) return Colors.white;
            return const Color(0xFF10B981);
          }),
          cancelButtonStyle: TextButton.styleFrom(
            foregroundColor: textMuted,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            textStyle: GoogleFonts.poppins(
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
          ),
          confirmButtonStyle: ElevatedButton.styleFrom(
            backgroundColor: primaryAccent,
            foregroundColor: Colors.white,
            elevation: 0,
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
            textStyle: GoogleFonts.poppins(
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
          ),
        ),
      ),
      child: MediaQuery(
        data: MediaQuery.of(ctx).copyWith(
          textScaler: const TextScaler.linear(0.92),
        ),
        child: Padding(
          padding: const EdgeInsets.only(top: 96),
          child: child!,
        ),
      ),
    );
  }

  Future<void> _pickDashboardFilterDate({required bool isFrom}) async {
    final initial = isFrom
        ? (_fromDate ?? _toDate ?? DateTime.now())
        : (_toDate ?? _fromDate ?? DateTime.now());
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
      helpText: isFrom ? 'Select From Date' : 'Select To Date',
      cancelText: 'Cancel',
      confirmText: 'Apply',
      initialEntryMode: DatePickerEntryMode.calendarOnly,
      builder: _buildDashboardDatePickerTheme,
    );
    if (picked == null || !mounted) return;
    setState(() {
      if (isFrom) {
        _fromDate = picked;
        if (_toDate != null && picked.isAfter(_toDate!)) {
          _toDate = picked;
        }
      } else {
        _toDate = picked;
        if (_fromDate != null && picked.isBefore(_fromDate!)) {
          _fromDate = picked;
        }
      }
    });
  }

  Future<void> _applyDashboardFilter() async {
    if (_isApplyingFilter) return;
    final dashVM = context.read<AdminDashboardViewModel>();
    final leadsVM = context.read<LeadsViewModel>();
    final dateFmt = DateFormat('yyyy-MM-dd');

    String? cleanOpt(String? v) => (v == null || v.isEmpty) ? null : v;

    setState(() {
      _appliedLeadStatus = cleanOpt(_selectedLeadStatus);
      _appliedPddDays = cleanOpt(_selectedPddDays);
      _appliedDealerId = cleanOpt(_selectedDealerId);
      _appliedZsmId = cleanOpt(_selectedZsmId);
      _appliedRsmId = cleanOpt(_selectedRsmId);
      _appliedAsmId = cleanOpt(_selectedAsmId);
      _appliedSmId = cleanOpt(_selectedSmId);
      _appliedAgentId = cleanOpt(_selectedAgentId);
      _appliedAgentRole = cleanOpt(_selectedAgentRole);
      _appliedFromDate = _fromDate;
      _appliedToDate = _toDate;
      _isApplyingFilter = true;
    });

    await dashVM.applyFilters(
      leadStatus: _appliedLeadStatus,
      pddDays: _appliedPddDays,
      dealerId: _appliedDealerId,
      zsmId: _appliedZsmId,
      rsmId: _appliedRsmId,
      asmId: _appliedAsmId,
      smId: _appliedSmId,
      agentId: _appliedAgentId,
      agentRole: _appliedAgentRole,
      fromDate:
          _appliedFromDate != null ? dateFmt.format(_appliedFromDate!) : null,
      toDate: _appliedToDate != null ? dateFmt.format(_appliedToDate!) : null,
    );
    if (!mounted) return;

    if ((dashVM.data.recentLeads.isEmpty ||
            _needsLeadEnrichment(dashVM.data.recentLeads)) &&
        leadsVM.leads.isEmpty) {
      await leadsVM.fetchLeads();
      if (!mounted) return;
      _leadsInitialized = true;
    }

    setState(() {
      _isApplyingFilter = false;
    });
  }

  Future<void> _resetDashboardFilter() async {
    if (_isApplyingFilter) return;
    final dashVM = context.read<AdminDashboardViewModel>();
    setState(() {
      _selectedLeadStatus = null;
      _selectedPddDays = null;
      _selectedDealerId = null;
      _selectedZsmId = null;
      _selectedRsmId = null;
      _selectedAsmId = null;
      _selectedSmId = null;
      _selectedAgentId = null;
      _selectedAgentRole = null;
      _fromDate = null;
      _toDate = null;
      _appliedLeadStatus = null;
      _appliedPddDays = null;
      _appliedDealerId = null;
      _appliedZsmId = null;
      _appliedRsmId = null;
      _appliedAsmId = null;
      _appliedSmId = null;
      _appliedAgentId = null;
      _appliedAgentRole = null;
      _appliedFromDate = null;
      _appliedToDate = null;
      _isApplyingFilter = true;
    });
    await dashVM.resetFilters();
    if (!mounted) return;
    setState(() {
      _isApplyingFilter = false;
    });
  }

  DateTime? _parseLeadDate(String? raw) {
    if (raw == null) return null;
    final cleaned = raw.trim();
    if (cleaned.isEmpty || cleaned.toLowerCase() == 'null') return null;

    final iso = DateTime.tryParse(cleaned);
    if (iso != null) return iso.toLocal();

    const formats = [
      'dd MMM yyyy, hh:mm a',
      'dd MMM yyyy',
      'dd-MM-yyyy',
      'yyyy-MM-dd HH:mm:ss',
      'yyyy-MM-dd',
    ];
    for (final pattern in formats) {
      try {
        return DateFormat(pattern).parse(cleaned);
      } catch (_) {}
    }
    return null;
  }

  bool _matchesAppliedFilters(CrmLeadModel lead) {
    if (!_hasActiveFilters) return true;

    if (_appliedLeadStatus != null && _appliedLeadStatus!.isNotEmpty) {
      final target = _appliedLeadStatus!.toUpperCase();
      final rs = lead.rawStatus.trim().toUpperCase();
      final normStatus =
          lead.status.trim().toUpperCase().replaceAll(' ', '_');
      if (rs != target && normStatus != target) {
        return false;
      }
    }

    if (_appliedFromDate != null || _appliedToDate != null) {
      final leadDate = _parseLeadDate(lead.createdAt);
      if (leadDate == null) return false;
      if (_appliedFromDate != null) {
        final start = DateTime(
          _appliedFromDate!.year,
          _appliedFromDate!.month,
          _appliedFromDate!.day,
        );
        if (leadDate.isBefore(start)) return false;
      }
      if (_appliedToDate != null) {
        final end = DateTime(
          _appliedToDate!.year,
          _appliedToDate!.month,
          _appliedToDate!.day,
          23,
          59,
          59,
        );
        if (leadDate.isAfter(end)) return false;
      }
    }

    if (_appliedPddDays != null && _appliedPddDays!.isNotEmpty) {
      final rs = lead.rawStatus.trim().toUpperCase();
      final s = lead.status.trim().toLowerCase();
      if (rs != 'PDD_PENDING' && !s.contains('pdd pending')) {
        return false;
      }
      final refDate = _parseLeadDate(lead.disbursedDate) ??
          _parseLeadDate(lead.updatedAt) ??
          _parseLeadDate(lead.createdAt);
      if (refDate != null) {
        final days = DateTime.now().difference(refDate).inDays;
        final bucket = _appliedPddDays!.trim();
        final rangeMatch = RegExp(r'^(\d+)\s*-\s*(\d+)$').firstMatch(bucket);
        final plusMatch = RegExp(r'^(\d+)\+$').firstMatch(bucket);
        if (rangeMatch != null) {
          final minDays = int.parse(rangeMatch.group(1)!);
          final maxDays = int.parse(rangeMatch.group(2)!);
          if (days < minDays || days > maxDays) return false;
        } else if (plusMatch != null) {
          final minDays = int.parse(plusMatch.group(1)!);
          if (days < minDays) return false;
        }
      }
    }

    return true;
  }

  Widget _buildFilterFieldLabel({
    required IconData icon,
    required Color iconColor,
    required String label,
  }) {
    return Row(
      children: [
        Icon(icon, size: 13, color: iconColor),
        const SizedBox(width: 5),
        Flexible(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.poppins(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: _isDarkMode ? Colors.white70 : const Color(0xFF475569),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildDashboardFilterCard(AdminDashboardViewModel dashVM) {
    final borderColor =
        _isDarkMode ? const Color(0xFF334155) : const Color(0xFFCBD5E1);
    final fieldBg =
        _isDarkMode ? const Color(0xFF0F172A) : const Color(0xFFFFFFFF);
    final textColor = _isDarkMode ? Colors.white : const Color(0xFF0F172A);
    final hintColor =
        _isDarkMode ? Colors.white54 : const Color(0xFF64748B);

    List<Map<String, String>> buildItems(
      String allLabel,
      Map<String, String> options,
    ) =>
        [
          {'value': '', 'label': allLabel},
          for (final entry in options.entries)
            {'value': entry.key, 'label': entry.value},
        ];

    Widget buildDropdown({
      required String value,
      required List<Map<String, String>> items,
      required ValueChanged<String?> onChanged,
    }) {
      final safeValue = items.any((opt) => opt['value'] == value) ? value : '';
      final selectedOption = items.firstWhere(
        (opt) => opt['value'] == safeValue,
        orElse: () => items.first,
      );
      final menuBg = _isDarkMode ? const Color(0xFF1E293B) : Colors.white;
      final selectedBg = _isDarkMode
          ? const Color(0xFF0284C7).withValues(alpha: 0.18)
          : const Color(0xFFE0F2FE);

      return LayoutBuilder(
        builder: (ctx, boxConstraints) {
          return PopupMenuButton<String>(
            initialValue: safeValue,
            position: PopupMenuPosition.under,
            offset: const Offset(0, 4),
            color: menuBg,
            surfaceTintColor: Colors.transparent,
            elevation: 6,
            constraints: BoxConstraints(
              minWidth: boxConstraints.maxWidth,
              maxWidth: boxConstraints.maxWidth + 28,
              maxHeight: 260,
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
              side: BorderSide(color: borderColor),
            ),
            onSelected: onChanged,
            itemBuilder: (_) {
              return items.map((opt) {
                final optVal = opt['value'] ?? '';
                final isSelected = optVal == safeValue;
                return PopupMenuItem<String>(
                  value: optVal,
                  height: 36,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
                  child: Container(
                    width: double.infinity,
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                    decoration: BoxDecoration(
                      color: isSelected ? selectedBg : Colors.transparent,
                      borderRadius: BorderRadius.circular(7),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            opt['label'] ?? '',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.poppins(
                              fontSize: 11.5,
                              fontWeight: isSelected
                                  ? FontWeight.w600
                                  : FontWeight.w500,
                              color: isSelected
                                  ? (_isDarkMode
                                      ? const Color(0xFF38BDF8)
                                      : const Color(0xFF0284C7))
                                  : textColor,
                            ),
                          ),
                        ),
                        if (isSelected) ...[
                          const SizedBox(width: 6),
                          Icon(
                            Icons.check_rounded,
                            size: 14,
                            color: _isDarkMode
                                ? const Color(0xFF38BDF8)
                                : const Color(0xFF0284C7),
                          ),
                        ],
                      ],
                    ),
                  ),
                );
              }).toList();
            },
            child: Container(
              height: 38,
              padding: const EdgeInsets.symmetric(horizontal: 10),
              decoration: BoxDecoration(
                color: fieldBg,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: borderColor),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      selectedOption['label'] ?? '',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.poppins(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w500,
                        color: textColor,
                      ),
                    ),
                  ),
                  Icon(
                    Icons.keyboard_arrow_down_rounded,
                    size: 18,
                    color: hintColor,
                  ),
                ],
              ),
            ),
          );
        },
      );
    }

    Widget buildDateBox({
      required DateTime? date,
      required VoidCallback onTap,
    }) {
      final formatted =
          date != null ? DateFormat('dd-MM-yyyy').format(date) : 'dd-mm-yyyy';
      return InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Container(
          height: 38,
          padding: const EdgeInsets.symmetric(horizontal: 10),
          decoration: BoxDecoration(
            color: fieldBg,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: borderColor),
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  formatted,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.poppins(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w500,
                    color: date != null ? textColor : hintColor,
                  ),
                ),
              ),
              Icon(
                Icons.calendar_today_outlined,
                size: 14,
                color: hintColor,
              ),
            ],
          ),
        ),
      );
    }

    Widget buildDropdownField({
      required IconData icon,
      required Color iconColor,
      required String label,
      required String allLabel,
      required String? selectedValue,
      required Map<String, String> options,
      required ValueChanged<String?> onSelected,
    }) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildFilterFieldLabel(
            icon: icon,
            iconColor: iconColor,
            label: label,
          ),
          const SizedBox(height: 5),
          buildDropdown(
            value: selectedValue ?? '',
            items: buildItems(allLabel, options),
            onChanged: (val) {
              setState(() {
                onSelected((val == null || val.isEmpty) ? null : val);
              });
            },
          ),
        ],
      );
    }

    Widget buildDateField({
      required String label,
      required DateTime? date,
      required VoidCallback onTap,
    }) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildFilterFieldLabel(
            icon: Icons.date_range_outlined,
            iconColor: const Color(0xFF10B981),
            label: label,
          ),
          const SizedBox(height: 5),
          buildDateBox(date: date, onTap: onTap),
        ],
      );
    }

    final List<Widget> filterFields = [
      if (dashVM.leadStatusOptions.isNotEmpty)
        buildDropdownField(
          icon: Icons.sell_outlined,
          iconColor: const Color(0xFF10B981),
          label: 'Lead Status',
          allLabel: 'All Statuses',
          selectedValue: _selectedLeadStatus,
          options: dashVM.leadStatusOptions,
          onSelected: (v) => _selectedLeadStatus = v,
        ),
      if (dashVM.pddDaysOptions.isNotEmpty)
        buildDropdownField(
          icon: Icons.hourglass_empty_rounded,
          iconColor: const Color(0xFFF59E0B),
          label: 'PDD Pending',
          allLabel: 'All PDD Days',
          selectedValue: _selectedPddDays,
          options: dashVM.pddDaysOptions,
          onSelected: (v) => _selectedPddDays = v,
        ),
      if (dashVM.zsmOptions.isNotEmpty)
        buildDropdownField(
          icon: Icons.account_tree_outlined,
          iconColor: const Color(0xFF0284C7),
          label: 'ZSM',
          allLabel: 'All ZSM',
          selectedValue: _selectedZsmId,
          options: dashVM.zsmOptions,
          onSelected: (v) => _selectedZsmId = v,
        ),
      if (dashVM.rsmOptions.isNotEmpty)
        buildDropdownField(
          icon: Icons.account_tree_outlined,
          iconColor: const Color(0xFF0284C7),
          label: 'RSM',
          allLabel: 'All RSM',
          selectedValue: _selectedRsmId,
          options: dashVM.rsmOptions,
          onSelected: (v) => _selectedRsmId = v,
        ),
      if (dashVM.asmOptions.isNotEmpty)
        buildDropdownField(
          icon: Icons.supervisor_account_outlined,
          iconColor: const Color(0xFF0284C7),
          label: 'ASM',
          allLabel: 'All ASM',
          selectedValue: _selectedAsmId,
          options: dashVM.asmOptions,
          onSelected: (v) => _selectedAsmId = v,
        ),
      if (dashVM.smOptions.isNotEmpty)
        buildDropdownField(
          icon: Icons.person_outline_rounded,
          iconColor: const Color(0xFF0284C7),
          label: 'SM',
          allLabel: 'All SM',
          selectedValue: _selectedSmId,
          options: dashVM.smOptions,
          onSelected: (v) => _selectedSmId = v,
        ),
      if (dashVM.agentsOptions.isNotEmpty)
        buildDropdownField(
          icon: Icons.badge_outlined,
          iconColor: const Color(0xFF6366F1),
          label: 'Agent',
          allLabel: 'All Agents',
          selectedValue: _selectedAgentId,
          options: dashVM.agentsOptions,
          onSelected: (v) => _selectedAgentId = v,
        ),
      if (dashVM.agentRoleOptions.isNotEmpty)
        buildDropdownField(
          icon: Icons.work_outline_rounded,
          iconColor: const Color(0xFF8B5CF6),
          label: 'Agent Role',
          allLabel: 'All Roles',
          selectedValue: _selectedAgentRole,
          options: dashVM.agentRoleOptions,
          onSelected: (v) => _selectedAgentRole = v,
        ),
      if (dashVM.dealersOptions.isNotEmpty)
        buildDropdownField(
          icon: Icons.storefront_outlined,
          iconColor: const Color(0xFF0EA5E9),
          label: 'Dealer',
          allLabel: 'All Dealers',
          selectedValue: _selectedDealerId,
          options: dashVM.dealersOptions,
          onSelected: (v) => _selectedDealerId = v,
        ),
    ];

    if (!dashVM.hasFilterOptions && filterFields.isEmpty) {
      return const SizedBox.shrink();
    }

    filterFields.addAll([
      buildDateField(
        label: 'From Date',
        date: _fromDate,
        onTap: () => _pickDashboardFilterDate(isFrom: true),
      ),
      buildDateField(
        label: 'To Date',
        date: _toDate,
        onTap: () => _pickDashboardFilterDate(isFrom: false),
      ),
    ]);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: _isDarkMode ? const Color(0xFF1E293B) : Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color:
              _isDarkMode ? const Color(0xFF334155) : const Color(0xFFE2E8F0),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: _isDarkMode ? 0.2 : 0.03),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InkWell(
            onTap: () {
              setState(() {
                _isFiltersExpanded = !_isFiltersExpanded;
              });
            },
            borderRadius: BorderRadius.circular(8),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 2),
              child: Row(
                children: [
                  Icon(
                    Icons.filter_alt_outlined,
                    size: 16,
                    color: _isDarkMode
                        ? const Color(0xFF38BDF8)
                        : const Color(0xFF003366),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    'Filters',
                    style: GoogleFonts.poppins(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: textColor,
                    ),
                  ),
                  if (_hasActiveFilters) ...[
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 7, vertical: 2),
                      decoration: BoxDecoration(
                        color: const Color(0xFF003366).withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        'Active',
                        style: GoogleFonts.poppins(
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                          color: _isDarkMode
                              ? const Color(0xFF38BDF8)
                              : const Color(0xFF003366),
                        ),
                      ),
                    ),
                  ],
                  const Spacer(),
                  AnimatedRotation(
                    turns: _isFiltersExpanded ? 0.5 : 0.0,
                    duration: const Duration(milliseconds: 220),
                    curve: Curves.easeInOut,
                    child: Icon(
                      Icons.keyboard_arrow_down_rounded,
                      size: 20,
                      color: hintColor,
                    ),
                  ),
                ],
              ),
            ),
          ),
          AnimatedSize(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeInOut,
            alignment: Alignment.topCenter,
            child: _isFiltersExpanded
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: 10),
                      for (int i = 0; i < filterFields.length; i += 2) ...[
                        if (i > 0) const SizedBox(height: 10),
                        Row(
                          children: [
                            Expanded(child: filterFields[i]),
                            const SizedBox(width: 10),
                            if (i + 1 < filterFields.length)
                              Expanded(child: filterFields[i + 1])
                            else
                              const Expanded(child: SizedBox()),
                          ],
                        ),
                      ],
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: SizedBox(
                              height: 36,
                              child: ElevatedButton.icon(
                                onPressed: _isApplyingFilter
                                    ? null
                                    : _applyDashboardFilter,
                                icon: _isApplyingFilter
                                    ? const SizedBox(
                                        width: 14,
                                        height: 14,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          color: Colors.white,
                                        ),
                                      )
                                    : const Icon(
                                        Icons.filter_alt_outlined,
                                        size: 15,
                                        color: Colors.white,
                                      ),
                                label: Text(
                                  'Filter',
                                  style: GoogleFonts.poppins(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: Colors.white,
                                  ),
                                ),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: const Color(0xFF003366),
                                  disabledBackgroundColor:
                                      const Color(0xFF003366)
                                          .withValues(alpha: 0.6),
                                  elevation: 0,
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 12),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: SizedBox(
                              height: 36,
                              child: OutlinedButton.icon(
                                onPressed: _isApplyingFilter
                                    ? null
                                    : _resetDashboardFilter,
                                icon: Icon(
                                  Icons.close_rounded,
                                  size: 15,
                                  color: hintColor,
                                ),
                                label: Text(
                                  'Reset',
                                  style: GoogleFonts.poppins(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: hintColor,
                                  ),
                                ),
                                style: OutlinedButton.styleFrom(
                                  backgroundColor: fieldBg,
                                  side: BorderSide(color: borderColor),
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 12),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  )
                : const SizedBox.shrink(),
          ),
        ],
      ),
    );
  }

  Color _mapCardColor(String colorName) {
    final c = colorName.trim().toLowerCase();
    if (c.startsWith('#') && (c.length == 7 || c.length == 9)) {
      final hex = c.replaceFirst('#', '');
      final parsed = int.tryParse(hex.length == 6 ? 'FF$hex' : hex, radix: 16);
      if (parsed != null) return Color(parsed);
    }
    switch (c) {
      case 'success':
      case 'green':
        return const Color(0xFF10B981);
      case 'info':
      case 'cyan':
      case 'teal':
        return const Color(0xFF06B6D4);
      case 'warning':
      case 'amber':
      case 'orange':
        return const Color(0xFFF59E0B);
      case 'danger':
      case 'red':
        return const Color(0xFFEF4444);
      case 'purple':
      case 'indigo':
      case 'violet':
        return const Color(0xFF8B5CF6);
      case 'secondary':
      case 'dark':
      case 'slate':
        return const Color(0xFF475569);
      case 'primary':
      case 'blue':
      default:
        return const Color(0xFF0284C7);
    }
  }

  IconData _mapCardIcon(String iconName, String key) {
    final i = iconName.toLowerCase();
    final k = key.toLowerCase();

    if (i.contains('envelope') || i.contains('mail')) {
      return Icons.mail_outline_rounded;
    }
    if (i.contains('paper-plane') || i.contains('send') || i.contains('login')) {
      return Icons.send_rounded;
    }
    if (i.contains('check-double') || i.contains('done')) {
      return Icons.done_all_rounded;
    }
    if (i.contains('check')) {
      return Icons.check_circle_outline_rounded;
    }
    if (i.contains('hourglass')) {
      return Icons.hourglass_bottom_rounded;
    }
    if (i.contains('edit') || i.contains('pen') || i.contains('process')) {
      return Icons.edit_note_rounded;
    }
    if (i.contains('car')) {
      return Icons.directions_car_rounded;
    }
    if (i.contains('money') ||
        i.contains('coin') ||
        i.contains('rupee') ||
        i.contains('wallet') ||
        i.contains('dollar')) {
      return Icons.payments_rounded;
    }
    if (i.contains('shield')) {
      return Icons.shield_outlined;
    }
    if (i.contains('warehouse') || i.contains('store')) {
      return Icons.warehouse_rounded;
    }
    if (i.contains('user')) {
      return Icons.people_outline_rounded;
    }
    if (i.contains('file') || i.contains('clipboard')) {
      return Icons.assignment_turned_in_rounded;
    }

    if (k.contains('rto_done')) return Icons.done_all_rounded;
    if (k.contains('rto_process')) return Icons.edit_note_rounded;
    if (k.contains('pdd')) return Icons.hourglass_bottom_rounded;
    if (k.contains('login')) return Icons.send_rounded;
    if (k.contains('disbursed') || k.contains('payout') || k.contains('payment')) {
      return Icons.payments_rounded;
    }
    if (k.contains('approved')) return Icons.verified_outlined;
    if (k.contains('available')) return Icons.check_circle_outline_rounded;
    if (k.contains('car') || k.contains('brand')) {
      return Icons.directions_car_rounded;
    }
    if (k.contains('insurance')) return Icons.shield_outlined;
    if (k.contains('inventory')) return Icons.warehouse_rounded;
    if (k.contains('admin') || k.contains('user') || k.contains('dealer')) {
      return Icons.people_outline_rounded;
    }
    if (k.contains('lead')) return Icons.mail_outline_rounded;

    return Icons.analytics_outlined;
  }

  String _mapCardSubtitle(DashboardCardItem card) {
    if (card.subtitle != null && card.subtitle!.trim().isNotEmpty) {
      return card.subtitle!.trim();
    }
    final k = card.key.toLowerCase();
    if (k.contains('rto_process')) return "In Progress";
    if (k.contains('rto_done')) return "Completed";
    if (k.contains('pdd')) return "Awaiting PDD";
    if (k.contains('login')) return "Logged Files";
    if (k.contains('disbursed')) return "Disbursed";
    if (k.contains('approved')) return "Approved";
    if (k.contains('available')) return "Ready for Sale";
    if (k.contains('sold')) return "Sold Out";
    if (k.contains('owner')) return "Owner Listed";
    if (k.contains('car')) return "Full Fleet";
    if (k.contains('inventory')) return "Stock Control";
    if (k.contains('insurance')) return "Active Leads";
    if (k.contains('contact')) return "Enquiries";
    if (k.contains('lead')) return "Live Count";
    return "Live Count";
  }

  Widget _buildStatBox({
    required String title,
    required String count,
    required String subtitle,
    required IconData icon,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: _isDarkMode ? const Color(0xFF1E293B) : Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: _isDarkMode
                ? const Color(0xFF334155)
                : const Color(0xFFE2E8F0),
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: _isDarkMode ? 0.2 : 0.02),
              blurRadius: 8,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.poppins(
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      color: const Color(0xFF64748B),
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(icon, size: 14, color: color),
                ),
              ],
            ),
            const SizedBox(height: 6),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                count,
                maxLines: 1,
                style: GoogleFonts.poppins(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: _isDarkMode ? Colors.white : const Color(0xFF0F172A),
                  letterSpacing: -0.5,
                ),
              ),
            ),
            const SizedBox(height: 2),
            Text(
              subtitle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.poppins(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: color,
              ),
            ),
          ],
      ),
    );
  }

  Color _leadStatusColor(String status) {
    final s = status.toLowerCase();
    if (s.contains('disbursed') || s.contains('done') || s.contains('approved')) {
      return const Color(0xFF10B981);
    }
    if (s.contains('login') || s.contains('bank') || s.contains('rto')) {
      return const Color(0xFF0284C7);
    }
    if (s.contains('reject') || s.contains('cancel')) {
      return const Color(0xFFEF4444);
    }
    if (s.contains('pending') || s.contains('process') || s.contains('hold')) {
      return const Color(0xFFF59E0B);
    }
    return const Color(0xFF6366F1);
  }

  String _formatLeadAmount(double? amount, {bool decimals = false}) {
    if (amount == null || amount <= 0) return 'N/A';
    return NumberFormat.currency(
      locale: 'en_IN',
      symbol: '₹',
      decimalDigits: decimals ? 2 : 0,
    ).format(amount);
  }

  String _formatRelativeOrDate(String? raw) {
    if (raw == null) return 'N/A';
    final cleaned = raw.trim();
    if (cleaned.isEmpty || cleaned.toLowerCase() == 'null') return 'N/A';
    final dt = _parseLeadDate(cleaned);
    if (dt == null) return cleaned;
    final diff = DateTime.now().difference(dt);
    if (diff.isNegative) {
      return DateFormat('dd MMM yyyy').format(dt);
    }
    if (diff.inMinutes < 1) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    if (diff.inDays == 1) return '1 day ago';
    if (diff.inDays < 30) return '${diff.inDays} days ago';
    return DateFormat('dd MMM yyyy').format(dt);
  }

  String? _disbursedAgoLabel(CrmLeadModel lead) {
    final direct = lead.disbursedDaysAgo?.trim();
    if (direct != null && direct.isNotEmpty && direct.toLowerCase() != 'null') {
      final numericDays = int.tryParse(direct);
      if (numericDays != null) {
        if (numericDays <= 0) return 'Disbursed Today';
        if (numericDays == 1) return 'Disbursed 1 Day Ago';
        return 'Disbursed $numericDays Days Ago';
      }
      return direct.toLowerCase().startsWith('disbursed')
          ? direct
          : 'Disbursed $direct';
    }
    final rawDate = lead.disbursedDate?.trim();
    if (rawDate == null || rawDate.isEmpty || rawDate.toLowerCase() == 'null') {
      return null;
    }
    final dt = _parseLeadDate(rawDate);
    if (dt == null) return 'Disbursed: $rawDate';
    final days = DateTime.now().difference(dt).inDays;
    if (days <= 0) return 'Disbursed Today';
    if (days == 1) return 'Disbursed 1 Day Ago';
    return 'Disbursed $days Days Ago';
  }

  Widget _buildLeadChip({
    required String label,
    required Color bg,
    required Color border,
    required Color fg,
    IconData? icon,
    FontWeight fontWeight = FontWeight.w600,
    int maxLines = 2,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3.5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(7),
        border: Border.all(color: border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 11.5, color: fg),
            const SizedBox(width: 4),
          ],
          Flexible(
            child: Text(
              label,
              maxLines: maxLines,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.poppins(
                fontSize: 10,
                fontWeight: fontWeight,
                color: fg,
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _pickTimelineField(Map<String, dynamic> item, List<String> keys) {
    for (final k in keys) {
      final val = item[k];
      if (val != null) {
        final s = val.toString().trim();
        if (s.isNotEmpty && s.toLowerCase() != 'null') return s;
      }
    }
    return '';
  }

  String _pickTimelineActor(Map<String, dynamic> item) {
    final userObj = item['user'] ?? item['actor'] ?? item['admin'];
    if (userObj is Map) {
      final map = Map<String, dynamic>.from(userObj);
      final name = _pickTimelineField(
          map, const ['full_name', 'name', 'username', 'email']);
      if (name.isNotEmpty) return name;
    }
    return _pickTimelineField(item, const [
      'user_name',
      'actor_name',
      'performed_by',
      'created_by',
      'causer_name',
      'admin_name',
    ]);
  }

  void _showLeadHistoryDialog(CrmLeadModel lead) {
    final leadId = lead.id.trim().isNotEmpty
        ? lead.id.trim()
        : (lead.leadCode?.trim() ?? '');
    final code = (lead.leadCode != null && lead.leadCode!.isNotEmpty)
        ? "#${lead.leadCode}"
        : "#$leadId";
    final timelineFuture =
        context.read<LeadsViewModel>().fetchLeadTimeline(leadId);

    showDialog<void>(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: _isDarkMode ? const Color(0xFF1E293B) : Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        clipBehavior: Clip.antiAlias,
        insetPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 24),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(ctx).size.height * 0.82,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                color: const Color(0xFF0F172A),
                padding: const EdgeInsets.fromLTRB(16, 12, 8, 12),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        "Lead Timeline ($code)",
                        style: GoogleFonts.poppins(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: Colors.white,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    IconButton(
                      icon: const Icon(
                        Icons.close,
                        size: 20,
                        color: Color(0xFF2DD4BF),
                      ),
                      onPressed: () => Navigator.pop(ctx),
                      padding: EdgeInsets.zero,
                      constraints:
                          const BoxConstraints(minWidth: 34, minHeight: 34),
                    ),
                  ],
                ),
              ),
              Flexible(
                child: FutureBuilder<List<Map<String, dynamic>>>(
                  future: timelineFuture,
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Padding(
                        padding: EdgeInsets.symmetric(vertical: 36),
                        child: Center(
                          child: SizedBox(
                            width: 26,
                            height: 26,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.4,
                              color: Color(0xFF4F46E5),
                            ),
                          ),
                        ),
                      );
                    }
                    if (snapshot.hasError) {
                      return Padding(
                        padding: const EdgeInsets.all(24),
                        child: Center(
                          child: Text(
                            "Failed to load lead timeline",
                            style: GoogleFonts.poppins(
                              fontSize: 12.5,
                              color: Colors.redAccent,
                            ),
                          ),
                        ),
                      );
                    }
                    final items = snapshot.data ?? const [];
                    if (items.isEmpty) {
                      return Padding(
                        padding: const EdgeInsets.all(24),
                        child: Center(
                          child: Text(
                            "No timeline history found",
                            style: GoogleFonts.poppins(
                              fontSize: 12.5,
                              color: _isDarkMode
                                  ? Colors.white60
                                  : const Color(0xFF64748B),
                            ),
                          ),
                        ),
                      );
                    }
                    return ListView.separated(
                      shrinkWrap: true,
                      padding: const EdgeInsets.all(14),
                      itemCount: items.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 10),
                      itemBuilder: (_, index) {
                        final item = items[index];
                        final title = _pickTimelineField(item, const [
                          'title',
                          'action',
                          'event',
                          'status_label',
                          'status',
                          'type',
                        ]);
                        final desc = _pickTimelineField(item, const [
                          'description',
                          'message',
                          'remark',
                          'remarks',
                          'note',
                          'details',
                        ]);
                        final actor = _pickTimelineActor(item);
                        final time = _pickTimelineField(item, const [
                          'created_at',
                          'timestamp',
                          'date',
                          'time',
                          'updated_at',
                        ]);
                        return Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: _isDarkMode
                                ? const Color(0xFF0F172A)
                                : const Color(0xFFF8FAFC),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: _isDarkMode
                                  ? const Color(0xFF334155)
                                  : const Color(0xFFE2E8F0),
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  const Icon(
                                    Icons.history_rounded,
                                    size: 14,
                                    color: Color(0xFF4F46E5),
                                  ),
                                  const SizedBox(width: 6),
                                  Expanded(
                                    child: Text(
                                      title.isNotEmpty ? title : 'Update',
                                      style: GoogleFonts.poppins(
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w700,
                                        color: _isDarkMode
                                            ? Colors.white
                                            : const Color(0xFF0F172A),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              if (desc.isNotEmpty) ...[
                                const SizedBox(height: 5),
                                Text(
                                  desc,
                                  style: GoogleFonts.poppins(
                                    fontSize: 12,
                                    color: _isDarkMode
                                        ? Colors.white70
                                        : const Color(0xFF334155),
                                  ),
                                ),
                              ],
                              if (actor.isNotEmpty || time.isNotEmpty) ...[
                                const SizedBox(height: 6),
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    if (actor.isNotEmpty)
                                      Expanded(
                                        child: Text(
                                          actor,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: GoogleFonts.poppins(
                                            fontSize: 10.5,
                                            fontWeight: FontWeight.w600,
                                            color: const Color(0xFF0284C7),
                                          ),
                                        ),
                                      )
                                    else
                                      const Spacer(),
                                    if (time.isNotEmpty)
                                      Text(
                                        time,
                                        style: GoogleFonts.poppins(
                                          fontSize: 10,
                                          color: const Color(0xFF94A3B8),
                                        ),
                                      ),
                                  ],
                                ),
                              ],
                            ],
                          ),
                        );
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDashboardLeadCard(
      LeadsViewModel leadsVM, CrmLeadModel lead, int index) {
    final statusCol = _leadStatusColor(lead.status);
    final code = (lead.leadCode != null && lead.leadCode!.isNotEmpty)
        ? (lead.leadCode!.startsWith('#')
            ? lead.leadCode!
            : "#${lead.leadCode}")
        : "#${lead.id}";
    final customerName =
        lead.name.trim().isNotEmpty ? lead.name.trim() : 'Customer';
    final carInfo = [
      if (lead.carName != null && lead.carName!.trim().isNotEmpty)
        lead.carName!.trim(),
      if (lead.regNo != null && lead.regNo!.trim().isNotEmpty)
        lead.regNo!.trim(),
    ].join(' • ');

    final smText =
        (lead.sourcingManager != null && lead.sourcingManager!.trim().isNotEmpty)
            ? lead.sourcingManager!.trim()
            : null;
    final assignedText =
        (lead.assignedTo != null && lead.assignedTo!.trim().isNotEmpty)
            ? lead.assignedTo!.trim()
            : null;
    final dealerText =
        (lead.dealerName != null && lead.dealerName!.trim().isNotEmpty)
            ? lead.dealerName!.trim()
            : 'N/A';
    final cityText = (lead.city != null && lead.city!.trim().isNotEmpty)
        ? lead.city!.trim()
        : null;
    final loanTypeDisplay = (lead.loanSubType != null &&
            lead.loanSubType!.trim().isNotEmpty &&
            !lead.type.toLowerCase().contains(lead.loanSubType!.toLowerCase()))
        ? '${lead.type} - ${lead.loanSubType!.trim()}'
        : lead.type;
    final bankDisplay = (lead.bankName != null &&
            lead.bankName!.trim().isNotEmpty)
        ? ((lead.bankBranch != null &&
                lead.bankBranch!.trim().isNotEmpty &&
                !lead.bankName!
                    .toLowerCase()
                    .contains(lead.bankBranch!.trim().toLowerCase()))
            ? 'Bank: ${lead.bankName!.trim()} (${lead.bankBranch!.trim()})'
            : 'Bank: ${lead.bankName!.trim()}')
        : null;
    final secondaryProfileTag =
        (lead.incomeSource != null && lead.incomeSource!.trim().isNotEmpty)
            ? lead.incomeSource!.trim()
            : ((lead.leadMovedBy != null && lead.leadMovedBy!.trim().isNotEmpty)
                ? lead.leadMovedBy!.trim()
                : null);
    final sourceLabel = lead.leadSource.trim().isNotEmpty
        ? '${lead.leadSource[0].toUpperCase()}${lead.leadSource.substring(1)}'
        : 'N/A';
    final hasDisbursement = (lead.disbursedAmount ?? 0) > 0;
    final upperRawStatus = lead.rawStatus.toUpperCase();
    final lowerStatus = lead.status.toLowerCase();
    final isRtoRelevant = upperRawStatus.contains('RTO') ||
        upperRawStatus.contains('DISBURSED') ||
        upperRawStatus.contains('PDD') ||
        upperRawStatus.contains('PAYMENT') ||
        lowerStatus.contains('rto') ||
        lowerStatus.contains('disbursed') ||
        lowerStatus.contains('pdd') ||
        lowerStatus.contains('payment') ||
        (lead.rtoAgent?.isNotEmpty ?? false) ||
        (lead.rtoManager?.isNotEmpty ?? false) ||
        (lead.rtoDocsStatus?.isNotEmpty ?? false);
    final disbursedAgo = _disbursedAgoLabel(lead);
    final lastRemark = (lead.remarks != null && lead.remarks!.trim().isNotEmpty)
        ? lead.remarks!.trim()
        : 'N/A';
    final nextCall =
        (lead.nextCallDate != null && lead.nextCallDate!.trim().isNotEmpty)
            ? lead.nextCallDate!.trim()
            : 'N/A';
    final updatedLabel = _formatRelativeOrDate(
        (lead.updatedAt != null && lead.updatedAt!.trim().isNotEmpty)
            ? lead.updatedAt
            : lead.createdAt);
    final cardKey = lead.id.trim().isNotEmpty
        ? lead.id.trim()
        : ((lead.leadCode != null && lead.leadCode!.trim().isNotEmpty)
            ? lead.leadCode!.trim()
            : 'idx_$index');
    final isExpanded = _expandedLeadKeys.contains(cardKey);
    final hasExtraDetails = isRtoRelevant ||
        (lead.rtoManager?.isNotEmpty ?? false) ||
        (lead.rtoDocsStatus?.isNotEmpty ?? false) ||
        (lead.bankName?.isNotEmpty ?? false) ||
        (lead.accountsStatus?.isNotEmpty ?? false) ||
        disbursedAgo != null ||
        lastRemark != 'N/A' ||
        nextCall != 'N/A' ||
        updatedLabel != 'N/A';

    final mutedColor =
        _isDarkMode ? Colors.white70 : const Color(0xFF475569);
    final bodyColor =
        _isDarkMode ? Colors.white : const Color(0xFF1E293B);
    final subBoxBg =
        _isDarkMode ? const Color(0xFF0F172A) : const Color(0xFFF8FAFC);
    final subBoxBorder =
        _isDarkMode ? const Color(0xFF334155) : const Color(0xFFE2E8F0);

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: _isDarkMode ? const Color(0xFF1E293B) : Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: subBoxBorder),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: _isDarkMode ? 0.18 : 0.03),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 1. Header: #Index + #Code • Name + Status Pill
            Row(
              children: [
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: _isDarkMode
                        ? const Color(0xFF334155)
                        : const Color(0xFFF1F5F9),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    "$index",
                    style: GoogleFonts.poppins(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                      color: mutedColor,
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: RichText(
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    text: TextSpan(
                      children: [
                        TextSpan(
                          text: code,
                          style: GoogleFonts.poppins(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: const Color(0xFF10B981),
                          ),
                        ),
                        TextSpan(
                          text: "  •  ",
                          style: GoogleFonts.poppins(
                            fontSize: 12,
                            color: const Color(0xFF94A3B8),
                          ),
                        ),
                        TextSpan(
                          text: customerName,
                          style: GoogleFonts.poppins(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: _isDarkMode
                                ? Colors.white
                                : const Color(0xFF0F172A),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: statusCol.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    lead.status,
                    style: GoogleFonts.poppins(
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      color: statusCol,
                    ),
                  ),
                ),
              ],
            ),

            // Phone + Verified/Unverified indicator + Location (aligned cleanly)
            const SizedBox(height: 6),
            Row(
              children: [
                const Icon(Icons.phone_outlined,
                    size: 13.5, color: Color(0xFF0284C7)),
                const SizedBox(width: 5),
                Text(
                  lead.phone.isNotEmpty ? lead.phone : 'N/A',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.poppins(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: bodyColor,
                  ),
                ),
                if (lead.isPhoneVerified != null) ...[
                  const SizedBox(width: 5),
                  Container(
                    width: 15,
                    height: 15,
                    decoration: BoxDecoration(
                      color: lead.isPhoneVerified!
                          ? const Color(0xFFDCFCE7)
                          : const Color(0xFFFEE2E2),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      lead.isPhoneVerified! ? Icons.check : Icons.close,
                      size: 10,
                      color: lead.isPhoneVerified!
                          ? const Color(0xFF16A34A)
                          : const Color(0xFFEF4444),
                    ),
                  ),
                ],
                const Spacer(),
                Icon(Icons.location_on_outlined, size: 13.5, color: mutedColor),
                const SizedBox(width: 3),
                Flexible(
                  child: Text(
                    cityText ?? 'N/A',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.poppins(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: bodyColor,
                    ),
                  ),
                ),
              ],
            ),

            // 2. Car Pill (if available)
            if (carInfo.isNotEmpty) ...[
              const SizedBox(height: 8),
              Container(
                width: double.infinity,
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                decoration: BoxDecoration(
                  color: subBoxBg,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: subBoxBorder),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.directions_car_outlined,
                        size: 14, color: Color(0xFF10B981)),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        carInfo.toUpperCase(),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.poppins(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: _isDarkMode
                              ? Colors.white
                              : const Color(0xFF0F172A),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],

            // 3. Staff, Dealer & Employment Profile
            const SizedBox(height: 8),
            Row(
              children: [
                if (smText != null)
                  Expanded(
                    child: Row(
                      children: [
                        Icon(Icons.person_outline, size: 13.5, color: mutedColor),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            "SM: $smText",
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.poppins(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: bodyColor,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                if (smText != null) const SizedBox(width: 10),
                Expanded(
                  child: Row(
                    mainAxisAlignment: smText != null
                        ? MainAxisAlignment.end
                        : MainAxisAlignment.start,
                    children: [
                      Icon(Icons.storefront_outlined,
                          size: 13.5, color: mutedColor),
                      const SizedBox(width: 4),
                      Flexible(
                        child: Text(
                          "Dealer: $dealerText",
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.poppins(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: bodyColor,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            if (assignedText != null && assignedText != smText) ...[
              const SizedBox(height: 4),
              Row(
                children: [
                  Icon(Icons.badge_outlined, size: 13.5, color: mutedColor),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      "Assigned: $assignedText",
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.poppins(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: bodyColor,
                      ),
                    ),
                  ),
                ],
              ),
            ],

            if ((lead.employmentType?.isNotEmpty ?? false) ||
                secondaryProfileTag != null) ...[
              const SizedBox(height: 7),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  _buildLeadChip(
                    icon: Icons.work_outline,
                    label: (lead.employmentType != null &&
                            lead.employmentType!.isNotEmpty)
                        ? lead.employmentType!
                        : 'N/A',
                    bg: subBoxBg,
                    border: subBoxBorder,
                    fg: bodyColor,
                  ),
                  _buildLeadChip(
                    label: secondaryProfileTag ?? 'N/A',
                    bg: subBoxBg,
                    border: subBoxBorder,
                    fg: bodyColor,
                  ),
                ],
              ),
            ],

            // 4. Case Type, Loan Type, Source & Financials Box
            const SizedBox(height: 9),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: subBoxBg,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: subBoxBorder),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      if (lead.caseType != null && lead.caseType!.isNotEmpty)
                        _buildLeadChip(
                          icon: Icons.all_inclusive_rounded,
                          label: lead.caseType!,
                          bg: _isDarkMode
                              ? const Color(0xFF065F46).withValues(alpha: 0.25)
                              : const Color(0xFFECFDF5),
                          border: const Color(0xFFA7F3D0),
                          fg: const Color(0xFF059669),
                        ),
                      _buildLeadChip(
                        label: loanTypeDisplay,
                        bg: _isDarkMode
                            ? const Color(0xFF1E3A8A).withValues(alpha: 0.35)
                            : const Color(0xFFEFF6FF),
                        border: _isDarkMode
                            ? const Color(0xFF1D4ED8)
                            : const Color(0xFFBFDBFE),
                        fg: const Color(0xFF0284C7),
                      ),
                      _buildLeadChip(
                        label: sourceLabel,
                        bg: _isDarkMode
                            ? const Color(0xFF1E293B)
                            : Colors.white,
                        border: subBoxBorder,
                        fg: bodyColor,
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 7),
                          decoration: BoxDecoration(
                            color: _isDarkMode
                                ? const Color(0xFF1E293B)
                                : Colors.white,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: subBoxBorder),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                "INCOME",
                                style: GoogleFonts.poppins(
                                  fontSize: 9,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 0.4,
                                  color: mutedColor,
                                ),
                              ),
                              const SizedBox(height: 1),
                              Text(
                                _formatLeadAmount(lead.monthlyIncome),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: GoogleFonts.poppins(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w700,
                                  color: _isDarkMode
                                      ? Colors.white
                                      : const Color(0xFF0F172A),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 7),
                          decoration: BoxDecoration(
                            color: _isDarkMode
                                ? const Color(0xFF1E293B)
                                : Colors.white,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: subBoxBorder),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                "REQ LOAN",
                                style: GoogleFonts.poppins(
                                  fontSize: 9,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 0.4,
                                  color: mutedColor,
                                ),
                              ),
                              const SizedBox(height: 1),
                              Text(
                                _formatLeadAmount(lead.amount),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: GoogleFonts.poppins(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w700,
                                  color: const Color(0xFF059669),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (hasDisbursement) ...[
                    const SizedBox(height: 8),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                        color: _isDarkMode
                            ? const Color(0xFF10B981).withValues(alpha: 0.14)
                            : const Color(0xFFECFDF5),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: _isDarkMode
                              ? const Color(0xFF10B981).withValues(alpha: 0.35)
                              : const Color(0xFFA7F3D0),
                        ),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            "DISBURSEMENT AMOUNT",
                            style: GoogleFonts.poppins(
                              fontSize: 9.5,
                              fontWeight: FontWeight.w700,
                              color: const Color(0xFF059669),
                            ),
                          ),
                          Text(
                            _formatLeadAmount(lead.disbursedAmount,
                                decimals: true),
                            style: GoogleFonts.poppins(
                              fontSize: 13,
                              fontWeight: FontWeight.bold,
                              color: const Color(0xFF059669),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),

            // 5 & 6. Remaining Details (Shown only when user taps "View More")
            if (isExpanded) ...[
              if (isRtoRelevant ||
                  (lead.rtoManager?.isNotEmpty ?? false) ||
                  (lead.rtoDocsStatus?.isNotEmpty ?? false) ||
                  (lead.bankName?.isNotEmpty ?? false) ||
                  (lead.accountsStatus?.isNotEmpty ?? false) ||
                  disbursedAgo != null) ...[
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    if (isRtoRelevant)
                      _buildLeadChip(
                        icon: (lead.rtoAgent != null &&
                                lead.rtoAgent!.trim().isNotEmpty)
                            ? Icons.verified_user_outlined
                            : Icons.warning_amber_rounded,
                        label: (lead.rtoAgent != null &&
                                lead.rtoAgent!.trim().isNotEmpty)
                            ? "RTO Agent: ${lead.rtoAgent}"
                            : "RTO Agent: Not Assigned",
                        bg: (lead.rtoAgent != null &&
                                lead.rtoAgent!.trim().isNotEmpty)
                            ? (_isDarkMode
                                ? const Color(0xFF065F46).withValues(alpha: 0.3)
                                : const Color(0xFFF0FDF4))
                            : (_isDarkMode
                                ? const Color(0xFF78350F).withValues(alpha: 0.3)
                                : const Color(0xFFFFFBEB)),
                        border: (lead.rtoAgent != null &&
                                lead.rtoAgent!.trim().isNotEmpty)
                            ? const Color(0xFFBBF7D0)
                            : const Color(0xFFFDE68A),
                        fg: (lead.rtoAgent != null &&
                                lead.rtoAgent!.trim().isNotEmpty)
                            ? const Color(0xFF059669)
                            : const Color(0xFFD97706),
                      ),
                    if (lead.rtoManager != null && lead.rtoManager!.isNotEmpty)
                      _buildLeadChip(
                        icon: Icons.manage_accounts_outlined,
                        label: lead.rtoManager!.toLowerCase().startsWith('mgr')
                            ? lead.rtoManager!
                            : "Mgr: ${lead.rtoManager}",
                        bg: subBoxBg,
                        border: subBoxBorder,
                        fg: bodyColor,
                      ),
                    if (bankDisplay != null)
                      _buildLeadChip(
                        icon: Icons.account_balance_outlined,
                        label: bankDisplay,
                        bg: _isDarkMode
                            ? const Color(0xFF1E3A8A).withValues(alpha: 0.35)
                            : const Color(0xFFEFF6FF),
                        border: _isDarkMode
                            ? const Color(0xFF1D4ED8)
                            : const Color(0xFFBFDBFE),
                        fg: const Color(0xFF1D4ED8),
                      ),
                    if (lead.rtoDocsStatus != null &&
                        lead.rtoDocsStatus!.isNotEmpty)
                      _buildLeadChip(
                        icon: Icons.description_outlined,
                        label: lead.rtoDocsStatus!
                                .toLowerCase()
                                .startsWith('rto doc')
                            ? lead.rtoDocsStatus!
                            : "RTO Docs: ${lead.rtoDocsStatus}",
                        bg: _isDarkMode
                            ? const Color(0xFF065F46).withValues(alpha: 0.3)
                            : const Color(0xFFECFDF5),
                        border: const Color(0xFFA7F3D0),
                        fg: const Color(0xFF059669),
                      ),
                    if (lead.accountsStatus != null &&
                        lead.accountsStatus!.isNotEmpty)
                      _buildLeadChip(
                        icon: Icons.pending_outlined,
                        label: lead.accountsStatus!,
                        bg: _isDarkMode
                            ? const Color(0xFF312E81).withValues(alpha: 0.35)
                            : const Color(0xFFEEF2FF),
                        border: const Color(0xFFC7D2FE),
                        fg: const Color(0xFF4F46E5),
                      ),
                    if (disbursedAgo != null)
                      _buildLeadChip(
                        icon: Icons.event_available_outlined,
                        label: disbursedAgo,
                        bg: _isDarkMode
                            ? const Color(0xFF065F46).withValues(alpha: 0.3)
                            : const Color(0xFFECFDF5),
                        border: const Color(0xFFA7F3D0),
                        fg: const Color(0xFF059669),
                      ),
                  ],
                ),
              ],

              // Call Logs & Updated Time Strip
              const SizedBox(height: 8),
              Container(
                width: double.infinity,
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                decoration: BoxDecoration(
                  color: subBoxBg,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: subBoxBorder),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            "Last: $lastRemark",
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.poppins(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w600,
                              color: bodyColor,
                            ),
                          ),
                          Text(
                            "Next: $nextCall",
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.poppins(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w600,
                              color: nextCall != 'N/A'
                                  ? const Color(0xFF059669)
                                  : bodyColor,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      updatedLabel,
                      style: GoogleFonts.poppins(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w600,
                        color: mutedColor,
                      ),
                    ),
                  ],
                ),
              ),
            ],

            // 7. Bottom Row: View More Toggle + Action Buttons
            const SizedBox(height: 10),
            Row(
              children: [
                if (hasExtraDetails)
                  InkWell(
                    onTap: () {
                      setState(() {
                        if (isExpanded) {
                          _expandedLeadKeys.remove(cardKey);
                        } else {
                          _expandedLeadKeys.add(cardKey);
                        }
                      });
                    },
                    borderRadius: BorderRadius.circular(8),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                        color: _isDarkMode
                            ? const Color(0xFF0F172A)
                            : const Color(0xFFF1F5F9),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: subBoxBorder),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            isExpanded ? "View Less" : "View More",
                            style: GoogleFonts.poppins(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: const Color(0xFF0284C7),
                            ),
                          ),
                          const SizedBox(width: 4),
                          Icon(
                            isExpanded
                                ? Icons.keyboard_arrow_up_rounded
                                : Icons.keyboard_arrow_down_rounded,
                            size: 16,
                            color: const Color(0xFF0284C7),
                          ),
                        ],
                      ),
                    ),
                  ),
                const Spacer(),
                if (RbacHelper.hasModuleAccess(context, 'leads')) ...[
                InkWell(
                  onTap: lead.phone.isNotEmpty
                      ? () => leadsVM.makePhoneCall(lead.phone)
                      : null,
                  borderRadius: BorderRadius.circular(8),
                  child: Container(
                    padding: const EdgeInsets.all(7),
                    decoration: BoxDecoration(
                      color: _isDarkMode
                          ? const Color(0xFF334155)
                          : const Color(0xFFF1F5F9),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(
                      Icons.call_outlined,
                      size: 16,
                      color: _isDarkMode
                          ? Colors.white
                          : const Color(0xFF475569),
                    ),
                  ),
                ),
                if (RbacHelper.canLeadAction(context,
                    leadFlag: lead.canViewDocuments, action: 'view')) ...[
                const SizedBox(width: 6),
                InkWell(
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => LeadDocumentsScreen(lead: lead),
                    ),
                  ),
                  borderRadius: BorderRadius.circular(8),
                  child: Container(
                    padding: const EdgeInsets.all(7),
                    decoration: BoxDecoration(
                      color: const Color(0xFF0284C7),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(
                      Icons.menu_book_outlined,
                      size: 16,
                      color: Colors.white,
                    ),
                  ),
                ),
                ],
                const SizedBox(width: 6),
                InkWell(
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => LeadTimelineScreen(lead: lead),
                    ),
                  ),
                  borderRadius: BorderRadius.circular(8),
                  child: Container(
                    padding: const EdgeInsets.all(7),
                    decoration: BoxDecoration(
                      color: _isDarkMode
                          ? const Color(0xFF312E81)
                          : const Color(0xFFE0E7FF),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(
                      Icons.history_rounded,
                      size: 16,
                      color: _isDarkMode
                          ? const Color(0xFFA5B4FC)
                          : const Color(0xFF4F46E5),
                    ),
                  ),
                ),
                ],
                if (RbacHelper.canLeadAction(context,
                        leadFlag: lead.canEdit, action: 'edit') ||
                    context.read<AdminDashboardViewModel>().data.canEditLead &&
                        lead.canEdit != false) ...[
                  const SizedBox(width: 8),
                  InkWell(
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => EditLoanLeadScreen(lead: lead),
                        ),
                      );
                    },
                    borderRadius: BorderRadius.circular(8),
                    child: Container(
                      padding: const EdgeInsets.all(7),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFEFCE8),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Icon(
                        Icons.edit_outlined,
                        size: 16,
                        color: Color(0xFFD97706),
                      ),
                    ),
                  ),
                ],
                if (RbacHelper.canLeadAction(context,
                    leadFlag: lead.canDelete, action: 'delete')) ...[
                  const SizedBox(width: 8),
                  InkWell(
                    onTap: () {
                      showDialog<void>(
                        context: context,
                        builder: (ctx) => AlertDialog(
                          backgroundColor: _isDarkMode
                              ? const Color(0xFF1E293B)
                              : Colors.white,
                          title: Text(
                            "Delete Lead",
                            style: GoogleFonts.poppins(
                              fontWeight: FontWeight.bold,
                              color: _isDarkMode
                                  ? Colors.white
                                  : const Color(0xFF0F172A),
                            ),
                          ),
                          content: Text(
                            "Are you sure you want to delete this lead?",
                            style: GoogleFonts.poppins(
                              fontSize: 13,
                              color: _isDarkMode
                                  ? Colors.white70
                                  : const Color(0xFF475569),
                            ),
                          ),
                          actions: [
                            TextButton(
                              onPressed: () => Navigator.pop(ctx),
                              child: const Text("Cancel"),
                            ),
                            ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFFEF4444),
                                foregroundColor: Colors.white,
                              ),
                              onPressed: () async {
                                final messenger = ScaffoldMessenger.of(context);
                                final leadsVm = context.read<LeadsViewModel>();
                                final dashVm =
                                    context.read<AdminDashboardViewModel>();
                                Navigator.pop(ctx);
                                try {
                                  await leadsVm.deleteLead(lead.id);
                                  if (mounted) {
                                    dashVm.fetchDashboardStats(
                                        forceRefresh: true);
                                  }
                                  messenger.showSnackBar(
                                    const SnackBar(
                                      content: Text("Lead deleted successfully"),
                                      backgroundColor: Color(0xFFEF4444),
                                    ),
                                  );
                                } catch (e) {
                                  messenger.showSnackBar(
                                    SnackBar(
                                      content: Text(e
                                          .toString()
                                          .replaceFirst('Exception: ', '')),
                                      backgroundColor: const Color(0xFFEF4444),
                                    ),
                                  );
                                }
                              },
                              child: const Text("Delete"),
                            ),
                          ],
                        ),
                      );
                    },
                    borderRadius: BorderRadius.circular(8),
                    child: Container(
                      padding: const EdgeInsets.all(7),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFEF2F2),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Icon(
                        Icons.delete_outline,
                        size: 16,
                        color: Color(0xFFEF4444),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMdDepartmentViewBar() {
    final items = <Map<String, dynamic>>[
      {'label': 'All Overview', 'icon': null, 'color': const Color(0xFF0284C7)},
      {'label': 'Sales', 'icon': Icons.trending_up_rounded, 'color': const Color(0xFF16A34A)},
      {'label': 'Accounts', 'icon': Icons.currency_rupee_rounded, 'color': const Color(0xFF0D9488)},
      {'label': 'RTO', 'icon': Icons.description_outlined, 'color': const Color(0xFF0284C7)},
    ];
    Widget buildBtn(Map<String, dynamic> item) {
      final label = item['label'] as String;
      final icon = item['icon'] as IconData?;
      final color = item['color'] as Color;
      final isSelected = _selectedDepartmentView == label;
      return Expanded(
        child: InkWell(
          onTap: () {
            setState(() => _selectedDepartmentView = label);
            final deptParam = label == 'All Overview' ? '' : label.toLowerCase();
            context
                .read<AdminDashboardViewModel>()
                .fetchDashboardStats(department: deptParam);
          },
          borderRadius: BorderRadius.circular(8),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: isSelected ? color : Colors.transparent,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: isSelected ? color : color.withValues(alpha: 0.45),
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (icon != null) ...[
                  Icon(
                    icon,
                    size: 13,
                    color: isSelected ? Colors.white : color,
                  ),
                  const SizedBox(width: 4),
                ],
                Text(
                  label,
                  style: GoogleFonts.poppins(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: isSelected ? Colors.white : color,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: _isDarkMode ? const Color(0xFF1E293B) : Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: _isDarkMode ? const Color(0xFF334155) : const Color(0xFFE2E8F0),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.layers_outlined,
                  size: 15, color: Color(0xFF16A34A)),
              const SizedBox(width: 6),
              Text(
                'Department View:',
                style: GoogleFonts.poppins(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  color: _isDarkMode ? Colors.white : const Color(0xFF0F172A),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              buildBtn(items[0]),
              const SizedBox(width: 8),
              buildBtn(items[1]),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              buildBtn(items[2]),
              const SizedBox(width: 8),
              buildBtn(items[3]),
            ],
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    context.watch<ThemeViewModel>();
    final authVM = context.watch<AuthViewModel>();
    final dashVM = context.watch<AdminDashboardViewModel>();
    final adminVM = context.watch<AdministratorsViewModel>();
    final leadsVM = context.watch<LeadsViewModel>();
    final stats = dashVM.data;
    final currentDate = DateFormat('EEEE, d MMM y').format(DateTime.now());
    final Map<String, CrmLeadModel> detailedLeadLookup = {};
    for (final item in leadsVM.leads) {
      if (item.id.trim().isNotEmpty) {
        detailedLeadLookup['id:${item.id.trim()}'] = item;
      }
      if (item.leadCode != null && item.leadCode!.trim().isNotEmpty) {
        detailedLeadLookup['code:${item.leadCode!.trim()}'] = item;
      }
    }
    final List<CrmLeadModel> rawDashboardLeads = stats.recentLeads.isNotEmpty
        ? stats.recentLeads.map((lead) {
            final match = detailedLeadLookup['id:${lead.id.trim()}'] ??
                (lead.leadCode != null
                    ? detailedLeadLookup['code:${lead.leadCode!.trim()}']
                    : null);
            return match != null ? lead.mergeWith(match) : lead;
          }).toList()
        : (_leadsInitialized ? leadsVM.leads : const <CrmLeadModel>[]);
    final List<CrmLeadModel> dashboardLeads = _hasActiveFilters
        ? rawDashboardLeads.where(_matchesAppliedFilters).toList()
        : rawDashboardLeads;
    final List<CrmLeadModel> visibleDashboardLeads =
        dashboardLeads.take(25).toList();

    final isImpersonating = widget.isImpersonating || adminVM.isImpersonating;
    final staffItem = widget.impersonatedAdmin ?? adminVM.impersonatedAdmin;

    if ((isImpersonating && adminVM.isImpersonatingLoading) ||
        _isInitialDashboardLoad) {
      return Scaffold(
        backgroundColor:
            _isDarkMode ? const Color(0xFF0F172A) : const Color(0xFFF8FAFC),
        body: const Center(
          child: CircularProgressIndicator(color: Color(0xFF0284C7)),
        ),
      );
    }

    final activeStaffName = isImpersonating
        ? (staffItem?.fullName ?? authVM.userName ?? "Administrator")
        : (authVM.userName ?? "Administrator");
    final activeStaffRole = isImpersonating
        ? (staffItem?.role?.name ?? authVM.roleName ?? "Staff Associate")
        : (authVM.roleName ?? "Staff Associate");
    final activeStaffCode = isImpersonating
        ? (staffItem?.administratorId ?? authVM.adminCode ?? "")
        : (authVM.adminCode ?? "");
    final activeManager = isImpersonating
        ? (staffItem?.parent?.fullName ?? authVM.managerName ?? "Super Admin")
        : (authVM.managerName ?? "Super Admin");

    // Extract active permissions for staff
    final dynamic activeAccess = isImpersonating
        ? (adminVM.impersonatedAdminModularAccess ?? staffItem?.rawModularAccess)
        : authVM.modularAccess;

    bool hasAccess(String moduleKey) {
      if (!isImpersonating && authVM.isSuperAdmin) return true;
      return checkStaffPermission(activeAccess, moduleKey);
    }

    final bool canAccessCars = hasAccess("Cars");
    final bool canAccessInventory = hasAccess("Cars") || hasAccess("Owner Listed Cars");
    final bool canAccessLoans = hasAccess("Car Loans") || hasAccess("Loan Against Property");
    final bool canAccessInsurance = hasAccess("Insurance");
    final bool canAccessOwnerCars = hasAccess("Owner Listed Cars");
    final bool canAccessLAP = hasAccess("Loan Against Property");
    final bool canAccessBlogs = hasAccess("Blogs");

    final bool canAccessAnyLead = canAccessLoans || canAccessLAP;
    final bool canAccessAnyCar = canAccessCars || canAccessOwnerCars;
    final bool isDealerRole =
        stats.isDealer ||
            activeStaffRole.toLowerCase().contains('dealer') ||
            (stats.dashboardTitle?.toLowerCase().contains('dealer') ?? false);
    final bool hasLeadMetrics = canAccessAnyLead ||
        rawDashboardLeads.isNotEmpty ||
        stats.cards.any((c) {
          final k = c.key.toLowerCase();
          return k.contains('lead') ||
              k.contains('rto') ||
              k.contains('pdd') ||
              k.contains('login') ||
              k.contains('disbursed');
        });
    final bool showDashboardFilters = !isDealerRole && hasLeadMetrics;

    // Build Overview Stat Boxes dynamically from backend `cards` if available
    final List<Widget> allowedStatBoxes = [];
    if (stats.cards.isNotEmpty) {
      for (final card in stats.cards) {
        allowedStatBoxes.add(
          _buildStatBox(
            title: card.label.toUpperCase(),
            count: card.value,
            subtitle: _mapCardSubtitle(card),
            icon: _mapCardIcon(card.icon, card.key),
            color: _mapCardColor(card.color),
          ),
        );
      }
    } else if (false) {
      if (canAccessCars) {
        allowedStatBoxes.add(
          _buildStatBox(
            title: "TOTAL CARS",
            count: "${stats.totalCars}",
            subtitle: "Full Fleet",
            icon: Icons.directions_car_rounded,
            color: const Color(0xFF0284C7),
          ),
        );
        allowedStatBoxes.add(
          _buildStatBox(
            title: "AVAILABLE",
            count: "${stats.availableCars}",
            subtitle: "Ready for Sale",
            icon: Icons.check_circle_outline_rounded,
            color: const Color(0xFF10B981),
          ),
        );
      }
      if (canAccessInventory) {
        allowedStatBoxes.add(
          _buildStatBox(
            title: "MY INVENTORY",
            count: "${stats.myInventory}",
            subtitle: "Stock Control",
            icon: Icons.warehouse_rounded,
            color: const Color(0xFF8B5CF6),
          ),
        );
      }
      if (canAccessLoans) {
        allowedStatBoxes.add(
          _buildStatBox(
            title: "LOAN LEADS",
            count: "${stats.totalLeads}",
            subtitle: "Logged Files",
            icon: Icons.assignment_turned_in_rounded,
            color: const Color(0xFFF59E0B),
          ),
        );
      }
      if (canAccessInsurance) {
        allowedStatBoxes.add(
          _buildStatBox(
            title: "INSURANCE LEADS",
            count: "${stats.insuranceLeads}",
            subtitle: "Active Leads",
            icon: Icons.shield_outlined,
            color: const Color(0xFF06B6D4),
          ),
        );
      }
      if (canAccessBlogs) {
        allowedStatBoxes.add(
          _buildStatBox(
            title: "BLOGS & ARTICLES",
            count: "View",
            subtitle: "Content Hub",
            icon: Icons.article_outlined,
            color: const Color(0xFF8B5CF6),
          ),
        );
      }
    }

    return Scaffold(
      backgroundColor:
          _isDarkMode ? const Color(0xFF0F172A) : const Color(0xFFF8FAFC),
      appBar: AppBar(
        backgroundColor: _isDarkMode ? const Color(0xFF1E293B) : Colors.white,
        elevation: 0.5,
        leading: Builder(
          builder: (ctx) => IconButton(
            icon: Icon(Icons.menu,
                color: _isDarkMode ? Colors.white : Colors.black87),
            onPressed: () => Scaffold.of(ctx).openDrawer(),
          ),
        ),
        title: Text(
          "Administrator Portal",
          style: GoogleFonts.poppins(
            fontSize: 17,
            fontWeight: FontWeight.bold,
            color: _isDarkMode ? Colors.white : Colors.black87,
          ),
        ),
        actions: [
          IconButton(
            tooltip: _isDarkMode ? "Light Mode" : "Dark Mode",
            icon: Icon(
              _isDarkMode
                  ? Icons.light_mode_rounded
                  : Icons.dark_mode_outlined,
              color: _isDarkMode ? Colors.amber : Colors.black87,
            ),
            onPressed: () => context.read<ThemeViewModel>().toggleTheme(),
          ),
          PopupMenuButton<String>(
            offset: const Offset(0, 46),
            color: _isDarkMode ? const Color(0xFF1E293B) : Colors.white,
            surfaceTintColor: Colors.transparent,
            elevation: 8,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
              side: BorderSide(
                color: _isDarkMode
                    ? const Color(0xFF334155)
                    : const Color(0xFFE2E8F0),
              ),
            ),
            onSelected: (value) async {
              if (value == 'profile') {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const AdminProfileScreen()),
                );
              } else if (value == 'logout') {
                if (isImpersonating) {
                  adminVM.exitAutoLogin();
                  dashVM.resetForNewSession();
                  Navigator.pop(context);
                } else {
                  adminVM.exitAutoLogin();
                  dashVM.resetForNewSession();
                  await authVM.logout();
                  if (context.mounted) {
                    Navigator.pushAndRemoveUntil(
                      context,
                      MaterialPageRoute(builder: (_) => const LoginScreen()),
                      (route) => false,
                    );
                  }
                }
              }
            },
            itemBuilder: (ctx) => [
              PopupMenuItem<String>(
                enabled: false,
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                child: Row(
                  children: [
                    const AdminProfileAvatar(radius: 18),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            (isImpersonating &&
                                    (staffItem?.username.isNotEmpty ?? false))
                                ? staffItem!.username
                                : activeStaffName,
                            style: GoogleFonts.poppins(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w600,
                              color: _isDarkMode
                                  ? Colors.white
                                  : const Color(0xFF0F172A),
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                          Text(
                            activeStaffRole,
                            style: GoogleFonts.poppins(
                              fontSize: 11.5,
                              color: _isDarkMode
                                  ? Colors.white60
                                  : const Color(0xFF94A3B8),
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const PopupMenuDivider(height: 1),
              PopupMenuItem<String>(
                enabled: false,
                height: 30,
                padding: const EdgeInsets.fromLTRB(14, 8, 14, 2),
                child: Text(
                  "Account",
                  style: GoogleFonts.poppins(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: _isDarkMode
                        ? Colors.white54
                        : const Color(0xFF94A3B8),
                  ),
                ),
              ),
              PopupMenuItem<String>(
                value: 'profile',
                height: 40,
                padding: const EdgeInsets.symmetric(horizontal: 14),
                child: Row(
                  children: [
                    Icon(
                      Icons.person_outline_rounded,
                      size: 19,
                      color: _isDarkMode
                          ? Colors.white70
                          : const Color(0xFF475569),
                    ),
                    const SizedBox(width: 10),
                    Text(
                      "Profile",
                      style: GoogleFonts.poppins(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w500,
                        color: _isDarkMode
                            ? Colors.white
                            : const Color(0xFF334155),
                      ),
                    ),
                  ],
                ),
              ),
              const PopupMenuDivider(height: 1),
              PopupMenuItem<String>(
                value: 'logout',
                height: 42,
                padding: const EdgeInsets.symmetric(horizontal: 14),
                child: Row(
                  children: [
                    const Icon(
                      Icons.power_settings_new_rounded,
                      size: 19,
                      color: Color(0xFFEF4444),
                    ),
                    const SizedBox(width: 10),
                    Text(
                      "Logout",
                      style: GoogleFonts.poppins(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w500,
                        color: const Color(0xFFEF4444),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            child: const AdminProfileAvatar(),
          ),
          const SizedBox(width: 14),
        ],
      ),
      drawer: const CrmDrawer(),
      body: RefreshIndicator(
        onRefresh: _refreshDashboardData,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [

              // 2. Staff Profile Hero Card
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF003366), Color(0xFF0F4C81)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(15),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF003366).withValues(alpha: 0.25),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Flexible(
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.18),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Container(
                                  width: 6,
                                  height: 6,
                                  decoration: const BoxDecoration(
                                    color: Color(0xFF10B981),
                                    shape: BoxShape.circle,
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Flexible(
                                  child: Text(
                                    activeStaffRole,
                                    style: GoogleFonts.poppins(
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w700,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          currentDate,
                          style: GoogleFonts.poppins(
                            fontSize: 10.5,
                            color: Colors.white70,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Text(
                      "Welcome, $activeStaffName",
                      style: GoogleFonts.poppins(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                        letterSpacing: -0.3,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      activeStaffCode.isNotEmpty
                          ? "Staff ID: $activeStaffCode • Reporting Manager: $activeManager"
                          : "Reporting Manager: $activeManager",
                      style: GoogleFonts.poppins(
                        fontSize: 11,
                        height: 1.45,
                        color: Colors.white70,
                      ),
                    ),

                    // Quick Action Buttons (Only if permitted)
                    if (canAccessAnyCar ||
                        stats.isMd ||
                        (widget.impersonatedAdmin?.role?.name ?? '')
                                .trim()
                                .toUpperCase() ==
                            'MD') ...[
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          if (stats.isMd ||
                              (widget.impersonatedAdmin?.role?.name ?? '')
                                      .trim()
                                      .toUpperCase() ==
                                  'MD')
                            Expanded(child: _buildMdDepartmentViewBar())
                          else if (canAccessAnyCar)
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: () {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                        builder: (_) => canAccessCars
                                            ? const CarsScreen()
                                            : const OwnerListedCarsScreen()),
                                  );
                                },
                                icon: Icon(
                                  Icons.directions_car_outlined,
                                  size: 15,
                                  color: _isDarkMode
                                      ? const Color(0xFF22C55E)
                                      : Colors.white,
                                ),
                                label: Text(
                                  "View Cars",
                                  style: GoogleFonts.poppins(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w600,
                                    color: _isDarkMode
                                        ? const Color(0xFF22C55E)
                                        : Colors.white,
                                  ),
                                ),
                                style: OutlinedButton.styleFrom(
                                  backgroundColor: _isDarkMode
                                      ? const Color(0xFF2B2D30)
                                      : Colors.transparent,
                                  foregroundColor: _isDarkMode
                                      ? const Color(0xFF22C55E)
                                      : Colors.white,
                                  side: _isDarkMode
                                      ? BorderSide.none
                                      : const BorderSide(
                                          color: Colors.white38, width: 1.2),
                                  padding:
                                      const EdgeInsets.symmetric(vertical: 9),
                                  minimumSize: const Size(0, 38),
                                  tapTargetSize:
                                      MaterialTapTargetSize.shrinkWrap,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
              if (showDashboardFilters) ...[
                const SizedBox(height: 12),
                // Dashboard Filters Card
                _buildDashboardFilterCard(dashVM),
                const SizedBox(height: 16),
              ] else
                const SizedBox(height: 16),

              // 3. Operational Performance Overview (Only allowed metrics)
              if (allowedStatBoxes.isNotEmpty) ...[
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Expanded(
                      child: Text(
                        (stats.dashboardTitle != null &&
                                stats.dashboardTitle!.isNotEmpty)
                            ? stats.dashboardTitle!
                            : "Operational Overview",
                        style: GoogleFonts.poppins(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: _isDarkMode
                              ? Colors.white
                              : const Color(0xFF0F172A),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    InkWell(
                      onTap: () => _navigateToLeads("ALL"),
                        child: Row(
                          children: [
                            Text(
                              "View All Leads",
                              style: GoogleFonts.poppins(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: const Color(0xFF003366),
                              ),
                            ),
                            const Icon(Icons.arrow_forward_rounded,
                                size: 14, color: Color(0xFF003366)),
                          ],
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                Column(
                  children: [
                    for (int i = 0; i < allowedStatBoxes.length; i += 2) ...[
                      if (i > 0) const SizedBox(height: 10),
                      IntrinsicHeight(
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Expanded(child: allowedStatBoxes[i]),
                            if (i + 1 < allowedStatBoxes.length) ...[
                              const SizedBox(width: 10),
                              Expanded(child: allowedStatBoxes[i + 1]),
                            ] else if (allowedStatBoxes.length > 1) ...[
                              const SizedBox(width: 10),
                              const Expanded(child: SizedBox()),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 16),
              ],

              // 4. Leads List Section (from /admin/dashboard leads or /admin/leads)
              if (_isLoadingDashboardLeads ||
                  _isApplyingFilter ||
                  _hasActiveFilters ||
                  visibleDashboardLeads.isNotEmpty) ...[
                Text(
                  "Leads List (${dashboardLeads.length})",
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.poppins(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: _isDarkMode
                        ? Colors.white
                        : const Color(0xFF0F172A),
                  ),
                ),
                const SizedBox(height: 10),
                if ((_isLoadingDashboardLeads || _isApplyingFilter) &&
                    visibleDashboardLeads.isEmpty)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(vertical: 28),
                    decoration: BoxDecoration(
                      color: _isDarkMode
                          ? const Color(0xFF1E293B)
                          : Colors.white,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: _isDarkMode
                            ? const Color(0xFF334155)
                            : const Color(0xFFE2E8F0),
                      ),
                    ),
                    child: const Center(
                      child: CircularProgressIndicator(
                        strokeWidth: 2.5,
                        color: Color(0xFF0284C7),
                      ),
                    ),
                  )
                else if (visibleDashboardLeads.isEmpty && _hasActiveFilters)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                        vertical: 20, horizontal: 16),
                    decoration: BoxDecoration(
                      color: _isDarkMode
                          ? const Color(0xFF1E293B)
                          : Colors.white,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: _isDarkMode
                            ? const Color(0xFF334155)
                            : const Color(0xFFE2E8F0),
                      ),
                    ),
                    child: Center(
                      child: Text(
                        "No leads match the selected filters.",
                        style: GoogleFonts.poppins(
                          fontSize: 12,
                          color: _isDarkMode
                              ? Colors.white60
                              : const Color(0xFF64748B),
                        ),
                      ),
                    ),
                  )
                else ...[
                  ...visibleDashboardLeads.asMap().entries.map((entry) =>
                      _buildDashboardLeadCard(
                          leadsVM, entry.value, entry.key + 1)),
                  if (dashboardLeads.length > visibleDashboardLeads.length)
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: SizedBox(
                        width: double.infinity,
                        child: OutlinedButton(
                          onPressed: () => _navigateToLeads("ALL"),
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 11),
                            side: BorderSide(
                              color: _isDarkMode
                                  ? const Color(0xFF334155)
                                  : const Color(0xFFCBD5E1),
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                          child: Text(
                            "View All ${dashboardLeads.length} Leads",
                            style: GoogleFonts.poppins(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: _isDarkMode
                                  ? Colors.white
                                  : const Color(0xFF003366),
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
                const SizedBox(height: 12),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
