import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../../core/constants/api_config.dart';
import '../../core/network/dio_client.dart';
import '../../models/administrator_model.dart';
import '../../models/crm_lead_model.dart';
import '../../viewmodels/admin_dashboard_viewmodel.dart';
import '../../viewmodels/administrators_viewmodel.dart';
import '../../viewmodels/leads_viewmodel.dart';
import '../leads/edit_loan_lead_screen.dart';
import '../leads/leads_list_screen.dart';
import 'add_administrator_screen.dart';

class StaffDashboardScreen extends StatefulWidget {
  final AdministratorItem admin;

  const StaffDashboardScreen({
    super.key,
    required this.admin,
  });

  @override
  State<StaffDashboardScreen> createState() => _StaffDashboardScreenState();
}

class _StaffDashboardScreenState extends State<StaffDashboardScreen> {
  final DioClient _dioClient = DioClient();
  String _selectedDealer = "All Dealers";
  List<String> _allDealers = [];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<AdminDashboardViewModel>().fetchDashboardStats();
      final leadsVm = context.read<LeadsViewModel>();
      if (leadsVm.leads.isEmpty) {
        leadsVm.fetchLeads();
      }
      _fetchAllDealers();
    });
  }

  Future<void> _fetchAllDealers() async {
    try {
      final dealers = <String>[];
      int page = 1;
      int lastPage = 1;
      do {
        final response = await _dioClient.get(
          ApiConfig.administrators,
          queryParameters: {'page': page, 'status': 1},
        );
        if (response.statusCode == 200 && response.data != null) {
          final parsed = AdministratorListResponse.fromJson(response.data);
          lastPage = parsed.pagination.lastPage;
          for (final item in parsed.data) {
            final roleName = (item.role?.name ?? '').toLowerCase();
            if (roleName.contains('dealer') && item.fullName.trim().isNotEmpty) {
              final name = item.fullName.trim();
              if (!dealers.contains(name)) {
                dealers.add(name);
              }
            }
          }
        } else {
          break;
        }
        page++;
      } while (page <= lastPage);

      if (mounted && dealers.isNotEmpty) {
        setState(() => _allDealers = dealers);
      }
    } catch (_) {}
  }

  String _initials(String name) {
    final parts =
        name.trim().split(RegExp(r'\s+')).where((e) => e.isNotEmpty).toList();
    if (parts.isEmpty) return "ST";
    if (parts.length == 1) {
      return parts[0].substring(0, parts[0].length >= 2 ? 2 : 1).toUpperCase();
    }
    return "${parts[0][0]}${parts[1][0]}".toUpperCase();
  }

  Color _statusBg(String status) {
    final s = status.toLowerCase();
    if (s.contains('disburs') ||
        s.contains('approv') ||
        s.contains('payment done')) {
      return const Color(0xFF10B981);
    }
    if (s.contains('reject') || s.contains('cancel')) {
      return const Color(0xFFEF4444);
    }
    if (s.contains('new')) {
      return const Color(0xFFF1F5F9);
    }
    return const Color(0xFFF59E0B);
  }

  Color _statusTextColor(String status) {
    final s = status.toLowerCase();
    if (s.contains('new')) {
      return const Color(0xFF475569);
    }
    return Colors.white;
  }

  Future<void> _pickDealer(List<AdministratorItem> admins) async {
    final dealers = _allDealers.isNotEmpty
        ? _allDealers
        : admins
            .where((a) =>
                (a.role?.name ?? '').toLowerCase().contains('dealer') &&
                a.fullName.trim().isNotEmpty)
            .map((a) => a.fullName.trim())
            .toSet()
            .toList();
    final allLabel = "All Dealers (${dealers.length})";
    final options = <String>[allLabel, ...dealers];
    String query = "";

    final picked = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            final rest = options.length > 1 ? options.sublist(1) : <String>[];
            final filtered = query.trim().isEmpty
                ? rest
                : rest
                    .where((d) =>
                        d.toLowerCase().contains(query.trim().toLowerCase()))
                    .toList();
            final keyboardInset = MediaQuery.of(ctx).viewInsets.bottom;
            final availableHeight =
                MediaQuery.of(ctx).size.height - keyboardInset;
            final maxH = (availableHeight * 0.55).clamp(200.0, 340.0);

            return SafeArea(
              child: Padding(
                padding: EdgeInsets.only(bottom: keyboardInset),
                child: ConstrainedBox(
                  constraints: BoxConstraints(maxHeight: maxH),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const SizedBox(height: 8),
                      Container(
                        width: 36,
                        height: 4,
                        decoration: BoxDecoration(
                          color: const Color(0xFFCBD5E1),
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                      ListTile(
                        dense: true,
                        visualDensity: const VisualDensity(vertical: -2),
                        title: Text(
                          allLabel,
                          style: GoogleFonts.poppins(
                            fontSize: 13.5,
                            fontWeight: _selectedDealer == "All Dealers"
                                ? FontWeight.w700
                                : FontWeight.w500,
                            color: _selectedDealer == "All Dealers"
                                ? const Color(0xFF0284C7)
                                : const Color(0xFF0F172A),
                          ),
                        ),
                        trailing: _selectedDealer == "All Dealers"
                            ? const Icon(Icons.check,
                                color: Color(0xFF0284C7), size: 18)
                            : null,
                        onTap: () => Navigator.pop(ctx, "All Dealers"),
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                        child: TextField(
                          onChanged: (v) => setModalState(() => query = v),
                          style: GoogleFonts.poppins(
                            fontSize: 13,
                            color: const Color(0xFF0F172A),
                          ),
                          decoration: InputDecoration(
                            hintText: "Search dealer...",
                            hintStyle: GoogleFonts.poppins(
                              fontSize: 13,
                              color: const Color(0xFF94A3B8),
                            ),
                            prefixIcon: const Icon(Icons.search,
                                size: 18, color: Color(0xFF64748B)),
                            isDense: true,
                            filled: true,
                            fillColor: const Color(0xFFF8FAFC),
                            contentPadding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 10),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10),
                              borderSide:
                                  const BorderSide(color: Color(0xFFE2E8F0)),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10),
                              borderSide:
                                  const BorderSide(color: Color(0xFFE2E8F0)),
                            ),
                          ),
                        ),
                      ),
                      Flexible(
                        child: ListView(
                          shrinkWrap: true,
                          padding: const EdgeInsets.only(bottom: 8),
                          children: filtered.map((opt) {
                            final isSel = opt == _selectedDealer;
                            return ListTile(
                              dense: true,
                              visualDensity: const VisualDensity(vertical: -2),
                              title: Text(
                                opt,
                                style: GoogleFonts.poppins(
                                  fontSize: 13,
                                  fontWeight:
                                      isSel ? FontWeight.w700 : FontWeight.w500,
                                  color: isSel
                                      ? const Color(0xFF0284C7)
                                      : const Color(0xFF0F172A),
                                ),
                              ),
                              trailing: isSel
                                  ? const Icon(Icons.check,
                                      color: Color(0xFF0284C7), size: 18)
                                  : null,
                              onTap: () => Navigator.pop(ctx, opt),
                            );
                          }).toList(),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );

    if (picked != null && mounted) {
      setState(() => _selectedDealer = picked);
    }
  }

  void _showRemarksDialog(CrmLeadModel lead) {
    final code = (lead.leadCode != null && lead.leadCode!.trim().isNotEmpty)
        ? lead.leadCode!
        : "#${lead.id}";
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        title: Text(
          "Call Logs ($code)",
          style: GoogleFonts.poppins(
            fontSize: 15,
            fontWeight: FontWeight.bold,
            color: const Color(0xFF0F172A),
          ),
        ),
        content: Text(
          (lead.remarks != null && lead.remarks!.trim().isNotEmpty)
              ? lead.remarks!
              : "No logs yet",
          style: GoogleFonts.poppins(
            fontSize: 12.5,
            color: const Color(0xFF475569),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text("Close"),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final roleName = (widget.admin.role?.name ?? '').trim().isNotEmpty
        ? widget.admin.role!.name
        : "Sales Manager";
    final displayName = widget.admin.fullName.trim().isNotEmpty
        ? widget.admin.fullName.trim()
        : widget.admin.username.trim();
    final initials = _initials(displayName);

    return Consumer3<LeadsViewModel, AdministratorsViewModel,
        AdminDashboardViewModel>(
      builder: (context, leadsVm, adminVm, dashVm, _) {
        final dashStats = dashVm.data;
        final dealerNamesCount = _allDealers.isNotEmpty
            ? _allDealers.length
            : adminVm.administrators
                .where((a) =>
                    (a.role?.name ?? '').toLowerCase().contains('dealer') &&
                    a.fullName.trim().isNotEmpty)
                .length;
        final recentLeads = _selectedDealer == "All Dealers"
            ? leadsVm.leads
            : leadsVm.leads.where((l) {
                final q = _selectedDealer.toLowerCase();
                return (l.assignedTo ?? '').toLowerCase().contains(q) ||
                    (l.sourcingManager ?? '').toLowerCase().contains(q);
              }).toList();

        return PopScope(
          canPop: false,
          child: Scaffold(
            backgroundColor: const Color(0xFFF4F6FA),
            body: SafeArea(
              child: Column(
                children: [
                  // ================= TOP HEADER =================
                  Container(
                    width: double.infinity,
                    color: Colors.white,
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Container(
                          width: 36,
                          height: 36,
                          decoration: BoxDecoration(
                            color: const Color(0xFFECFDF5),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Icon(
                            Icons.work_outline_rounded,
                            size: 19,
                            color: Color(0xFF10B981),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                "Management Dashboard",
                                style: GoogleFonts.poppins(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                  color: const Color(0xFF0F172A),
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                "Welcome back, $displayName!",
                                style: GoogleFonts.poppins(
                                  fontSize: 12,
                                  color: const Color(0xFF64748B),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 10),
                        PopupMenuButton<String>(
                          offset: const Offset(0, 44),
                          color: Colors.white,
                          elevation: 6,
                          constraints: const BoxConstraints(
                              minWidth: 220, maxWidth: 250),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                            side: const BorderSide(color: Color(0xFFE2E8F0)),
                          ),
                          onSelected: (val) {
                            if (val == 'profile') {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => AddAdministratorScreen(
                                    initialAdmin: widget.admin,
                                  ),
                                ),
                              );
                            } else if (val == 'logout') {
                              adminVm.exitAutoLogin();
                              Navigator.pop(context);
                            }
                          },
                          itemBuilder: (ctx) => [
                            PopupMenuItem<String>(
                              enabled: false,
                              padding: EdgeInsets.zero,
                              child: Container(
                                width: double.infinity,
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 14, vertical: 10),
                                color: const Color(0xFFF8FAFC),
                                child: Row(
                                  children: [
                                    CircleAvatar(
                                      radius: 17,
                                      backgroundColor: const Color(0xFF0284C7),
                                      child: Text(
                                        initials,
                                        style: GoogleFonts.poppins(
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.bold,
                                          color: Colors.white,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Text(
                                            displayName,
                                            style: GoogleFonts.poppins(
                                              fontSize: 13,
                                              fontWeight: FontWeight.w600,
                                              color: const Color(0xFF0F172A),
                                            ),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                          Text(
                                            roleName,
                                            style: GoogleFonts.poppins(
                                              fontSize: 11,
                                              color: const Color(0xFF64748B),
                                            ),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            const PopupMenuDivider(height: 1),
                            PopupMenuItem<String>(
                              enabled: false,
                              height: 28,
                              padding: const EdgeInsets.fromLTRB(14, 6, 14, 2),
                              child: Text(
                                "Account",
                                style: GoogleFonts.poppins(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w500,
                                  color: const Color(0xFF64748B),
                                ),
                              ),
                            ),
                            PopupMenuItem<String>(
                              value: 'profile',
                              height: 40,
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 14),
                              child: Row(
                                children: [
                                  const Icon(Icons.person_outline_rounded,
                                      size: 18, color: Color(0xFF334155)),
                                  const SizedBox(width: 10),
                                  Text(
                                    "Profile",
                                    style: GoogleFonts.poppins(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w500,
                                      color: const Color(0xFF0F172A),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const PopupMenuDivider(height: 1),
                            PopupMenuItem<String>(
                              value: 'logout',
                              height: 42,
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 14),
                              child: Row(
                                children: [
                                  const Icon(Icons.power_settings_new_rounded,
                                      size: 18, color: Color(0xFFEF4444)),
                                  const SizedBox(width: 10),
                                  Text(
                                    "Logout",
                                    style: GoogleFonts.poppins(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w500,
                                      color: const Color(0xFFEF4444),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                          child: CircleAvatar(
                            radius: 18,
                            backgroundColor: const Color(0xFF0284C7),
                            child: Text(
                              initials,
                              style: GoogleFonts.poppins(
                                fontSize: 12.5,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  // ================= BODY =================
                  Expanded(
                    child: RefreshIndicator(
                      onRefresh: () async {
                        await Future.wait([
                          dashVm.fetchDashboardStats(),
                          leadsVm.fetchLeads(),
                        ]);
                      },
                      child: ListView(
                        padding: const EdgeInsets.all(14),
                        children: [
                          // 1. 4 KPI Metric Cards
                          Row(
                            children: [
                              Expanded(
                                child: _buildKpiCard(
                                  title: "Total Leads",
                                  value: "${dashStats.totalLeads}",
                                  icon: Icons.work_outline_rounded,
                                  iconColor: const Color(0xFF3B82F6),
                                  iconBg: const Color(0xFFEFF6FF),
                                  valueColor: const Color(0xFF059669),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: _buildKpiCard(
                                  title: "Files in Login",
                                  value: "${dashStats.totalLogins}",
                                  icon: Icons.send_outlined,
                                  iconColor: const Color(0xFF0284C7),
                                  iconBg: const Color(0xFFF0F9FF),
                                  valueColor: const Color(0xFF0284C7),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              Expanded(
                                child: _buildKpiCard(
                                  title: "Disbursed Leads",
                                  value: "${dashStats.totalDisbursed}",
                                  icon: Icons.monetization_on_outlined,
                                  iconColor: const Color(0xFF10B981),
                                  iconBg: const Color(0xFFECFDF5),
                                  valueColor: const Color(0xFF10B981),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: _buildKpiCard(
                                  title: "Total Cars",
                                  value: "${dashStats.totalCars}",
                                  icon: Icons.directions_car_outlined,
                                  iconColor: const Color(0xFFF59E0B),
                                  iconBg: const Color(0xFFFFFBEB),
                                  valueColor: const Color(0xFF0F172A),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),

                          // 2. Recent Leads Section (Matching First Image)
                          Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(14),
                              border:
                                  Border.all(color: const Color(0xFFE2E8F0)),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    const Icon(Icons.work_outline_rounded,
                                        size: 16, color: Color(0xFF10B981)),
                                    const SizedBox(width: 6),
                                    Expanded(
                                      child: Text(
                                        "Recent Leads",
                                        style: GoogleFonts.poppins(
                                          fontSize: 14.5,
                                          fontWeight: FontWeight.bold,
                                          color: const Color(0xFF0F172A),
                                        ),
                                      ),
                                    ),
                                    ElevatedButton.icon(
                                      onPressed: () {
                                        Navigator.push(
                                          context,
                                          MaterialPageRoute(
                                            builder: (_) =>
                                                const LeadsListScreen(),
                                          ),
                                        );
                                      },
                                      icon: const Icon(Icons.list_alt_rounded,
                                          size: 14, color: Colors.white),
                                      label: Text(
                                        "View All Leads",
                                        style: GoogleFonts.poppins(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w600,
                                          color: Colors.white,
                                        ),
                                      ),
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor:
                                            const Color(0xFF0284C7),
                                        elevation: 0,
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 10, vertical: 8),
                                        minimumSize: Size.zero,
                                        tapTargetSize:
                                            MaterialTapTargetSize.shrinkWrap,
                                        shape: RoundedRectangleBorder(
                                          borderRadius:
                                              BorderRadius.circular(8),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 10),

                                // Dealer Filter Row
                                InkWell(
                                  onTap: () =>
                                      _pickDealer(adminVm.administrators),
                                  borderRadius: BorderRadius.circular(8),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 10, vertical: 8),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFFAFAFA),
                                      borderRadius: BorderRadius.circular(8),
                                      border: Border.all(
                                          color: const Color(0xFFE2E8F0)),
                                    ),
                                    child: Row(
                                      children: [
                                        const Icon(Icons.filter_alt_outlined,
                                            size: 13, color: Color(0xFF10B981)),
                                        const SizedBox(width: 6),
                                        Text(
                                          "Dealer: ",
                                          style: GoogleFonts.poppins(
                                            fontSize: 11,
                                            color: const Color(0xFF64748B),
                                          ),
                                        ),
                                        Expanded(
                                          child: Text(
                                            _selectedDealer == "All Dealers"
                                                ? "All Dealers ($dealerNamesCount)"
                                                : _selectedDealer,
                                            style: GoogleFonts.poppins(
                                              fontSize: 11.5,
                                              fontWeight: FontWeight.w500,
                                              color: const Color(0xFF0F172A),
                                            ),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                        const Icon(
                                            Icons.keyboard_arrow_down_rounded,
                                            size: 16,
                                            color: Color(0xFF64748B)),
                                      ],
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 12),
                                const Divider(
                                    height: 1, color: Color(0xFFF1F5F9)),
                                const SizedBox(height: 12),

                                // Recent Leads List (from API)
                                if (leadsVm.isLoading && leadsVm.leads.isEmpty)
                                  const Padding(
                                    padding: EdgeInsets.symmetric(vertical: 30),
                                    child: Center(
                                        child: CircularProgressIndicator()),
                                  )
                                else if (recentLeads.isEmpty)
                                  Padding(
                                    padding: const EdgeInsets.symmetric(
                                        vertical: 24),
                                    child: Center(
                                      child: Text(
                                        "No leads found",
                                        style: GoogleFonts.poppins(
                                          fontSize: 12.5,
                                          color: const Color(0xFF64748B),
                                        ),
                                      ),
                                    ),
                                  )
                                else
                                  ...List.generate(
                                    recentLeads.length > 20
                                        ? 20
                                        : recentLeads.length,
                                    (index) => _buildRecentLeadCard(
                                      recentLeads[index],
                                      index + 1,
                                      leadsVm,
                                    ),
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
          ),
        );
      },
    );
  }

  Widget _buildRecentLeadCard(
      CrmLeadModel lead, int index, LeadsViewModel leadsVm) {
    final code = (lead.leadCode != null && lead.leadCode!.trim().isNotEmpty)
        ? (lead.leadCode!.startsWith('#') ? lead.leadCode! : '#${lead.leadCode}')
        : '#${lead.id}';
    final hasCar = (lead.carName != null && lead.carName!.trim().isNotEmpty) ||
        (lead.regNo != null && lead.regNo!.trim().isNotEmpty);
    final sm = (lead.sourcingManager != null &&
            lead.sourcingManager!.trim().isNotEmpty)
        ? lead.sourcingManager!.trim()
        : null;
    final assigned =
        (lead.assignedTo != null && lead.assignedTo!.trim().isNotEmpty)
            ? lead.assignedTo!.trim()
            : "Unassigned";
    final isUnassigned = assigned == "Unassigned";
    final source =
        lead.leadSource.trim().isNotEmpty ? lead.leadSource.trim() : "N/A";
    final logs = (lead.remarks != null && lead.remarks!.trim().isNotEmpty)
        ? lead.remarks!.trim()
        : "No logs yet";

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFFAFAFA),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Row 1: #1 #000104 + Status
          Row(
            children: [
              Text(
                "#$index",
                style: GoogleFonts.poppins(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  color: const Color(0xFF64748B),
                ),
              ),
              const SizedBox(width: 6),
              Text(
                code,
                style: GoogleFonts.poppins(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: const Color(0xFF059669),
                ),
              ),
              const Spacer(),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                decoration: BoxDecoration(
                  color: _statusBg(lead.status),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  lead.status,
                  style: GoogleFonts.poppins(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w600,
                    color: _statusTextColor(lead.status),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),

          // Row 2: Name : Phone + × icon
          Row(
            children: [
              Flexible(
                child: Text(
                  "${lead.name} : ${lead.phone.isNotEmpty ? lead.phone : 'N/A'}",
                  style: GoogleFonts.poppins(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: const Color(0xFF0F172A),
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 6),
              Container(
                width: 15,
                height: 15,
                decoration: const BoxDecoration(
                  color: Color(0xFFFEE2E2),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.close,
                    size: 10, color: Color(0xFFEF4444)),
              ),
            ],
          ),

          // Row 3: Car Name & RC Box
          if (hasCar) ...[
            const SizedBox(height: 8),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
              decoration: BoxDecoration(
                color: const Color(0xFFF1F5F9),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (lead.carName != null && lead.carName!.trim().isNotEmpty)
                    Row(
                      children: [
                        const Icon(Icons.directions_car_outlined,
                            size: 13, color: Color(0xFF475569)),
                        const SizedBox(width: 5),
                        Expanded(
                          child: Text(
                            lead.carName!,
                            style: GoogleFonts.poppins(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: const Color(0xFF0F172A),
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  if (lead.regNo != null && lead.regNo!.trim().isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 7, vertical: 2),
                      decoration: BoxDecoration(
                        color: const Color(0xFF0F172A),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        "RC: ${lead.regNo!}",
                        style: GoogleFonts.poppins(
                          fontSize: 9.5,
                          fontWeight: FontWeight.w600,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
          const SizedBox(height: 6),

          // Row 4: SM & Dealer
          if (sm != null)
            Text(
              "SM: $sm",
              style: GoogleFonts.poppins(
                fontSize: 11,
                fontWeight: FontWeight.w500,
                color: const Color(0xFF334155),
              ),
            ),
          Text(
            "Dealer: N/A",
            style: GoogleFonts.poppins(
              fontSize: 11,
              color: const Color(0xFF64748B),
            ),
          ),
          const SizedBox(height: 8),

          // Row 5: Type & Source + Assigned To
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: const Color(0xFFEFF6FF),
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: const Color(0xFFBFDBFE)),
                ),
                child: Text(
                  lead.type,
                  style: GoogleFonts.poppins(
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    color: const Color(0xFF2563EB),
                  ),
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: isUnassigned
                      ? const Color(0xFFFEF2F2)
                      : const Color(0xFFF0FDF4),
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(
                    color: isUnassigned
                        ? const Color(0xFFFECACA)
                        : const Color(0xFFBBF7D0),
                  ),
                ),
                child: Text(
                  assigned,
                  style: GoogleFonts.poppins(
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    color: isUnassigned
                        ? const Color(0xFFDC2626)
                        : const Color(0xFF059669),
                  ),
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: const Color(0xFFF1F5F9),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  source,
                  style: GoogleFonts.poppins(
                    fontSize: 10,
                    fontWeight: FontWeight.w500,
                    color: const Color(0xFF64748B),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          const Divider(height: 1, color: Color(0xFFE2E8F0)),
          const SizedBox(height: 8),

          // Row 6: Call Logs + Updated + Action Buttons
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "Logs: $logs",
                      style: GoogleFonts.poppins(
                        fontSize: 10.5,
                        color: const Color(0xFF64748B),
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    Text(
                      "Updated: ${lead.createdAt}",
                      style: GoogleFonts.poppins(
                        fontSize: 10.5,
                        color: const Color(0xFF94A3B8),
                      ),
                    ),
                  ],
                ),
              ),
              InkWell(
                onTap: () => _showRemarksDialog(lead),
                borderRadius: BorderRadius.circular(6),
                child: Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: const Color(0xFFEEF2FF),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: const Icon(Icons.history_rounded,
                      size: 15, color: Color(0xFF4F46E5)),
                ),
              ),
              const SizedBox(width: 6),
              InkWell(
                onTap: () async {
                  final updated = await Navigator.push<bool>(
                    context,
                    MaterialPageRoute(
                      builder: (_) => EditLoanLeadScreen(lead: lead),
                    ),
                  );
                  if (updated == true && mounted) {
                    leadsVm.fetchLeads();
                  }
                },
                borderRadius: BorderRadius.circular(6),
                child: Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFEFCE8),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: const Icon(Icons.edit_outlined,
                      size: 15, color: Color(0xFFD97706)),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildKpiCard({
    required String title,
    required String value,
    required IconData icon,
    required Color iconColor,
    required Color iconBg,
    required Color valueColor,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 19,
            backgroundColor: iconBg,
            child: Icon(icon, size: 18, color: iconColor),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: GoogleFonts.poppins(
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                    color: const Color(0xFF64748B),
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: GoogleFonts.poppins(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: valueColor,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
