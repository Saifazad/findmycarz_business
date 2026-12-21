import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/constants/api_config.dart';
import '../../core/network/dio_client.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/rbac_helper.dart';
import '../administrators/modals/document_viewer_modal.dart';
import '../../models/crm_lead_model.dart';
import '../../viewmodels/auth_viewmodel.dart';
import '../../viewmodels/leads_viewmodel.dart';
import '../../viewmodels/theme_viewmodel.dart';
import 'create_loan_lead_screen.dart';
import 'edit_loan_lead_screen.dart';
import 'lead_documents_screen.dart';
import 'lead_timeline_screen.dart';

class LoginLeadsScreen extends StatefulWidget {
  final String loanType;
  final bool loggedInOnly;
  final String? month;

  const LoginLeadsScreen({
    super.key,
    this.loanType = "Used Car Loan",
    this.loggedInOnly = true,
    this.month,
  });

  @override
  State<LoginLeadsScreen> createState() => _LoginLeadsScreenState();
}

class _LoginLeadsScreenState extends State<LoginLeadsScreen> {
  final TextEditingController _searchController = TextEditingController();
  final Set<String> _selectedIds = {};
  final Set<String> _expandedLeadKeys = {};
  String _searchQuery = "";
  String _activeChip = "all"; // "all", "running", "unassigned"

  String? _apiTypeParam(String loanType) {
    final t = loanType.trim().toLowerCase();
    if (t.isEmpty || t == "all") return null;
    if (t.contains("used car")) return "USED_CAR_LOAN";
    if (t.contains("new car")) return "NEW_CAR_LOAN";
    if (t.contains("bt") || t.contains("top")) return "BT_TOPUP_LOAN";
    if (t.contains("refinance")) return "CAR_LOAN_REFINANCE";
    if (t.contains("personal")) return "PERSONAL_LOAN";
    if (t.contains("business")) return "BUSINESS_LOAN";
    if (t.contains("home")) return "HOME_LOAN";
    if (t.contains("property") || t.contains("lap")) {
      return "LOAN_AGAINST_PROPERTIES";
    }
    return null;
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        context
            .read<LeadsViewModel>()
            .fetchLeads(
                type: _apiTypeParam(widget.loanType), month: widget.month);
      }
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  bool _matchesCategory(CrmLeadModel lead) {
    final t = widget.loanType.trim().toLowerCase();
    if (t.isEmpty || t == "all") return true;
    final raw = lead.rawLoanType.toLowerCase();
    final label = lead.type.toLowerCase();
    if (t.contains("used car")) {
      return raw == "used_car_loan" || label.contains("used car");
    }
    if (t.contains("new car")) {
      return raw == "new_car_loan" || label.contains("new car");
    }
    if (t.contains("bt") || t.contains("top")) {
      return raw == "bt_topup_loan" || label.contains("bt");
    }
    if (t.contains("refinance")) {
      return raw == "car_loan_refinance" || label.contains("refinance");
    }
    if (t.contains("personal")) {
      return raw == "personal_loan" || label.contains("personal");
    }
    if (t.contains("business")) {
      return raw == "business_loan" || label.contains("business");
    }
    if (t.contains("home")) {
      return raw == "home_loan" || label.contains("home");
    }
    if (t.contains("property") || t.contains("lap")) {
      return raw.contains("property") ||
          raw.contains("properties") ||
          label.contains("property");
    }
    return label.contains(t) || raw.contains(t);
  }

  bool _isLoggedInLead(CrmLeadModel lead) {
    final rs = lead.rawStatus.toUpperCase();
    final s = lead.status.toLowerCase();
    return rs == 'UNDER_PROCESS' ||
        rs == 'SENT_TO_BANK' ||
        rs == 'LOGIN' ||
        s.contains('login') ||
        s.contains('sent to bank') ||
        s.contains('under process');
  }

  bool _isRunningRto(CrmLeadModel lead) {
    final rs = lead.rawStatus.toUpperCase();
    final s = lead.status.toLowerCase();
    if (rs == 'RTO_PROCESS' || s.contains('rto process')) return true;
    return rs.contains('RTO') &&
        !rs.contains('DONE') &&
        !rs.contains('COMPLETE') &&
        !rs.contains('CANCEL') &&
        !rs.contains('REJECT');
  }

  bool _isUnassigned(CrmLeadModel lead) {
    return lead.assignedTo == null || lead.assignedTo!.trim().isEmpty;
  }

  List<CrmLeadModel> _filterLeads(List<CrmLeadModel> all) {
    final categoryList = all.where(_matchesCategory).toList();
    List<CrmLeadModel> list;
    if (_activeChip == "running") {
      list = categoryList.where(_isRunningRto).toList();
    } else if (_activeChip == "unassigned") {
      list = categoryList
          .where((l) => _isRunningRto(l) && _isUnassigned(l))
          .toList();
    } else {
      list = widget.loggedInOnly
          ? categoryList.where(_isLoggedInLead).toList()
          : categoryList;
    }
    if (_searchQuery.trim().isNotEmpty) {
      final q = _searchQuery.trim().toLowerCase();
      list = list.where((l) {
        return (l.leadCode ?? l.id).toLowerCase().contains(q) ||
            l.name.toLowerCase().contains(q) ||
            l.phone.toLowerCase().contains(q) ||
            (l.email ?? '').toLowerCase().contains(q) ||
            l.type.toLowerCase().contains(q) ||
            l.status.toLowerCase().contains(q);
      }).toList();
    }
    return list;
  }

  String _formatIndianNumber(String digits) {
    if (digits.length <= 3) return digits;
    final last3 = digits.substring(digits.length - 3);
    var rest = digits.substring(0, digits.length - 3);
    final parts = <String>[];
    while (rest.length > 2) {
      parts.insert(0, rest.substring(rest.length - 2));
      rest = rest.substring(0, rest.length - 2);
    }
    if (rest.isNotEmpty) parts.insert(0, rest);
    return "${parts.join(',')},$last3";
  }

  String _formatCurrency(double? value, {bool decimals = false}) {
    final amount = value ?? 0;
    final intVal = amount.round();
    final formatted = _formatIndianNumber(intVal.toString());
    return decimals ? "₹$formatted.00" : "₹$formatted";
  }

