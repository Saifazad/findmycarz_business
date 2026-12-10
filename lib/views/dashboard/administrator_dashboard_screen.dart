import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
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
import '../widgets/app_date_picker_theme.dart';
import '../leads/leads_list_screen.dart';
import '../leads/edit_loan_lead_screen.dart';
import '../leads/insurance_leads_screen.dart';
import '../cars/cars_screen.dart';
import '../cars/my_inventory_screen.dart';
import '../cars/owner_listed_cars_screen.dart';
import '../contact/contact_screen.dart';
import '../content_management/blogs_screen.dart';
import '../user_management/users_screen.dart';
import '../administrators/administrators_screen.dart';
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

  // Pending dashboard filter inputs
  String? _selectedLeadStatus;
  String? _selectedPddDays;
  DateTime? _fromDate;
  DateTime? _toDate;

  // Applied dashboard filter values
  String? _appliedLeadStatus;
  String? _appliedPddDays;
  DateTime? _appliedFromDate;
  DateTime? _appliedToDate;

  static const List<Map<String, String>> _leadStatusOptions = [
    {'value': '', 'label': 'All Statuses'},
    {'value': 'NEW_LEAD', 'label': 'New Lead'},
    {'value': 'CONTACT_ESTABLISHED', 'label': 'Contact Established'},
    {'value': 'FOLLOW_UP', 'label': 'Follow Up'},
    {'value': 'PICK_UP', 'label': 'Pick Up'},
    {'value': 'DOC_PENDING', 'label': 'Doc Pending'},
    {'value': 'DOC_RECEIVED', 'label': 'Doc Received'},
    {'value': 'SENT_TO_BANK', 'label': 'Sent To Bank'},
    {'value': 'UNDER_PROCESS', 'label': 'Under Process'},
    {'value': 'APPROVED', 'label': 'Approved'},
    {'value': 'DISBURSED', 'label': 'Disbursed'},
    {'value': 'RTO_PROCESS', 'label': 'RTO Process'},
    {'value': 'RTO_DONE', 'label': 'RTO Done'},
    {'value': 'PAYMENT_CONFIRMATION', 'label': 'Payment Confirmation'},
    {'value': 'PAYMENT_IN_PROCESS', 'label': 'Payment In Process'},
    {'value': 'PAYMENT_DONE', 'label': 'Payment Done'},
    {'value': 'ACCOUNTS', 'label': 'Accounts'},
    {'value': 'VEHICLE_HANDOVER', 'label': 'Vehicle Handover'},
    {'value': 'PDD_PENDING', 'label': 'PDD Pending'},
    {'value': 'PDD_SUBMITTED', 'label': 'PDD Submitted'},
    {'value': 'COMPLETED', 'label': 'Completed'},
    {'value': 'CANCEL', 'label': 'Cancel'},
    {'value': 'REJECTED', 'label': 'Rejected'},
  ];

  static const List<Map<String, String>> _pddDayOptions = [
    {'value': '', 'label': 'All PDD Days'},
    {'value': '0-15', 'label': '0 - 15 Days'},
    {'value': '16-30', 'label': '16 - 30 Days'},
    {'value': '31-60', 'label': '31 - 60 Days'},
    {'value': '60+', 'label': '60+ Days'},
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final adminVM = context.read<AdministratorsViewModel>();
      final staff = widget.impersonatedAdmin ?? adminVM.impersonatedAdmin;
      if (staff != null && adminVM.impersonatedAdminModularAccess == null) {
        await adminVM.autoLogin(staff);
        if (!mounted) return;
      }
      await _refreshDashboardData();
    });
  }

  Future<void> _refreshDashboardData() async {
    final dashVM = context.read<AdminDashboardViewModel>();
    final leadsVM = context.read<LeadsViewModel>();
    await dashVM.fetchDashboardStats();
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
      _appliedFromDate != null ||
      _appliedToDate != null;

  Future<void> _pickDashboardFilterDate({required bool isFrom}) async {
    final initial = isFrom
        ? (_fromDate ?? _toDate ?? DateTime.now())
        : (_toDate ?? _fromDate ?? DateTime.now());
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
      builder: buildAppDatePickerTheme,
    );
    if (picked == null || !mounted) return;
    setState(() {
      if (isFrom) {
        _fromDate = picked;
      } else {
        _toDate = picked;
      }
    });
  }

  Future<void> _applyDashboardFilter() async {
    if (_isApplyingFilter) return;
    final dashVM = context.read<AdminDashboardViewModel>();
    final leadsVM = context.read<LeadsViewModel>();
    final dateFmt = DateFormat('yyyy-MM-dd');

    setState(() {
      _appliedLeadStatus =
          (_selectedLeadStatus == null || _selectedLeadStatus!.isEmpty)
              ? null
              : _selectedLeadStatus;
      _appliedPddDays =
          (_selectedPddDays == null || _selectedPddDays!.isEmpty)
              ? null
              : _selectedPddDays;
      _appliedFromDate = _fromDate;
      _appliedToDate = _toDate;
      _isApplyingFilter = true;
    });

    await dashVM.applyFilters(
      leadStatus: _appliedLeadStatus,
      pddDays: _appliedPddDays,
      fromDate:
          _appliedFromDate != null ? dateFmt.format(_appliedFromDate!) : null,
      toDate: _appliedToDate != null ? dateFmt.format(_appliedToDate!) : null,
    );
    if (!mounted) return;

    if (dashVM.data.recentLeads.isEmpty && !_leadsInitialized) {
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
      _fromDate = null;
      _toDate = null;
      _appliedLeadStatus = null;
      _appliedPddDays = null;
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
        switch (_appliedPddDays) {
          case '0-15':
            if (days < 0 || days > 15) return false;
            break;
          case '16-30':
            if (days < 16 || days > 30) return false;
            break;
          case '31-60':
            if (days < 31 || days > 60) return false;
            break;
          case '60+':
            if (days <= 60) return false;
            break;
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

  Widget _buildDashboardFilterCard() {
    final borderColor =
        _isDarkMode ? const Color(0xFF334155) : const Color(0xFFCBD5E1);
    final fieldBg =
        _isDarkMode ? const Color(0xFF0F172A) : const Color(0xFFFFFFFF);
    final textColor = _isDarkMode ? Colors.white : const Color(0xFF0F172A);
    final hintColor =
        _isDarkMode ? Colors.white54 : const Color(0xFF64748B);

    Widget buildDropdown({
      required String value,
      required List<Map<String, String>> items,
      required ValueChanged<String?> onChanged,
    }) {
      return Container(
        height: 38,
        padding: const EdgeInsets.symmetric(horizontal: 10),
        decoration: BoxDecoration(
          color: fieldBg,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: borderColor),
        ),
        child: DropdownButtonHideUnderline(
          child: DropdownButton<String>(
            value: value,
            isExpanded: true,
            isDense: true,
            dropdownColor:
                _isDarkMode ? const Color(0xFF1E293B) : Colors.white,
            icon: Icon(
              Icons.keyboard_arrow_down_rounded,
              size: 18,
              color: hintColor,
            ),
            style: GoogleFonts.poppins(
              fontSize: 11.5,
              fontWeight: FontWeight.w500,
              color: textColor,
            ),
            items: items.map((opt) {
              return DropdownMenuItem<String>(
                value: opt['value'] ?? '',
                child: Text(
                  opt['label'] ?? '',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.poppins(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w500,
                    color: textColor,
                  ),
                ),
              );
            }).toList(),
            onChanged: onChanged,
          ),
        ),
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
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildFilterFieldLabel(
                      icon: Icons.sell_outlined,
                      iconColor: const Color(0xFF10B981),
                      label: 'Lead Status',
                    ),
                    const SizedBox(height: 5),
                    buildDropdown(
                      value: _selectedLeadStatus ?? '',
                      items: _leadStatusOptions,
                      onChanged: (val) {
                        setState(() {
                          _selectedLeadStatus =
                              (val == null || val.isEmpty) ? null : val;
                        });
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildFilterFieldLabel(
                      icon: Icons.hourglass_empty_rounded,
                      iconColor: const Color(0xFFF59E0B),
                      label: 'PDD Pending',
                    ),
                    const SizedBox(height: 5),
                    buildDropdown(
                      value: _selectedPddDays ?? '',
                      items: _pddDayOptions,
                      onChanged: (val) {
                        setState(() {
                          _selectedPddDays =
                              (val == null || val.isEmpty) ? null : val;
                        });
                      },
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildFilterFieldLabel(
                      icon: Icons.date_range_outlined,
                      iconColor: const Color(0xFF10B981),
                      label: 'From Date',
                    ),
                    const SizedBox(height: 5),
                    buildDateBox(
                      date: _fromDate,
                      onTap: () => _pickDashboardFilterDate(isFrom: true),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildFilterFieldLabel(
                      icon: Icons.date_range_outlined,
                      iconColor: const Color(0xFF10B981),
                      label: 'To Date',
                    ),
                    const SizedBox(height: 5),
                    buildDateBox(
                      date: _toDate,
                      onTap: () => _pickDashboardFilterDate(isFrom: false),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: SizedBox(
                  height: 36,
                  child: ElevatedButton.icon(
                    onPressed: _isApplyingFilter ? null : _applyDashboardFilter,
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
                      backgroundColor: const Color(0xFF0EA5E9),
                      disabledBackgroundColor:
                          const Color(0xFF0EA5E9).withValues(alpha: 0.6),
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(horizontal: 12),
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
                    onPressed: _isApplyingFilter ? null : _resetDashboardFilter,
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
                      padding: const EdgeInsets.symmetric(horizontal: 12),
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

  VoidCallback? _mapCardOnTap(String key) {
    final k = key.toLowerCase();
    if (k.contains('owner_car') || k.contains('owner_listed')) {
      return () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const OwnerListedCarsScreen()),
          );
    }
    if (k.contains('inventory')) {
      return () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const MyInventoryScreen()),
          );
    }
    if (k.contains('car')) {
      return () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const CarsScreen()),
          );
    }
    if (k.contains('insurance')) {
      return () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const InsuranceLeadsScreen()),
          );
    }
    if (k.contains('contact')) {
      return () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const ContactScreen()),
          );
    }
    if (k.contains('login')) return () => _navigateToLeads("LOGIN");
    if (k.contains('approved')) return () => _navigateToLeads("APPROVED");
    if (k.contains('disbursed')) return () => _navigateToLeads("DISBURSED");
    if (k.contains('lead') || k.contains('rto') || k.contains('pdd')) {
      return () => _navigateToLeads("ALL");
    }
    if (k.contains('admin')) {
      return () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const AdministratorsScreen()),
          );
    }
    if (k.contains('user')) {
      return () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const UsersScreen()),
          );
    }
    return null;
  }

  Widget _buildStatBox({
    required String title,
    required String count,
    required String subtitle,
    required IconData icon,
    required Color color,
    VoidCallback? onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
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

  String _formatLeadAmount(double? amount) {
    if (amount == null || amount <= 0) return '--';
    return NumberFormat.currency(
      locale: 'en_IN',
      symbol: '₹',
      decimalDigits: 0,
    ).format(amount);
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

  Widget _buildDashboardLeadCard(LeadsViewModel leadsVM, CrmLeadModel lead) {
    final statusCol = _leadStatusColor(lead.status);
    final code = (lead.leadCode != null && lead.leadCode!.isNotEmpty)
        ? "#${lead.leadCode}"
        : "#${lead.id}";
    final customerName =
        lead.name.trim().isNotEmpty ? lead.name.trim() : 'Customer';
    final carInfo = [
      if (lead.carName != null && lead.carName!.trim().isNotEmpty)
        lead.carName!.trim(),
      if (lead.regNo != null && lead.regNo!.trim().isNotEmpty)
        lead.regNo!.trim(),
    ].join(' • ');
    final assignedLabel =
        (lead.assignedTo != null && lead.assignedTo!.trim().isNotEmpty)
            ? lead.assignedTo!.trim()
            : 'Not Assigned';

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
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
            Row(
              children: [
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
            if (carInfo.isNotEmpty) ...[
              const SizedBox(height: 6),
              Row(
                children: [
                  const Icon(Icons.directions_car_outlined,
                      size: 13, color: Color(0xFF64748B)),
                  const SizedBox(width: 5),
                  Expanded(
                    child: Text(
                      carInfo,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.poppins(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w500,
                        color: _isDarkMode
                            ? Colors.white70
                            : const Color(0xFF334155),
                      ),
                    ),
                  ),
                ],
              ),
            ],
            const SizedBox(height: 8),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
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
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          lead.type,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.poppins(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w600,
                            color: const Color(0xFF0284C7),
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          (lead.disbursedAmount != null &&
                                  lead.disbursedAmount! > 0)
                              ? "Disb: ${_formatLeadAmount(lead.disbursedAmount)}"
                              : "Req: ${_formatLeadAmount(lead.amount)}",
                          style: GoogleFonts.poppins(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: _isDarkMode
                                ? Colors.white
                                : const Color(0xFF0F172A),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          "Assigned: $assignedLabel",
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.poppins(
                            fontSize: 10.5,
                            color: const Color(0xFF64748B),
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          lead.createdAt,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.poppins(
                            fontSize: 10,
                            color: const Color(0xFF94A3B8),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                const Icon(Icons.phone_outlined,
                    size: 13, color: Color(0xFF64748B)),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    lead.phone.isNotEmpty ? lead.phone : '--',
                    style: GoogleFonts.poppins(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: _isDarkMode
                          ? Colors.white70
                          : const Color(0xFF334155),
                    ),
                  ),
                ),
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
                          ? Colors.white70
                          : const Color(0xFF94A3B8),
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                InkWell(
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => EditLoanLeadScreen(lead: lead),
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
                const SizedBox(width: 6),
                InkWell(
                  onTap: () => _showLeadHistoryDialog(lead),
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
            ),
          ],
        ),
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
    final List<CrmLeadModel> rawDashboardLeads = stats.recentLeads.isNotEmpty
        ? stats.recentLeads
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
            onTap: _mapCardOnTap(card.key),
          ),
        );
      }
    } else {
      if (canAccessCars) {
        allowedStatBoxes.add(
          _buildStatBox(
            title: "TOTAL CARS",
            count: "${stats.totalCars}",
            subtitle: "Full Fleet",
            icon: Icons.directions_car_rounded,
            color: const Color(0xFF0284C7),
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const CarsScreen()),
            ),
          ),
        );
        allowedStatBoxes.add(
          _buildStatBox(
            title: "AVAILABLE",
            count: "${stats.availableCars}",
            subtitle: "Ready for Sale",
            icon: Icons.check_circle_outline_rounded,
            color: const Color(0xFF10B981),
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const CarsScreen()),
            ),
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
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const MyInventoryScreen()),
            ),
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
            onTap: () => _navigateToLeads("ALL"),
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
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const InsuranceLeadsScreen()),
            ),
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
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const BlogsScreen()),
            ),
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
                  Navigator.pop(context);
                } else {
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
                        fontSize: 10.5,
                        color: Colors.white70,
                      ),
                    ),

                    // Quick Action Buttons (Only if permitted)
                    if (canAccessAnyLead || canAccessAnyCar) ...[
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          if (canAccessAnyLead)
                            Expanded(
                              child: ElevatedButton.icon(
                                onPressed: () => _navigateToLeads("ALL"),
                                icon: const Icon(Icons.assignment_outlined,
                                    size: 15, color: Color(0xFF003366)),
                                label: Text(
                                  "My Leads Hub",
                                  style: GoogleFonts.poppins(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w700,
                                    color: const Color(0xFF003366),
                                  ),
                                ),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.white,
                                  padding:
                                      const EdgeInsets.symmetric(vertical: 9),
                                  minimumSize: const Size(0, 38),
                                  tapTargetSize:
                                      MaterialTapTargetSize.shrinkWrap,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  elevation: 0,
                                ),
                              ),
                            ),
                          if (canAccessAnyLead && canAccessAnyCar)
                            const SizedBox(width: 10),
                          if (canAccessAnyCar)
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
                                icon: const Icon(Icons.directions_car_outlined,
                                    size: 15, color: Colors.white),
                                label: Text(
                                  "View Cars",
                                  style: GoogleFonts.poppins(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w600,
                                    color: Colors.white,
                                  ),
                                ),
                                style: OutlinedButton.styleFrom(
                                  side: const BorderSide(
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
              const SizedBox(height: 12),

              // Dashboard Filters Card
              _buildDashboardFilterCard(),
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
                    if (canAccessLoans) const SizedBox(width: 8),
                    if (canAccessLoans)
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
                  ...visibleDashboardLeads
                      .map((lead) => _buildDashboardLeadCard(leadsVM, lead)),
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