  Future<void> _exportRtoCsv(LeadsViewModel vm) async {
    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          "Exporting leads CSV...",
          style: GoogleFonts.poppins(fontSize: 12.5),
        ),
        backgroundColor: const Color(0xFF003366),
        duration: const Duration(seconds: 15),
      ),
    );

    try {
      final result = await vm.exportRtoLeads();
      if (!mounted) return;
      messenger.hideCurrentSnackBar();

      if (result != null && result.startsWith('http')) {
        await DocumentViewerModal.openUrl(
          context,
          result,
          mode: LaunchMode.externalApplication,
        );
      } else if (result != null && result.startsWith('file://')) {
        final path = result.replaceFirst('file://', '');
        final file = File(path);
        if (await file.exists()) {
          final bytes = await file.readAsBytes();
          final fileName = path.split(Platform.pathSeparator).last;
          final savedPath = await FilePicker.saveFile(
            dialogTitle: 'Save Leads Export',
            fileName: fileName,
            bytes: bytes,
          );
          if (savedPath != null && mounted) {
            _showActionMessage('File saved successfully');
          }
        } else if (mounted) {
          _showActionMessage('Exported file not found');
        }
      } else if (mounted) {
        _showActionMessage('Export failed: no file returned');
      }
    } catch (e) {
      if (!mounted) return;
      messenger.hideCurrentSnackBar();
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            e.toString().replaceFirst('Exception: ', ''),
            style: GoogleFonts.poppins(fontSize: 12.5),
          ),
          backgroundColor: Colors.redAccent,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  void _showActionMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message, style: GoogleFonts.poppins(fontSize: 12.5)),
        backgroundColor: const Color(0xFF0284C7),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  void _showRemarksDialog(CrmLeadModel lead) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: ctx.cardBg,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        title: Text(
          "Lead Notes (${lead.leadCode ?? '#${lead.id}'})",
          style: GoogleFonts.poppins(
            fontSize: 15,
            fontWeight: FontWeight.bold,
            color: ctx.textPrimary,
          ),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              lead.name,
              style: GoogleFonts.poppins(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: ctx.textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              (lead.remarks != null && lead.remarks!.trim().isNotEmpty)
                  ? lead.remarks!
                  : "No remarks added yet.",
              style: GoogleFonts.poppins(
                fontSize: 12.5,
                color: ctx.textSecondary,
              ),
            ),
          ],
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
    context.watch<ThemeViewModel>();
    return Consumer<LeadsViewModel>(
      builder: (context, vm, _) {
        final categoryLeads = vm.leads.where(_matchesCategory).toList();
        final leads = _filterLeads(vm.leads);

        final totalCount = vm.summaryTotalLeads > 0
            ? vm.summaryTotalLeads
            : categoryLeads.length;
        final newCount = vm.summaryNewLeads > 0
            ? vm.summaryNewLeads
            : categoryLeads.where((l) {
                final rs = l.rawStatus.toUpperCase();
                return rs == 'NEW_LEAD' || rs == 'NEW';
              }).length;
        final pipelineCount = vm.summaryTotalLeads > 0
            ? vm.summaryInPipeline
            : categoryLeads.where((l) {
                final rs = l.rawStatus.toUpperCase();
                return rs != 'NEW_LEAD' && rs != 'NEW' && rs != 'DISBURSED';
              }).length;

        final allRunningLeads = vm.leads.where(_isRunningRto).toList();
        final runningCount = vm.summaryRunningCases > 0
            ? vm.summaryRunningCases
            : allRunningLeads.length;
        final unassignedCount = vm.summaryUnassignedRunning > 0
            ? vm.summaryUnassignedRunning
            : allRunningLeads.where(_isUnassigned).length;

        return Scaffold(
          backgroundColor: context.scaffoldBg,
          body: SafeArea(
            child: Column(
              children: [
                // ================= TOP HEADER =================
                Container(
                  width: double.infinity,
                  color: context.appBarBg,
                  padding: const EdgeInsets.fromLTRB(12, 10, 14, 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          InkWell(
                            onTap: () => Navigator.pop(context),
                            borderRadius: BorderRadius.circular(8),
                            child: Padding(
                              padding: const EdgeInsets.all(4),
                              child: Icon(
                                Icons.arrow_back_ios_new_rounded,
                                size: 18,
                                color: context.textPrimary,
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            widget.loggedInOnly
                                ? "Login Leads"
                                : "${widget.loanType} Leads",
                            style: GoogleFonts.poppins(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: context.textPrimary,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),

                      // Pills Row: Showing | Export RTO Cases | Hub
                      Row(
                        children: [
                          Expanded(
                            flex: 2,
                            child: Container(
                              height: 34,
                              alignment: Alignment.center,
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 8),
                              decoration: BoxDecoration(
                                color: context.isDark
                                    ? const Color(0xFF1E3A8A)
                                        .withValues(alpha: 0.35)
                                    : const Color(0xFFEFF6FF),
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(
                                  color: context.isDark
                                      ? const Color(0xFF3B82F6)
                                          .withValues(alpha: 0.5)
                                      : const Color(0xFFBFDBFE),
                                ),
                              ),
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(
                                  "${leads.length} Showing",
                                  style: GoogleFonts.poppins(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                    color: context.isDark
                                        ? const Color(0xFF93C5FD)
                                        : const Color(0xFF1D4ED8),
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            flex: 4,
                            child: InkWell(
                              onTap: () => _exportRtoCsv(vm),
                              borderRadius: BorderRadius.circular(20),
                              child: Container(
                                height: 34,
                                alignment: Alignment.center,
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 10),
                                decoration: BoxDecoration(
                                  color: const Color(0xFF10B981),
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const Icon(
                                        Icons.description_outlined,
                                        size: 13,
                                        color: Colors.white,
                                      ),
                                      const SizedBox(width: 5),
                                      Text(
                                        "Export RTO Cases",
                                        style: GoogleFonts.poppins(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w600,
                                          color: Colors.white,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            flex: 2,
                            child: InkWell(
                              onTap: () => Navigator.pop(context),
                              borderRadius: BorderRadius.circular(20),
                              child: Container(
                                height: 34,
                                alignment: Alignment.center,
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 8),
                                decoration: BoxDecoration(
                                  color: const Color(0xFF003366),
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const Icon(
                                        Icons.grid_view_rounded,
                                        size: 13,
                                        color: Colors.white,
                                      ),
                                      const SizedBox(width: 5),
                                      Text(
                                        "Hub",
                                        style: GoogleFonts.poppins(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w600,
                                          color: Colors.white,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),

                      // Summary Strip: Total | New | In Pipeline
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 8),
                        decoration: BoxDecoration(
                          color: context.surfaceBg,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: context.borderColor),
                        ),
                        child: SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Row(
                            children: [
                              _buildStatText(
                                  "Total: ", "$totalCount", context.textPrimary),
                              Container(
                                margin: const EdgeInsets.symmetric(horizontal: 8),
                                width: 1,
                                height: 14,
                                color: context.borderColor,
                              ),
                              _buildStatText(
                                  "New: ", "$newCount", const Color(0xFF10B981)),
                              Container(
                                margin: const EdgeInsets.symmetric(horizontal: 8),
                                width: 1,
                                height: 14,
                                color: context.borderColor,
                              ),
                              _buildStatText("In Pipeline: ", "$pipelineCount",
                                  const Color(0xFFF59E0B)),
                              Container(
                                margin: const EdgeInsets.symmetric(horizontal: 8),
                                width: 1,
                                height: 14,
                                color: context.borderColor,
                              ),
                              _buildStatText(
                                "Disbursed: ",
                                _formatCurrency(
                                  vm.summaryTotalLeads > 0
                                      ? vm.summaryDisbursedAmount
                                      : categoryLeads.fold<double>(
                                          0,
                                          (sum, l) =>
                                              sum + (l.disbursedAmount ?? 0),
                                        ),
                                  decimals: true,
                                ),
                                const Color(0xFF10B981),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                // ================= SEARCH + FILTER CHIPS =================
                Padding(
                  padding: const EdgeInsets.fromLTRB(14, 12, 14, 8),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Container(
                              height: 40,
                              decoration: BoxDecoration(
                                color: context.cardBg,
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(color: context.borderColor),
                              ),
                              child: TextField(
                                controller: _searchController,
                                onChanged: (v) =>
                                    setState(() => _searchQuery = v),
                                style: GoogleFonts.poppins(
                                  fontSize: 12,
                                  color: context.textPrimary,
                                ),
                                decoration: InputDecoration(
                                  hintText:
                                      "Search leads by name, phone or ID...",
                                  hintStyle: GoogleFonts.poppins(
                                    fontSize: 11.5,
                                    color: context.textMuted,
                                  ),
                                  border: InputBorder.none,
                                  isDense: true,
                                  contentPadding: const EdgeInsets.symmetric(
                                      horizontal: 16, vertical: 10),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          InkWell(
                            onTap: () => _exportRtoCsv(vm),
                            borderRadius: BorderRadius.circular(20),
                            child: Container(
                              height: 40,
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 14),
                              decoration: BoxDecoration(
                                color: context.cardBg,
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(color: context.borderColor),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.download_outlined,
                                    size: 14,
                                    color: context.textSecondary,
                                  ),
                                  const SizedBox(width: 5),
                                  Text(
                                    "CSV",
                                    style: GoogleFonts.poppins(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      color: context.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),

                      // Running Cases | Unassigned
                      Row(
                        children: [
                          Expanded(
                            child: InkWell(
                              onTap: () => setState(() {
                                _activeChip = _activeChip == "running"
                                    ? "all"
                                    : "running";
                              }),
                              borderRadius: BorderRadius.circular(20),
                              child: Container(
                                height: 36,
                                alignment: Alignment.center,
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 12),
                                decoration: BoxDecoration(
                                  color: _activeChip == "running"
                                      ? const Color(0xFF10B981)
                                      : context.cardBg,
                                  borderRadius: BorderRadius.circular(20),
                                  border: Border.all(
                                    color: const Color(0xFF10B981),
                                  ),
                                ),
                                child: FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        Icons.check_circle_outline,
                                        size: 14,
                                        color: _activeChip == "running"
                                            ? Colors.white
                                            : const Color(0xFF10B981),
                                      ),
                                      const SizedBox(width: 6),
                                      Text(
                                        "Running Cases: $runningCount",
                                        style: GoogleFonts.poppins(
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.w600,
                                          color: _activeChip == "running"
                                              ? Colors.white
                                              : const Color(0xFF10B981),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: InkWell(
                              onTap: () => setState(() {
                                _activeChip = _activeChip == "unassigned"
                                    ? "all"
                                    : "unassigned";
                              }),
                              borderRadius: BorderRadius.circular(20),
                              child: Container(
                                height: 36,
                                alignment: Alignment.center,
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 12),
                                decoration: BoxDecoration(
                                  color: _activeChip == "unassigned"
                                      ? const Color(0xFFDC2626)
                                      : const Color(0xFFFEF2F2),
                                  borderRadius: BorderRadius.circular(20),
                                  border: Border.all(
                                      color: const Color(0xFFFECACA)),
                                ),
                                child: FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        Icons.warning_amber_rounded,
                                        size: 14,
                                        color: _activeChip == "unassigned"
                                            ? Colors.white
                                            : const Color(0xFFDC2626),
                                      ),
                                      const SizedBox(width: 6),
                                      Text(
                                        "Unassigned: $unassignedCount",
                                        style: GoogleFonts.poppins(
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.w600,
                                          color: _activeChip == "unassigned"
                                              ? Colors.white
                                              : const Color(0xFFDC2626),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                // ================= LEAD CARDS LIST =================
                Expanded(
                  child: vm.isLoading && vm.leads.isEmpty
                      ? const Center(child: CircularProgressIndicator())
                      : vm.errorMessage != null && vm.leads.isEmpty
                          ? Center(
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    vm.errorMessage!,
                                    textAlign: TextAlign.center,
                                    style: GoogleFonts.poppins(
                                      fontSize: 13,
                                      color: const Color(0xFFDC2626),
                                    ),
                                  ),
                                  const SizedBox(height: 10),
                                  ElevatedButton(
                                    onPressed: () => vm.fetchLeads(
                                        type: _apiTypeParam(widget.loanType),
                                        month: widget.month,
                                        forceRefresh: true),
                                    child: const Text("Retry"),
                                  ),
                                ],
                              ),
                            )
                          : RefreshIndicator(
                              onRefresh: () => vm.fetchLeads(
                                  type: _apiTypeParam(widget.loanType),
                                  month: widget.month,
                                  forceRefresh: true),
                              child: leads.isEmpty
                                  ? ListView(
                                      children: [
                                        const SizedBox(height: 80),
                                        Center(
                                          child: Text(
                                            "No login leads found",
                                            style: GoogleFonts.poppins(
                                              fontSize: 13,
                                              color: const Color(0xFF64748B),
                                            ),
                                          ),
                                        ),
                                      ],
                                    )
                                  : ListView.builder(
                                      padding: const EdgeInsets.fromLTRB(
                                          14, 4, 14, 90),
                                      itemCount: leads.length,
                                      itemBuilder: (context, i) =>
                                          _buildLeadCard(leads[i], i + 1, vm),
                                    ),
                            ),
                ),
              ],
            ),
          ),
          floatingActionButton: RbacHelper.hasActionAccess(
                  context, 'leads', 'create',
                  listen: true)
              ? FloatingActionButton.extended(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const CreateLoanLeadScreen(),
                      ),
                    );
                  },
                  backgroundColor: const Color(0xFF0284C7),
                  elevation: 3,
                  icon: const Icon(Icons.add, color: Colors.white, size: 18),
                  label: Text(
                    "Create Lead",
                    style: GoogleFonts.poppins(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                    ),
                  ),
                )
              : null,
        );
      },
    );
  }

  Color _statusColor(String status) {
    final s = status.toLowerCase();
    if (s.contains('disburs') ||
        s.contains('approv') ||
        s.contains('payment done')) {
      return const Color(0xFF059669);
    }
    if (s.contains('reject') || s.contains('cancel')) {
      return const Color(0xFFDC2626);
    }
    return const Color(0xFFF59E0B);
  }

  Widget _buildStatText(String label, String value, Color valueColor) {
    return Text.rich(
      TextSpan(
        text: label,
        style: GoogleFonts.poppins(
          fontSize: 11.5,
          color: context.textMuted,
        ),
        children: [
          TextSpan(
            text: value,
            style: GoogleFonts.poppins(
              fontSize: 12,
              fontWeight: FontWeight.bold,
              color: valueColor,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLeadCard(CrmLeadModel lead, int index, LeadsViewModel vm) {
    final isSelected = _selectedIds.contains(lead.id);
    final code = (lead.leadCode != null && lead.leadCode!.trim().isNotEmpty)
        ? (lead.leadCode!.startsWith('#')
            ? lead.leadCode!
            : '#${lead.leadCode}')
        : '#${lead.id}';
    final officerName = (lead.sourcingManager != null &&
            lead.sourcingManager!.trim().isNotEmpty)
        ? lead.sourcingManager!.trim()
        : ((lead.assignedTo != null && lead.assignedTo!.trim().isNotEmpty)
            ? lead.assignedTo!.trim()
            : "Unassigned");
    final isUnassigned = officerName == "Unassigned";
    final assignedLabel = isUnassigned ? officerName : "SM: $officerName";
    final sourceLabel = lead.leadSource.trim().isNotEmpty
        ? "${lead.leadSource[0].toUpperCase()}${lead.leadSource.substring(1)}"
        : "N/A";
    final emailText = (lead.email != null && lead.email!.trim().isNotEmpty)
        ? lead.email!.trim()
        : "N/A";
    final dealerText =
        (lead.dealerName != null && lead.dealerName!.trim().isNotEmpty)
            ? lead.dealerName!.trim()
            : "N/A";
    final carNameText =
        (lead.carName != null && lead.carName!.trim().isNotEmpty)
            ? lead.carName!.trim()
            : "";
    final regNoText = (lead.regNo != null && lead.regNo!.trim().isNotEmpty)
        ? lead.regNo!.trim()
        : "N/A";
    final lastCallText =
        (lead.lastCallDate != null && lead.lastCallDate!.trim().isNotEmpty)
            ? lead.lastCallDate!.trim()
            : "N/A";
    final nextCallText =
        (lead.nextCallDate != null && lead.nextCallDate!.trim().isNotEmpty)
            ? lead.nextCallDate!.trim()
            : "N/A";
    final updatedText =
        (lead.updatedAt != null && lead.updatedAt!.trim().isNotEmpty)
            ? lead.updatedAt!.trim()
            : lead.createdAt;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: context.cardBg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: context.borderColor),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: context.isDark ? 0.25 : 0.03),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 1. Top Row: Checkbox + #1 + #000059 + Status badge
          Row(
            children: [
              SizedBox(
                width: 20,
                height: 20,
                child: Checkbox(
                  value: isSelected,
                  onChanged: (v) {
                    setState(() {
                      if (v == true) {
                        _selectedIds.add(lead.id);
                      } else {
                        _selectedIds.remove(lead.id);
                      }
                    });
                  },
                  side: const BorderSide(color: Color(0xFFCBD5E1), width: 1.3),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(4)),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                "#$index",
                style: GoogleFonts.poppins(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: const Color(0xFF64748B),
                ),
              ),
              const SizedBox(width: 6),
              Text(
                code,
                style: GoogleFonts.poppins(
                  fontSize: 12.5,
                  fontWeight: FontWeight.bold,
                  color: const Color(0xFF059669),
                ),
              ),
              const Spacer(),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                decoration: BoxDecoration(
                  color: _statusColor(lead.status),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  lead.status,
                  style: GoogleFonts.poppins(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
              ),
            ],
          ),
          if (lead.name.trim().isNotEmpty ||
              lead.type.trim().isNotEmpty ||
              (lead.caseType != null && lead.caseType!.isNotEmpty)) ...[
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                if (lead.name.trim().isNotEmpty)
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                    decoration: BoxDecoration(
                      color: const Color(0xFFECFDF5),
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(color: const Color(0xFFA7F3D0)),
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
                        const SizedBox(width: 5),
                        Flexible(
                          child: Text(
                            lead.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.poppins(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w600,
                              color: const Color(0xFF059669),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                if (lead.caseType != null && lead.caseType!.isNotEmpty)
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                    decoration: BoxDecoration(
                      color: const Color(0xFFECFDF5),
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(color: const Color(0xFFA7F3D0)),
                    ),
                    child: Text(
                      lead.caseType!,
                      style: GoogleFonts.poppins(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w600,
                        color: const Color(0xFF059669),
                      ),
                    ),
                  ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                  decoration: BoxDecoration(
                    color: context.isDark
                        ? const Color(0xFF1E3A8A).withValues(alpha: 0.3)
                        : const Color(0xFFEFF6FF),
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(
                      color: context.isDark
                          ? const Color(0xFF3B82F6).withValues(alpha: 0.4)
                          : const Color(0xFFBFDBFE),
                    ),
                  ),
                  child: Text(
                    lead.type,
                    style: GoogleFonts.poppins(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w600,
                      color: const Color(0xFF2563EB),
                    ),
                  ),
                ),
              ],
            ),
          ],
          const SizedBox(height: 10),
          Divider(height: 1, thickness: 1, color: context.borderColor),
          const SizedBox(height: 10),

          // 3. Phone Row + Source
          Row(
            children: [
              Text(
                "PHONE",
                style: GoogleFonts.poppins(
                  fontSize: 11,
                  fontWeight: FontWeight.w500,
                  color: context.textMuted,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                lead.phone.isNotEmpty ? lead.phone : "N/A",
                style: GoogleFonts.poppins(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                  color: context.textPrimary,
                ),
              ),
              const SizedBox(width: 6),
              Container(
                width: 16,
                height: 16,
                decoration: BoxDecoration(
                  color: context.isDark
                      ? Colors.red.withValues(alpha: 0.2)
                      : const Color(0xFFFEE2E2),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.close,
                  size: 11,
                  color: Color(0xFFEF4444),
                ),
              ),
              const Spacer(),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                decoration: BoxDecoration(
                  color: context.surfaceBg,
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: context.borderColor),
                ),
                child: Text(
                  sourceLabel,
                  style: GoogleFonts.poppins(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w600,
                    color: context.textSecondary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Icon(Icons.business_outlined, size: 14, color: context.textMuted),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  lead.type.toLowerCase().contains('new car')
                      ? "New Car Dealer: $dealerText"
                      : "Dealer: $dealerText",
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.poppins(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: context.textPrimary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Icon(Icons.mail_outline, size: 14, color: context.textSecondary),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  emailText,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.poppins(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: context.textPrimary,
                  ),
                ),
              ),
            ],
          ),
          if (lead.city != null && lead.city!.isNotEmpty) ...[
            const SizedBox(height: 6),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Icon(Icons.location_on_outlined,
                      size: 13, color: context.textSecondary),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    lead.city!,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.poppins(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: context.textPrimary,
                    ),
                  ),
                ),
              ],
            ),
          ],
          if ((lead.employmentType != null &&
                  lead.employmentType!.isNotEmpty) ||
              (lead.incomeSource != null && lead.incomeSource!.isNotEmpty)) ...[
            const SizedBox(height: 6),
            Wrap(
              spacing: 6,
              runSpacing: 4,
              children: [
                if (lead.employmentType != null &&
                    lead.employmentType!.isNotEmpty)
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: context.surfaceBg,
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(color: context.borderColor),
                    ),
                    child: Text(
                      lead.employmentType!,
                      style: GoogleFonts.poppins(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w500,
                        color: context.textSecondary,
                      ),
                    ),
                  ),
                if (lead.incomeSource != null && lead.incomeSource!.isNotEmpty)
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: context.surfaceBg,
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(color: context.borderColor),
                    ),
                    child: Text(
                      lead.incomeSource!,
                      style: GoogleFonts.poppins(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w500,
                        color: context.textSecondary,
                      ),
                    ),
                  ),
              ],
            ),
          ],
          if (_expandedLeadKeys
              .contains(lead.id.isNotEmpty ? lead.id : '${code}_$index')) ...[
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                  decoration: BoxDecoration(
                    color: isUnassigned
                        ? const Color(0xFFFEF2F2)
                        : const Color(0xFFECFDF5),
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(
                      color: isUnassigned
                          ? const Color(0xFFFECACA)
                          : const Color(0xFFA7F3D0),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.person_outline,
                        size: 12,
                        color: isUnassigned
                            ? const Color(0xFFDC2626)
                            : const Color(0xFF059669),
                      ),
                      const SizedBox(width: 4),
                      Text(
                        assignedLabel,
                        style: GoogleFonts.poppins(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w600,
                          color: isUnassigned
                              ? const Color(0xFFDC2626)
                              : const Color(0xFF059669),
                        ),
                      ),
                    ],
                  ),
                ),
                if (lead.assignedTo != null &&
                    lead.assignedTo!.trim().isNotEmpty)
                  GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => _openAssignLeadModal(lead),
                    child: Container(
                      padding:
                          const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                      decoration: BoxDecoration(
                        color: context.surfaceBg,
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(color: context.borderColor),
                      ),
                      child: Text(
                        "Assigned: ${lead.assignedTo!.trim()}",
                        style: GoogleFonts.poppins(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w600,
                          color: context.textPrimary,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            if (carNameText.isNotEmpty) ...[
              const SizedBox(height: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: context.surfaceBg,
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: context.borderColor),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.directions_car_outlined,
                        size: 13, color: context.textMuted),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        regNoText != "N/A"
                            ? "$carNameText\n(RC: $regNoText)"
                            : carNameText,
                        style: GoogleFonts.poppins(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: context.textPrimary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
          const SizedBox(height: 12),

          // 6. Income & Req Loan Boxes
          Row(
            children: [
              Expanded(
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                  decoration: BoxDecoration(
                    color: context.surfaceBg,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: context.borderColor),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        "Income",
                        style: GoogleFonts.poppins(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w500,
                          color: context.textMuted,
                        ),
                      ),
                      const SizedBox(height: 1),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(
                          _formatCurrency(lead.monthlyIncome),
                          style: GoogleFonts.poppins(
                            fontSize: 14.5,
                            fontWeight: FontWeight.bold,
                            color: context.textPrimary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                  decoration: BoxDecoration(
                    color: context.surfaceBg,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: context.borderColor),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        "Req Loan",
                        style: GoogleFonts.poppins(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w500,
                          color: context.textMuted,
                        ),
                      ),
                      const SizedBox(height: 1),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(
                          _formatCurrency(lead.amount),
                          style: GoogleFonts.poppins(
                            fontSize: 14.5,
                            fontWeight: FontWeight.bold,
                            color: const Color(0xFF10B981),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),

          // 7. Disbursement Amount Box
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 7, horizontal: 12),
            decoration: BoxDecoration(
              color: context.isDark
                  ? const Color(0xFF10B981).withValues(alpha: 0.14)
                  : const Color(0xFFECFDF5),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: context.isDark
                    ? const Color(0xFF10B981).withValues(alpha: 0.35)
                    : const Color(0xFFA7F3D0),
              ),
            ),
            child: Column(
              children: [
                Text(
                  "DISBURSEMENT AMOUNT",
                  style: GoogleFonts.poppins(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.6,
                    color: const Color(0xFF10B981),
                  ),
                ),
                const SizedBox(height: 1),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    _formatCurrency(lead.disbursedAmount, decimals: true),
                    style: GoogleFonts.poppins(
                      fontSize: 15.5,
                      fontWeight: FontWeight.bold,
                      color: const Color(0xFF10B981),
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (lead.showRecoveredRemaining ?? lead.type.toLowerCase().contains('new car')) ...[
          const SizedBox(height: 8),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 7, horizontal: 12),
            decoration: BoxDecoration(
              color: context.isDark
                  ? const Color(0xFFF59E0B).withValues(alpha: 0.1)
                  : const Color(0xFFFFFBEB),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: context.isDark
                    ? const Color(0xFFF59E0B).withValues(alpha: 0.35)
                    : const Color(0xFFFDE68A),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.account_balance_wallet_outlined,
                        size: 12, color: context.textSecondary),
                    const SizedBox(width: 5),
                    Text(
                      "Recovered: ${_formatCurrency(lead.recoveredAmount ?? 0, decimals: true)} / ${_formatCurrency(lead.disbursedAmount, decimals: true)}",
                      style: GoogleFonts.poppins(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w600,
                        color: context.textPrimary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Row(
                  children: [
                    const Icon(Icons.timelapse_outlined,
                        size: 12, color: Color(0xFFEF4444)),
                    const SizedBox(width: 5),
                    Text(
                      "Remaining: ${_formatCurrency(lead.remainingRecovery ?? lead.disbursedAmount, decimals: true)}",
                      style: GoogleFonts.poppins(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w600,
                        color: const Color(0xFFEF4444),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: () {
                DocumentViewerModal.openUrl(
                  context,
                  ApiConfig.leadDocuments(lead.id),
                );
              },
              icon: const Icon(Icons.description_outlined,
                  size: 14, color: Color(0xFF10B981)),
              label: Text(
                "Show RC / FOP",
                style: GoogleFonts.poppins(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  color: const Color(0xFF10B981),
                ),
              ),
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 8),
                side: const BorderSide(color: Color(0xFFA7F3D0)),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8)),
              ),
            ),
          ),
          ],
          if (lead.rtoDocsStatus != null &&
              lead.rtoDocsStatus!.trim().isNotEmpty) ...[
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: const Color(0xFFEF4444),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.cancel_outlined,
                      size: 13, color: Colors.white),
                  const SizedBox(width: 5),
                  Flexible(
                    child: Text(
                      lead.rtoDocsStatus!.trim(),
                      style: GoogleFonts.poppins(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          if (lead.remarks != null &&
              lead.remarks!.trim().isNotEmpty &&
              lead.remarks!.trim().toUpperCase() != 'N/A') ...[
            const SizedBox(height: 6),
            Text(
              '"${lead.remarks!.trim()}"',
              style: GoogleFonts.poppins(
                fontSize: 10.5,
                fontWeight: FontWeight.w500,
                color: context.textSecondary,
              ),
            ),
          ],
          if (_expandedLeadKeys
              .contains(lead.id.isNotEmpty ? lead.id : '${code}_$index')) ...[
            const SizedBox(height: 10),
            // 8. Call Logs & Updated Box
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: context.surfaceBg,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: context.borderColor),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          "CALL LOGS",
                          style: GoogleFonts.poppins(
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                            color: context.textMuted,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          "Last: $lastCallText | Next: $nextCallText",
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.poppins(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: context.textPrimary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        "UPDATED",
                        style: GoogleFonts.poppins(
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                          color: context.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        updatedText,
                        style: GoogleFonts.poppins(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: context.textPrimary,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 12),

          // 9. View More + Quick Actions Row
          Row(
            children: [
              InkWell(
                onTap: () {
                  final cardKey =
                      lead.id.isNotEmpty ? lead.id : '${code}_$index';
                  setState(() {
                    if (_expandedLeadKeys.contains(cardKey)) {
                      _expandedLeadKeys.remove(cardKey);
                    } else {
                      _expandedLeadKeys.add(cardKey);
                    }
                  });
                },
                borderRadius: BorderRadius.circular(8),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: context.surfaceBg,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: context.borderColor),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        _expandedLeadKeys.contains(
                                lead.id.isNotEmpty ? lead.id : '${code}_$index')
                            ? "View Less"
                            : "View More",
                        style: GoogleFonts.poppins(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: const Color(0xFF0284C7),
                        ),
                      ),
                      const SizedBox(width: 4),
                      Icon(
                        _expandedLeadKeys.contains(
                                lead.id.isNotEmpty ? lead.id : '${code}_$index')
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
                _buildActionCircle(
                  icon: Icons.call_outlined,
                  bgColor: const Color(0xFFF0F9FF),
                  borderColor: const Color(0xFFBAE6FD),
                  iconColor: const Color(0xFF0284C7),
                  onTap: () => vm.makePhoneCall(lead.phone),
                ),
                const SizedBox(width: 8),
                _buildActionCircle(
                  icon: Icons.menu_book_outlined,
                  bgColor: const Color(0xFF0284C7),
                  borderColor: const Color(0xFF0284C7),
                  iconColor: Colors.white,
                  onTap: () => _showRemarksDialog(lead),
                ),
                if (RbacHelper.canLeadAction(context,
                    leadFlag: lead.canViewDocuments, action: 'view')) ...[
                  const SizedBox(width: 8),
                  _buildActionCircle(
                    icon: Icons.description_outlined,
                    bgColor: const Color(0xFFECFDF5),
                    borderColor: const Color(0xFFA7F3D0),
                    iconColor: const Color(0xFF10B981),
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => LeadDocumentsScreen(lead: lead),
                      ),
                    ),
                  ),
                ],
                const SizedBox(width: 8),
                _buildActionCircle(
                  icon: Icons.access_time,
                  bgColor: const Color(0xFFF5F3FF),
                  borderColor: const Color(0xFFDDD6FE),
                  iconColor: const Color(0xFF7C3AED),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => LeadTimelineScreen(lead: lead),
                    ),
                  ),
                ),
              ],
              if (RbacHelper.canLeadAction(context,
                  leadFlag: lead.canEdit, action: 'edit')) ...[
                const SizedBox(width: 8),
                _buildActionCircle(
                  icon: Icons.edit_outlined,
                  bgColor: const Color(0xFFFEFCE8),
                  borderColor: const Color(0xFFFDE68A),
                  iconColor: const Color(0xFFD97706),
                  onTap: () async {
                    final updated = await Navigator.push<bool>(
                      context,
                      MaterialPageRoute(
                        builder: (_) => EditLoanLeadScreen(lead: lead),
                      ),
                    );
                    if (updated == true && mounted) {
                      vm.fetchLeads(
                          type: _apiTypeParam(widget.loanType),
                          month: widget.month);
                    }
                  },
                ),
              ],
              if (RbacHelper.canLeadAction(context,
                  leadFlag: lead.canDelete, action: 'delete')) ...[
                const SizedBox(width: 8),
                _buildActionCircle(
                  icon: Icons.delete_outline,
                  bgColor: const Color(0xFFFEF2F2),
                  borderColor: const Color(0xFFFECACA),
                  iconColor: const Color(0xFFEF4444),
                  onTap: () {
                    showDialog<void>(
                      context: context,
                      builder: (ctx) => AlertDialog(
                        backgroundColor: ctx.cardBg,
                        title: Text("Delete Lead",
                            style: TextStyle(color: ctx.textPrimary)),
                        content: Text(
                            "Are you sure you want to delete lead $code?",
                            style: TextStyle(color: ctx.textSecondary)),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.pop(ctx),
                            child: const Text("Cancel"),
                          ),
                          ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFFDC2626),
                              foregroundColor: Colors.white,
                            ),
                            onPressed: () async {
                              final messenger = ScaffoldMessenger.of(context);
                              Navigator.pop(ctx);
                              try {
                                await vm.deleteLead(lead.id);
                                if (mounted) {
                                  vm.fetchLeads(
                                    type: _apiTypeParam(widget.loanType),
                                    month: widget.month,
                                  );
                                }
                                messenger.showSnackBar(
                                  SnackBar(
                                    content: Text("Lead $code deleted"),
                                    backgroundColor: const Color(0xFFDC2626),
                                  ),
                                );
                              } catch (e) {
                                messenger.showSnackBar(
                                  SnackBar(
                                    content: Text(e
                                        .toString()
                                        .replaceFirst('Exception: ', '')),
                                    backgroundColor: const Color(0xFFDC2626),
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
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSmallChip(String text) {
    return Container(
      constraints: const BoxConstraints(maxWidth: 70),
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: context.surfaceBg,
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        text,
        overflow: TextOverflow.ellipsis,
        style: GoogleFonts.poppins(
          fontSize: 10,
          fontWeight: FontWeight.w500,
          color: context.textMuted,
        ),
      ),
    );
  }

  Widget _buildActionCircle({
    required IconData icon,
    required Color bgColor,
    required Color borderColor,
    required Color iconColor,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Container(
        width: 32,
        height: 32,
        decoration: BoxDecoration(
          color: bgColor,
          shape: BoxShape.circle,
          border: Border.all(color: borderColor),
        ),
        child: Icon(icon, size: 15, color: iconColor),
      ),
    );
  }

  Future<void> _openAssignLeadModal(CrmLeadModel lead) async {
    bool isLoading = true;
    bool isSubmitting = false;
    String? errorMsg;
    List<Map<String, dynamic>> roleTypes = [];
    List<Map<String, dynamic>> allAdmins = [];
    String? selectedRoleId;
    String? selectedAdminId;
    final messenger = ScaffoldMessenger.of(context);
    final leadsVM = context.read<LeadsViewModel>();

    await showDialog(
      context: context,
      barrierDismissible: true,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (modalCtx, setModalState) {
            if (isLoading && errorMsg == null && roleTypes.isEmpty && allAdmins.isEmpty) {
              Future.microtask(() async {
                try {
                  final response = await DioClient().get(
                    ApiConfig.leadsStaffAdministrators,
                    queryParameters: {'lead_id': lead.id},
                  );
                  final data = response.data is Map ? response.data['data'] ?? response.data : null;
                  final List<Map<String, dynamic>> parsedRoles = [];
                  final List<Map<String, dynamic>> parsedAdmins = [];

                  if (data is Map) {
                    final rawRoles = data['roles'] ?? data['role_types'] ?? [];
                    if (rawRoles is List) {
                      for (final r in rawRoles) {
                        if (r is Map) {
                          parsedRoles.add(Map<String, dynamic>.from(r));
                        }
                      }
                    }
                    final rawAdmins = data['administrators'] ?? data['employees'] ?? data['staff'] ?? [];
                    if (rawAdmins is List) {
                      for (final a in rawAdmins) {
                        if (a is Map) {
                          parsedAdmins.add(Map<String, dynamic>.from(a));
                        }
                      }
                    }
                    final currentRole = data['current_role_id']?.toString() ?? data['role_id']?.toString();
                    final currentAdmin = data['current_admin_id']?.toString() ?? data['administrator_id']?.toString() ?? data['assigned_to']?.toString();
                    selectedRoleId = currentRole;
                    selectedAdminId = currentAdmin;
                  } else if (data is List) {
                    for (final a in data) {
                      if (a is Map) {
                        parsedAdmins.add(Map<String, dynamic>.from(a));
                      }
                    }
                  }

                  if (parsedRoles.isEmpty && parsedAdmins.isNotEmpty) {
                    final seen = <String>{};
                    for (final a in parsedAdmins) {
                      final rName = (a['role_name'] ?? a['role'] ?? a['department'] ?? '').toString();
                      final rId = (a['role_id'] ?? rName).toString();
                      if (rName.isNotEmpty && seen.add(rId)) {
                        parsedRoles.add({'id': rId, 'name': rName});
                      }
                    }
                  }

                  if (selectedAdminId == null && parsedAdmins.isNotEmpty) {
                    final targetName = (lead.assignedTo ?? lead.sourcingManager ?? '').trim().toLowerCase();
                    if (targetName.isNotEmpty) {
                      for (final a in parsedAdmins) {
                        final aName = (a['name'] ?? a['full_name'] ?? '').toString().trim().toLowerCase();
                        if (aName == targetName) {
                          selectedAdminId = (a['id'] ?? a['admin_id'] ?? a['name']).toString();
                          selectedRoleId ??= (a['role_id'] ?? a['role_name'] ?? a['role'] ?? '').toString();
                          break;
                        }
                      }
                    }
                  }

                  if (modalCtx.mounted) {
                    setModalState(() {
                      roleTypes = parsedRoles;
                      allAdmins = parsedAdmins;
                      isLoading = false;
                    });
                  }
                } catch (e) {
                  if (modalCtx.mounted) {
                    setModalState(() {
                      errorMsg = 'Failed to load staff administrators';
                      isLoading = false;
                    });
                  }
                }
              });
            }

            final filteredAdmins = selectedRoleId == null
                ? allAdmins
                : allAdmins.where((a) {
                    final rId = (a['role_id'] ?? a['role_name'] ?? a['role'] ?? '').toString();
                    return rId == selectedRoleId || rId.isEmpty;
                  }).toList();

            return Dialog(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              backgroundColor: context.cardBg,
              insetPadding: const EdgeInsets.symmetric(horizontal: 20),
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.person_add_alt_1_outlined, color: Color(0xFF10B981), size: 20),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Assign Lead',
                            style: GoogleFonts.poppins(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                              color: context.textPrimary,
                            ),
                          ),
                        ),
                        InkWell(
                          onTap: () => Navigator.of(ctx).pop(),
                          child: Icon(Icons.close, size: 20, color: context.textSecondary),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    if (isLoading)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 28),
                        child: Center(child: CircularProgressIndicator()),
                      )
                    else if (errorMsg != null)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        child: Text(
                          errorMsg!,
                          style: GoogleFonts.poppins(color: const Color(0xFFEF4444), fontSize: 13),
                        ),
                      )
                    else ...[
                      Row(
                        children: [
                          const Icon(Icons.badge_outlined, size: 15, color: Color(0xFF10B981)),
                          const SizedBox(width: 6),
                          Text(
                            'SELECT ROLE TYPE ',
                            style: GoogleFonts.poppins(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                              color: context.textSecondary,
                            ),
                          ),
                          const Text('*', style: TextStyle(color: Color(0xFFEF4444), fontWeight: FontWeight.bold)),
                        ],
                      ),
                      const SizedBox(height: 8),
                      DropdownButtonFormField<String>(
                        value: roleTypes.any((r) => (r['id'] ?? r['name']).toString() == selectedRoleId)
                            ? selectedRoleId
                            : null,
                        hint: Text('Select Role Type', style: GoogleFonts.poppins(fontSize: 13)),
                        isExpanded: true,
                        menuMaxHeight: 280,
                        borderRadius: BorderRadius.circular(12),
                        dropdownColor: context.cardBg,
                        elevation: 4,
                        decoration: InputDecoration(
                          contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                        ),
                        items: roleTypes.map((r) {
                          final id = (r['id'] ?? r['name']).toString();
                          final name = (r['name'] ?? r['label'] ?? id).toString();
                          return DropdownMenuItem(value: id, child: Text(name, style: GoogleFonts.poppins(fontSize: 13)));
                        }).toList(),
                        onChanged: (val) {
                          setModalState(() {
                            selectedRoleId = val;
                            selectedAdminId = null;
                          });
                        },
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          const Icon(Icons.person_outline, size: 15, color: Color(0xFF10B981)),
                          const SizedBox(width: 6),
                          Text(
                            'SELECT EMPLOYEE / ADMINISTRATOR ',
                            style: GoogleFonts.poppins(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                              color: context.textSecondary,
                            ),
                          ),
                          const Text('*', style: TextStyle(color: Color(0xFFEF4444), fontWeight: FontWeight.bold)),
                        ],
                      ),
                      const SizedBox(height: 8),
                      DropdownButtonFormField<String>(
                        value: filteredAdmins.any((a) => (a['id'] ?? a['admin_id'] ?? a['name']).toString() == selectedAdminId)
                            ? selectedAdminId
                            : null,
                        hint: Text('Select Employee / Administrator', style: GoogleFonts.poppins(fontSize: 13)),
                        isExpanded: true,
                        menuMaxHeight: 280,
                        borderRadius: BorderRadius.circular(12),
                        dropdownColor: context.cardBg,
                        elevation: 4,
                        decoration: InputDecoration(
                          contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                        ),
                        items: filteredAdmins.map((a) {
                          final id = (a['id'] ?? a['admin_id'] ?? a['name']).toString();
                          final name = (a['name'] ?? a['full_name'] ?? id).toString();
                          return DropdownMenuItem(value: id, child: Text(name, style: GoogleFonts.poppins(fontSize: 13)));
                        }).toList(),
                        onChanged: (val) {
                          setModalState(() => selectedAdminId = val);
                        },
                      ),
                      const SizedBox(height: 20),
                      SizedBox(
                        width: double.infinity,
                        height: 44,
                        child: ElevatedButton.icon(
                          onPressed: (selectedAdminId == null || isSubmitting)
                              ? null
                              : () async {
                                  setModalState(() => isSubmitting = true);
                                  try {
                                    await leadsVM.assignLead(
                                      leadId: lead.id,
                                      adminId: selectedAdminId!,
                                    );
                                    if (ctx.mounted) Navigator.of(ctx).pop();
                                    messenger.showSnackBar(
                                      const SnackBar(
                                        content: Text(
                                            'Lead assigned successfully!'),
                                        backgroundColor: Color(0xFF10B981),
                                      ),
                                    );
                                  } catch (e) {
                                    if (modalCtx.mounted) {
                                      setModalState(() => isSubmitting = false);
                                    }
                                    messenger.showSnackBar(
                                      SnackBar(
                                        content: Text(e
                                            .toString()
                                            .replaceFirst('Exception: ', '')),
                                        backgroundColor:
                                            const Color(0xFFDC2626),
                                      ),
                                    );
                                  }
                                },
                          icon: isSubmitting
                              ? const SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : const Icon(Icons.check_circle_outline, size: 18),
                          label: Text(
                            isSubmitting ? 'Assigning...' : 'Assign Now',
                            style: GoogleFonts.poppins(fontSize: 14, fontWeight: FontWeight.w600),
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF06B6D4),
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }
}
