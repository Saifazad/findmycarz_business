import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../../core/constants/api_config.dart';
import '../../core/network/dio_client.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/rbac_helper.dart';
import '../../models/crm_lead_model.dart';
import '../../viewmodels/auth_viewmodel.dart';
import '../../viewmodels/leads_viewmodel.dart';
import '../../viewmodels/theme_viewmodel.dart';
import '../widgets/admin_profile_avatar.dart';
import '../widgets/crm_detail_dialog.dart';
import '../widgets/crm_drawer.dart';
import '../widgets/custom_back_button.dart';
import 'create_loan_lead_screen.dart';
import 'edit_loan_lead_screen.dart';
import 'lead_documents_screen.dart';
import 'lead_timeline_screen.dart';
import 'leads_list_screen.dart';

class LoanLeadsCardsScreen extends StatefulWidget {
  final String initialType;
  final bool loggedInOnly;
  final String? initialStage;
  final String? initialIncomingFilter;

  const LoanLeadsCardsScreen({
    super.key,
    this.initialType = "All",
    this.loggedInOnly = false,
    this.initialStage,
    this.initialIncomingFilter,
  });

  @override
  State<LoanLeadsCardsScreen> createState() => _LoanLeadsCardsScreenState();
}

class _LoanLeadsCardsScreenState extends State<LoanLeadsCardsScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = "";
  late bool _loggedInOnly;
  late String _categoryFilter;
  String? _stageFilter;
  String? _incomingFilter;
  String _rtoFilter = "all"; // "all", "running", "unassigned"
  List<CrmLeadModel> _apiLeads = [];
  int _apiTotalLeads = 0;
  int _apiNewLeads = 0;
  int _apiInPipeline = 0;
  double _apiDisbursedAmount = 0;
  String? _apiDisbursedFormatted;
  int _apiRunningCases = 0;
  int _apiUnassignedCases = 0;
  bool _isLoadingApi = true;
  String? _apiError;

  @override
  void initState() {
    super.initState();
    _loggedInOnly = widget.loggedInOnly;
    _categoryFilter = widget.initialType;
    _stageFilter = widget.initialStage;
    _incomingFilter = widget.initialIncomingFilter;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _loadLeadsFromApi();
      }
    });
  }

  String? _apiLoanTypeParam() {
    final t = _categoryFilter.trim().toLowerCase();
    if (t.isEmpty || t == "all") return null;
    if (t.contains("used car")) return "USED_CAR_LOAN";
    if (t.contains("new car")) return "NEW_CAR_LOAN";
    if (t.contains("bt") || t.contains("top")) return "BT_TOPUP_LOAN";
    if (t.contains("refinance")) return "CAR_LOAN_REFINANCE";
    if (t.contains("business")) return "BUSINESS_LOAN";
    if (t.contains("home")) return "HOME_LOAN";
    if (t.contains("property") || t.contains("lap")) {
      return "LOAN_AGAINST_PROPERTIES";
    }
    if (t.contains("personal")) return "PERSONAL_LOAN";
    return null;
  }

  String? _apiStatusParam() {
    if (_incomingFilter != null) return "NEW_LEAD";
    switch (_stageFilter) {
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
      default:
        return null;
    }
  }

  String? _apiSourceParam() {
    switch (_incomingFilter) {
      case "Web Enquiry":
        return "enquiry";
      case "Callback":
        return "callback";
      case "Manual":
        return "manual";
      default:
        return null;
    }
  }

  Future<void> _exportLeadsCsv(
    List<CrmLeadModel> leadsToExport, {
    required String filePrefix,
    required String emptyMessage,
  }) async {
    final messenger = ScaffoldMessenger.of(context);
    if (leadsToExport.isEmpty) {
      messenger.showSnackBar(
        SnackBar(
          content: Text(emptyMessage),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    String csvCell(dynamic value) {
      final s = (value ?? '').toString().replaceAll('"', '""');
      return '"$s"';
    }

    final buffer = StringBuffer();
    buffer.writeln(
      'ID,Name,Phone,Email,Loan Type,Status,Dealer,City,Monthly Income,Req Loan,Disbursed Amount,Source',
    );
    for (final l in leadsToExport) {
      buffer.writeln([
        csvCell(l.id),
        csvCell(l.name),
        csvCell(l.phone),
        csvCell(l.email),
        csvCell(l.type),
        csvCell(l.status),
        csvCell(l.dealerName),
        csvCell(l.city),
        csvCell(l.monthlyIncome ?? ''),
        csvCell(l.amount ?? ''),
        csvCell(l.disbursedAmount ?? ''),
        csvCell(l.leadSource),
      ].join(','));
    }

    final csvContent = buffer.toString();
    final ts = DateTime.now().millisecondsSinceEpoch;
    final fileName = '${filePrefix}_$ts.csv';

    try {
      Directory targetDir = Directory('/storage/emulated/0/Download');
      if (!await targetDir.exists()) {
        targetDir = Directory.systemTemp;
      }
      final file = File('${targetDir.path}/$fileName');
      await file.writeAsString(csvContent);
      if (!mounted) return;
      messenger.showSnackBar(
        SnackBar(
          content: Text('Downloaded $fileName'),
          backgroundColor: const Color(0xFF059669),
        ),
      );
    } catch (_) {
      await Clipboard.setData(ClipboardData(text: csvContent));
      if (!mounted) return;
      messenger.showSnackBar(
        SnackBar(
          content:
              Text('Copied CSV for ${leadsToExport.length} leads to clipboard'),
          backgroundColor: AppColors.primary,
        ),
      );
    }
  }

  void _showUpdateStatusDialog(CrmLeadModel lead) {
    final remarkCtrl = TextEditingController();
    final lastCallCtrl = TextEditingController();
    final nextFollowUpCtrl = TextEditingController();
    final vm = context.read<LeadsViewModel>();
    final bool allowStatusMove =
        RbacHelper.isEffectiveSuperAdmin(context) || (lead.canMove ?? true);
    List<String> buildStatusOptions() {
      if (!allowStatusMove && lead.status.trim().isNotEmpty) {
        return [lead.status.trim()];
      }
      return <String>{
        if (lead.status.trim().isNotEmpty) lead.status.trim(),
        ...vm.metaLeadStatuses
            .map((s) => (s['label'] ?? s['key'] ?? '').toString().trim())
            .where((s) => s.isNotEmpty),
        ...vm.leads.map((l) => l.status.trim()).where((s) => s.isNotEmpty),
        ..._apiLeads.map((l) => l.status.trim()).where((s) => s.isNotEmpty),
      }.toList();
    }

    var statusOptions = buildStatusOptions();
    String selectedStatus =
        statusOptions.isNotEmpty ? statusOptions.first : '';
    bool triggeredStatusFetch = false;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) {
          if (!triggeredStatusFetch && vm.metaLeadStatuses.isEmpty) {
            triggeredStatusFetch = true;
            vm.fetchLeadMetaStatuses().then((_) {
              if (!ctx.mounted) return;
              final updated = buildStatusOptions();
              setModalState(() {
                statusOptions = updated;
                if (!statusOptions.contains(selectedStatus) &&
                    statusOptions.isNotEmpty) {
                  selectedStatus = statusOptions.first;
                }
              });
            });
          }
          return Dialog(
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          clipBehavior: Clip.antiAlias,
          insetPadding:
              const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  color: const Color(0xFF4F46E5),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  child: Row(
                    children: [
                      const Icon(Icons.phone_in_talk_outlined,
                          color: Colors.white, size: 20),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Update Status',
                              style: GoogleFonts.poppins(
                                color: Colors.white,
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            Text(
                              'Lead: #${lead.leadCode} | Name: ${lead.name}',
                              style: GoogleFonts.poppins(
                                color: Colors.white70,
                                fontSize: 11.5,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        onPressed: () => Navigator.pop(ctx),
                        icon: const Icon(Icons.close,
                            color: Colors.white, size: 20),
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'NEW STATUS *',
                        style: GoogleFonts.poppins(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: const Color(0xFF334155),
                        ),
                      ),
                      const SizedBox(height: 6),
                      DropdownButtonFormField<String>(
                        initialValue: selectedStatus,
                        isExpanded: true,
                        decoration: InputDecoration(
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                          contentPadding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 10),
                        ),
                        items: statusOptions
                            .map((s) =>
                                DropdownMenuItem(value: s, child: Text(s)))
                            .toList(),
                        onChanged: allowStatusMove
                            ? (val) {
                                if (val != null) {
                                  setModalState(() => selectedStatus = val);
                                }
                              }
                            : null,
                      ),
                      if (!allowStatusMove) ...[
                        const SizedBox(height: 6),
                        Text(
                          'Status move is restricted for this stage; you can log follow-up remarks.',
                          style: GoogleFonts.poppins(
                            fontSize: 10.5,
                            color: const Color(0xFFD97706),
                          ),
                        ),
                      ],
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'LAST CALL',
                                  style: GoogleFonts.poppins(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    color: const Color(0xFF334155),
                                  ),
                                ),
                                const SizedBox(height: 6),
                                TextField(
                                  controller: lastCallCtrl,
                                  readOnly: true,
                                  onTap: () async {
                                    final dt = await showDatePicker(
                                      context: ctx,
                                      initialDate: DateTime.now(),
                                      firstDate: DateTime(2020),
                                      lastDate: DateTime(2030),
                                    );
                                    if (dt != null) {
                                      lastCallCtrl.text =
                                          '${dt.year}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')}';
                                    }
                                  },
                                  decoration: InputDecoration(
                                    prefixIcon: const Icon(Icons.access_time,
                                        size: 18),
                                    hintText: 'Select date',
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    contentPadding: const EdgeInsets.symmetric(
                                        horizontal: 10, vertical: 10),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'NEXT FOLLOW UP',
                                  style: GoogleFonts.poppins(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    color: const Color(0xFF334155),
                                  ),
                                ),
                                const SizedBox(height: 6),
                                TextField(
                                  controller: nextFollowUpCtrl,
                                  readOnly: true,
                                  onTap: () async {
                                    final dt = await showDatePicker(
                                      context: ctx,
                                      initialDate: DateTime.now(),
                                      firstDate: DateTime(2020),
                                      lastDate: DateTime(2030),
                                    );
                                    if (dt != null) {
                                      nextFollowUpCtrl.text =
                                          '${dt.year}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')}';
                                    }
                                  },
                                  decoration: InputDecoration(
                                    prefixIcon: const Icon(Icons.access_time,
                                        size: 18),
                                    hintText: 'Select date',
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    contentPadding: const EdgeInsets.symmetric(
                                        horizontal: 10, vertical: 10),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      Text(
                        'REMARK *',
                        style: GoogleFonts.poppins(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: const Color(0xFF334155),
                        ),
                      ),
                      const SizedBox(height: 6),
                      TextField(
                        controller: remarkCtrl,
                        maxLines: 3,
                        decoration: InputDecoration(
                          hintText: 'Enter detailed conversation notes...',
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Wrap(
                        alignment: WrapAlignment.end,
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          OutlinedButton.icon(
                            onPressed: () {
                              Navigator.pop(ctx);
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) =>
                                      LeadDocumentsScreen(lead: lead),
                                ),
                              );
                            },
                            icon: const Icon(Icons.description_outlined,
                                size: 16),
                            label: const Text('View Document'),
                          ),
                          OutlinedButton(
                            onPressed: () => Navigator.pop(ctx),
                            child: const Text('Cancel'),
                          ),
                          ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF0284C7),
                              foregroundColor: Colors.white,
                            ),
                            onPressed: () async {
                              final messenger = ScaffoldMessenger.of(context);
                              Navigator.pop(ctx);
                              try {
                                await vm.updateLeadStatus(
                                  lead.id,
                                  selectedStatus,
                                  remarkCtrl.text.trim(),
                                  nextCallDate: nextFollowUpCtrl.text.trim(),
                                );
                                if (mounted) {
                                  _loadLeadsFromApi();
                                }
                                messenger.showSnackBar(
                                  SnackBar(
                                    content: Text(
                                        'Status updated to $selectedStatus'),
                                    backgroundColor: const Color(0xFF10B981),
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
                            icon: const Icon(Icons.check_circle_outline,
                                size: 16),
                            label: const Text('Update Status'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
      ),
    );
  }

  Future<void> _loadLeadsFromApi() async {
    if (!mounted) return;
    setState(() {
      _isLoadingApi = true;
      _apiError = null;
    });
    final vm = context.read<LeadsViewModel>();
    final apiType = _apiLoanTypeParam();
    final apiStatus = _apiStatusParam();
    final apiSource = _apiSourceParam();
    try {
      vm.fetchLeadMetaStatuses();
      final res = await vm.fetchFilteredLeadsWithStats(
        type: apiType,
        status: apiStatus,
        source: apiSource,
      );
      if (!mounted) return;
      setState(() {
        _apiLeads = res.leads;
        _apiTotalLeads = res.totalLeads;
        _apiNewLeads = res.newLeads;
        _apiInPipeline = res.inPipeline;
        _apiDisbursedAmount = res.disbursedAmount;
        _apiDisbursedFormatted = res.disbursedFormatted;
        _apiRunningCases = res.runningCases;
        _apiUnassignedCases = res.unassignedCases;
        _isLoadingApi = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _apiError = e.toString().replaceFirst('Exception: ', '');
        _isLoadingApi = false;
      });
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  bool _matchesCategory(CrmLeadModel lead) {
    final t = _categoryFilter.trim().toLowerCase();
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

  bool get _isStageScoped =>
      _stageFilter != null || _incomingFilter != null || _loggedInOnly;

  bool _isRtoUnassigned(CrmLeadModel lead) {
    return lead.rtoAgent == null || lead.rtoAgent!.trim().isEmpty;
  }

  bool _isUnassigned(CrmLeadModel lead) {
    return lead.assignedTo == null || lead.assignedTo!.trim().isEmpty;
  }

  bool _matchesIncomingSource(CrmLeadModel lead) {
    if (!LeadsListScreen.isIncomingLead(lead)) return false;
    final src = lead.leadSource;
    switch (_incomingFilter) {
      case "Web Enquiry":
        return src != 'callback' && src != 'manual';
      case "Callback":
        return src == 'callback';
      case "Manual":
        return src == 'manual';
      default:
        return true;
    }
  }

  List<CrmLeadModel> _filterLeads(
    List<CrmLeadModel> all, {
    bool applyRtoFilter = true,
  }) {
    var list = all.where(_matchesCategory).toList();
    if (_incomingFilter != null) {
      list = list.where(_matchesIncomingSource).toList();
    } else if (_stageFilter != null) {
      list = list
          .where((l) =>
              !LeadsListScreen.isIncomingLead(l) &&
              LeadsListScreen.stageTitleForLead(l) == _stageFilter)
          .toList();
    }
    if (_loggedInOnly) {
      list = list.where(_isLoggedInLead).toList();
    }
    if (applyRtoFilter) {
      if (_isStageScoped) {
        if (_rtoFilter == "unassigned") {
          list = list.where(_isRtoUnassigned).toList();
        }
      } else {
        if (_rtoFilter == "running") {
          list = list.where(_isRunningRto).toList();
        } else if (_rtoFilter == "unassigned") {
          list =
              list.where((l) => _isRunningRto(l) && _isUnassigned(l)).toList();
        }
      }
    }
    if (_searchQuery.trim().isNotEmpty) {
      final q = _searchQuery.trim().toLowerCase();
      list = list.where((l) {
        return (l.leadCode ?? l.id).toLowerCase().contains(q) ||
            l.name.toLowerCase().contains(q) ||
            l.phone.toLowerCase().contains(q) ||
            (l.email ?? '').toLowerCase().contains(q) ||
            (l.carName ?? '').toLowerCase().contains(q) ||
            l.status.toLowerCase().contains(q);
      }).toList();
    }
    return list;
  }

  String _formatCurrency(double? value, {bool decimals = false}) {
    final amount = value ?? 0;
    final intVal = amount.round();
    final str = intVal.toString();
    final formatted = _formatIndianNumber(str);
    return decimals ? "₹$formatted.00" : "₹$formatted";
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

  Color _statusColor(String status) {
    final s = status.toLowerCase();
    if (s.contains('disburs') ||
        s.contains('approv') ||
        s.contains('complet')) {
      return const Color(0xFF059669);
    }
    if (s.contains('reject') || s.contains('cancel')) {
      return const Color(0xFFDC2626);
    }
    if (s.contains('login') || s.contains('bank') || s.contains('rto')) {
      return const Color(0xFFD97706);
    }
    return AppColors.primary;
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<LeadsViewModel>(
      builder: (context, vm, _) {
        final stageScopedLeads = _filterLeads(_apiLeads, applyRtoFilter: false);
        final filtered = _filterLeads(_apiLeads);
        final runningCount =
            _isStageScoped ? stageScopedLeads.length : _apiRunningCases;
        final unassignedCount = _isStageScoped
            ? stageScopedLeads.where(_isRtoUnassigned).length
            : _apiUnassignedCases;
        final disbursedText = (_apiDisbursedFormatted != null &&
                _apiDisbursedFormatted!.trim().isNotEmpty)
            ? _apiDisbursedFormatted!.trim()
            : _formatCurrency(_apiDisbursedAmount, decimals: true);

        final isDark = context.watch<ThemeViewModel>().isDarkMode;

        return Scaffold(
          backgroundColor:
              isDark ? const Color(0xFF0F172A) : AppColors.background,
          drawer: const CrmDrawer(),
          appBar: AppBar(
            backgroundColor: isDark ? const Color(0xFF1E293B) : Colors.white,
            elevation: 0.5,
            leading: CustomBackButton(isDarkMode: isDark),
            title: Text(
              "${_stageFilter ?? _incomingFilter ?? "Leads"} (${filtered.length})",
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.poppins(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: isDark ? Colors.white : const Color(0xFF0F172A),
              ),
            ),
            actions: const [
              AdminProfileAvatar(),
              SizedBox(width: 14),
            ],
          ),
          body: Column(
            children: [
              // Top Controls
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 10, 14, 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // 1. Search Bar
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _searchController,
                            onChanged: (val) =>
                                setState(() => _searchQuery = val),
                            style: GoogleFonts.poppins(
                              fontSize: 13,
                              color: context.textPrimary,
                            ),
                            decoration: InputDecoration(
                              hintText: "Search leads...",
                              hintStyle: GoogleFonts.poppins(
                                fontSize: 13,
                                color: context.textMuted,
                              ),
                              prefixIcon: Icon(
                                Icons.search,
                                size: 20,
                                color: context.textMuted,
                              ),
                              suffixIcon: _searchQuery.isNotEmpty
                                  ? IconButton(
                                      icon: Icon(Icons.cancel_outlined,
                                          size: 18, color: context.textMuted),
                                      onPressed: () {
                                        _searchController.clear();
                                        setState(() => _searchQuery = "");
                                      },
                                    )
                                  : null,
                              filled: true,
                              fillColor: context.cardBg,
                              contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 12, vertical: 10),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(10),
                                borderSide:
                                    BorderSide(color: context.borderColor),
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(10),
                                borderSide:
                                    BorderSide(color: context.borderColor),
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(10),
                                borderSide: BorderSide(
                                    color: context.accentBlue, width: 1.5),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),

                    // 2. Action Buttons Row: Export RTO | Hub | CSV
                    Row(
                      children: [
                        Expanded(
                          flex: 4,
                          child: InkWell(
                            onTap: () {
                              final rtoLeads = filtered.where((l) {
                                final s =
                                    '${l.status} ${l.rawStatus}'.toLowerCase();
                                return s.contains('rto');
                              }).toList();
                              _exportLeadsCsv(
                                rtoLeads.isNotEmpty ? rtoLeads : filtered,
                                filePrefix: 'rto_cases',
                                emptyMessage: 'No RTO cases to export',
                              );
                            },
                            borderRadius: BorderRadius.circular(10),
                            child: Container(
                              height: 38,
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 10),
                              decoration: BoxDecoration(
                                color: AppColors.primary,
                                borderRadius: BorderRadius.circular(10),
                                boxShadow: [
                                  BoxShadow(
                                    color: AppColors.primary
                                        .withValues(alpha: 0.22),
                                    blurRadius: 6,
                                    offset: const Offset(0, 2),
                                  ),
                                ],
                              ),
                              alignment: Alignment.center,
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(Icons.description_outlined,
                                        size: 15, color: Colors.white),
                                    const SizedBox(width: 5),
                                    Text(
                                      "Export RTO",
                                      style: GoogleFonts.poppins(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700,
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
                          flex: 3,
                          child: InkWell(
                            onTap: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => LeadsListScreen(
                                      initialType: _categoryFilter),
                                ),
                              );
                            },
                            borderRadius: BorderRadius.circular(10),
                            child: Container(
                              height: 38,
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 10),
                              decoration: BoxDecoration(
                                color: isDark
                                    ? const Color(0xFF0284C7)
                                        .withValues(alpha: 0.18)
                                    : const Color(0xFFEFF6FF),
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(
                                  color: isDark
                                      ? const Color(0xFF0284C7)
                                          .withValues(alpha: 0.45)
                                      : const Color(0xFFBFDBFE),
                                ),
                              ),
                              alignment: Alignment.center,
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      Icons.grid_view_rounded,
                                      size: 15,
                                      color: isDark
                                          ? const Color(0xFF38BDF8)
                                          : const Color(0xFF0284C7),
                                    ),
                                    const SizedBox(width: 5),
                                    Text(
                                      "Hub",
                                      style: GoogleFonts.poppins(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700,
                                        color: isDark
                                            ? const Color(0xFF38BDF8)
                                            : const Color(0xFF0284C7),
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
                          flex: 3,
                          child: InkWell(
                            onTap: () {
                              _exportLeadsCsv(
                                filtered,
                                filePrefix: 'leads_export',
                                emptyMessage: 'No leads to export',
                              );
                            },
                            borderRadius: BorderRadius.circular(10),
                            child: Container(
                              height: 38,
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 10),
                              decoration: BoxDecoration(
                                color: isDark
                                    ? const Color(0xFF059669)
                                        .withValues(alpha: 0.18)
                                    : const Color(0xFFECFDF5),
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(
                                  color: isDark
                                      ? const Color(0xFF059669)
                                          .withValues(alpha: 0.45)
                                      : const Color(0xFFA7F3D0),
                                ),
                              ),
                              alignment: Alignment.center,
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      Icons.download_outlined,
                                      size: 15,
                                      color: isDark
                                          ? const Color(0xFF34D399)
                                          : const Color(0xFF059669),
                                    ),
                                    const SizedBox(width: 5),
                                    Text(
                                      "CSV",
                                      style: GoogleFonts.poppins(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700,
                                        color: isDark
                                            ? const Color(0xFF34D399)
                                            : const Color(0xFF059669),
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

                    const SizedBox(height: 8),

                    // Summary KPI Card (4 equal columns - never clips)
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 10),
                      decoration: BoxDecoration(
                        color: context.cardBg,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: context.borderColor),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black
                                .withValues(alpha: isDark ? 0.18 : 0.025),
                            blurRadius: 8,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: _buildKpiColumn(
                              "TOTAL",
                              "$_apiTotalLeads",
                              context.textPrimary,
                            ),
                          ),
                          _buildSummaryDivider(),
                          Expanded(
                            child: _buildKpiColumn(
                              "NEW",
                              "$_apiNewLeads",
                              const Color(0xFF059669),
                            ),
                          ),
                          _buildSummaryDivider(),
                          Expanded(
                            child: _buildKpiColumn(
                              "PIPELINE",
                              "$_apiInPipeline",
                              const Color(0xFFD97706),
                            ),
                          ),
                          _buildSummaryDivider(),
                          Expanded(
                            flex: 2,
                            child: _buildKpiColumn(
                              "DISBURSED",
                              disbursedText,
                              const Color(0xFF059669),
                            ),
                          ),
                        ],
                      ),
                    ),

                    if (_stageFilter == "RTO Process (RTO Person)" ||
                        _stageFilter == "RTO Done" ||
                        RbacHelper.effectiveRoleName(context, listen: true)
                            .toLowerCase()
                            .contains('rto')) ...[
                      const SizedBox(height: 10),

                      // 3. RTO Agents • Running Cases Bar (shown only on RTO context)
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: context.cardBg,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: context.borderColor),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            RichText(
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              text: TextSpan(
                                children: [
                                  TextSpan(
                                    text: "RTO Agents",
                                    style: GoogleFonts.poppins(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                      color: context.textPrimary,
                                    ),
                                  ),
                                  TextSpan(
                                    text: "  •  ",
                                    style: GoogleFonts.poppins(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      color: context.textMuted,
                                    ),
                                  ),
                                  TextSpan(
                                    text: "Running Cases",
                                    style: GoogleFonts.poppins(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w600,
                                      color: context.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                Expanded(
                                  child: InkWell(
                                    onTap: () => setState(() {
                                      _rtoFilter = _rtoFilter == "running"
                                          ? "all"
                                          : "running";
                                    }),
                                    borderRadius: BorderRadius.circular(8),
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 10, vertical: 7),
                                      decoration: BoxDecoration(
                                        color: isDark
                                            ? const Color(0xFF059669)
                                                .withValues(
                                                    alpha:
                                                        _rtoFilter == "running"
                                                            ? 0.25
                                                            : 0.14)
                                            : (_rtoFilter == "running"
                                                ? const Color(0xFFD1FAE5)
                                                : const Color(0xFFECFDF5)),
                                        borderRadius: BorderRadius.circular(8),
                                        border: Border.all(
                                          color: _rtoFilter == "running"
                                              ? const Color(0xFF059669)
                                              : (isDark
                                                  ? const Color(0xFF059669)
                                                      .withValues(alpha: 0.4)
                                                  : const Color(0xFFA7F3D0)),
                                        ),
                                      ),
                                      child: Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.spaceBetween,
                                        children: [
                                          Text(
                                            "All Running",
                                            style: GoogleFonts.poppins(
                                              fontSize: 11,
                                              fontWeight: FontWeight.w600,
                                              color: isDark
                                                  ? const Color(0xFF34D399)
                                                  : const Color(0xFF047857),
                                            ),
                                          ),
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                                horizontal: 6, vertical: 1),
                                            decoration: const BoxDecoration(
                                              color: Color(0xFF059669),
                                              shape: BoxShape.circle,
                                            ),
                                            child: Text(
                                              "$runningCount",
                                              style: GoogleFonts.poppins(
                                                fontSize: 10,
                                                fontWeight: FontWeight.bold,
                                                color: Colors.white,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: InkWell(
                                    onTap: () => setState(() {
                                      _rtoFilter = _rtoFilter == "unassigned"
                                          ? "all"
                                          : "unassigned";
                                    }),
                                    borderRadius: BorderRadius.circular(8),
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 10, vertical: 7),
                                      decoration: BoxDecoration(
                                        color: isDark
                                            ? const Color(0xFFDC2626)
                                                .withValues(
                                                    alpha: _rtoFilter ==
                                                            "unassigned"
                                                        ? 0.25
                                                        : 0.14)
                                            : (_rtoFilter == "unassigned"
                                                ? const Color(0xFFFEE2E2)
                                                : const Color(0xFFFEF2F2)),
                                        borderRadius: BorderRadius.circular(8),
                                        border: Border.all(
                                          color: _rtoFilter == "unassigned"
                                              ? const Color(0xFFDC2626)
                                              : (isDark
                                                  ? const Color(0xFFDC2626)
                                                      .withValues(alpha: 0.4)
                                                  : const Color(0xFFFECACA)),
                                        ),
                                      ),
                                      child: Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.spaceBetween,
                                        children: [
                                          Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              const Icon(
                                                  Icons.warning_amber_rounded,
                                                  size: 13,
                                                  color: Color(0xFFDC2626)),
                                              const SizedBox(width: 4),
                                              Text(
                                                "Unassigned",
                                                style: GoogleFonts.poppins(
                                                  fontSize: 11,
                                                  fontWeight: FontWeight.w600,
                                                  color: isDark
                                                      ? const Color(0xFFF87171)
                                                      : const Color(0xFFB91C1C),
                                                ),
                                              ),
                                            ],
                                          ),
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                                horizontal: 6, vertical: 1),
                                            decoration: const BoxDecoration(
                                              color: Color(0xFFDC2626),
                                              shape: BoxShape.circle,
                                            ),
                                            child: Text(
                                              "$unassignedCount",
                                              style: GoogleFonts.poppins(
                                                fontSize: 10,
                                                fontWeight: FontWeight.bold,
                                                color: Colors.white,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                    const SizedBox(height: 10),

                    // 5. FILTERED RESULTS Header + Sort Toggle
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 7,
                              height: 7,
                              decoration: const BoxDecoration(
                                color: AppColors.primary,
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 6),
                            Text(
                              "FILTERED RESULTS",
                              style: GoogleFonts.poppins(
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                                letterSpacing: 0.4,
                                color: context.textSecondary,
                              ),
                            ),
                            const SizedBox(width: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 7, vertical: 1),
                              decoration: BoxDecoration(
                                color: context.borderColor,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Text(
                                "${filtered.length}",
                                style: GoogleFonts.poppins(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.bold,
                                  color: context.textPrimary,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              // Body List (Loading / Error / Empty / Cards)
              Expanded(
                child: _isLoadingApi && _apiLeads.isEmpty
                    ? const Center(
                        child:
                            CircularProgressIndicator(color: AppColors.primary),
                      )
                    : _apiError != null && _apiLeads.isEmpty
                        ? Center(
                            child: Padding(
                              padding: const EdgeInsets.all(24),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(Icons.error_outline,
                                      size: 42, color: Color(0xFFDC2626)),
                                  const SizedBox(height: 10),
                                  Text(
                                    _apiError!,
                                    textAlign: TextAlign.center,
                                    style: GoogleFonts.poppins(
                                      fontSize: 13,
                                      color: const Color(0xFF334155),
                                    ),
                                  ),
                                  const SizedBox(height: 12),
                                  ElevatedButton.icon(
                                    onPressed: _loadLeadsFromApi,
                                    icon: const Icon(Icons.refresh, size: 16),
                                    label: const Text("Retry"),
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: AppColors.primary,
                                      foregroundColor: Colors.white,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          )
                        : filtered.isEmpty
                            ? Center(
                                child: Text(
                                  "No Loan Leads Found",
                                  style: GoogleFonts.poppins(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                    color: const Color(0xFF64748B),
                                  ),
                                ),
                              )
                            : RefreshIndicator(
                                color: AppColors.primary,
                                onRefresh: _loadLeadsFromApi,
                                child: ListView.builder(
                                  physics:
                                      const AlwaysScrollableScrollPhysics(),
                                  padding:
                                      const EdgeInsets.fromLTRB(14, 4, 14, 92),
                                  itemCount: filtered.length,
                                  itemBuilder: (ctx, index) => _buildLeadCard(
                                      vm, filtered[index], index + 1),
                                ),
                              ),
              ),
            ],
          ),
          floatingActionButton: RbacHelper.hasActionAccess(
                  context, 'leads', 'create',
                  listen: true)
              ? FloatingActionButton.extended(
                  backgroundColor: const Color(0xFF003366),
                  icon: const Icon(Icons.add, color: Colors.white),
                  label: Text(
                    "Create Lead",
                    style: GoogleFonts.poppins(
                      fontWeight: FontWeight.w600,
                      fontSize: 13,
                      color: Colors.white,
                    ),
                  ),
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const CreateLoanLeadScreen(),
                      ),
                    );
                  },
                )
              : null,
        );
      },
    );
  }

  Widget _buildKpiColumn(String label, String value, Color valueColor) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label,
          style: GoogleFonts.poppins(
            fontSize: 9,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.5,
            color: context.textMuted,
          ),
        ),
        const SizedBox(height: 2),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            value,
            style: GoogleFonts.poppins(
              fontSize: 13.5,
              fontWeight: FontWeight.w700,
              color: valueColor,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSummaryDivider() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 4),
      width: 1,
      height: 26,
      color: context.borderColor,
    );
  }

  String _formatCompactDateTime(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty || trimmed == 'N/A') return 'N/A';
    final dt = DateTime.tryParse(trimmed.replaceFirst(' ', 'T'));
    if (dt == null) return trimmed;
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec'
    ];
    final hour12 = dt.hour % 12 == 0 ? 12 : dt.hour % 12;
    final min = dt.minute.toString().padLeft(2, '0');
    final ampm = dt.hour >= 12 ? 'PM' : 'AM';
    return '${dt.day} ${months[dt.month - 1]}, $hour12:$min $ampm';
  }

  void _showLeadDetailsDialog(CrmLeadModel lead) {
    final code = (lead.leadCode != null && lead.leadCode!.trim().isNotEmpty)
        ? (lead.leadCode!.startsWith('#')
            ? lead.leadCode!
            : '#${lead.leadCode}')
        : '#${lead.id}';
    final assignedVal =
        (lead.assignedTo != null && lead.assignedTo!.trim().isNotEmpty)
            ? lead.assignedTo!.trim()
            : (lead.sourcingManager != null &&
                    lead.sourcingManager!.trim().isNotEmpty
                ? lead.sourcingManager!.trim()
                : 'Unassigned');
    final sourceVal = lead.leadSource.trim().isNotEmpty
        ? '${lead.leadSource[0].toUpperCase()}${lead.leadSource.substring(1)}'
        : 'N/A';

    showCrmDetailDialog(
      context: context,
      isDarkMode: context.isDark,
      headerIcon: Icons.assignment_outlined,
      title: lead.name.trim().isNotEmpty ? lead.name.trim() : 'Customer',
      badgeText: '$code • ${lead.status}',
      summaryIcon: Icons.account_balance_wallet_outlined,
      summaryTitle: 'Req Loan: ${_formatCurrency(lead.amount)}',
      summarySubtitle: lead.type,
      rows: [
        CrmDetailRow(
          icon: Icons.phone_outlined,
          label: 'Phone',
          value: lead.phone.isNotEmpty ? lead.phone : 'N/A',
        ),
        CrmDetailRow(
          icon: Icons.mail_outline,
          label: 'Email',
          value: (lead.email != null &&
                  lead.email!.trim().isNotEmpty &&
                  lead.email!.toLowerCase() != 'null')
              ? lead.email!.trim()
              : 'N/A',
        ),
        CrmDetailRow(
          icon: Icons.payments_outlined,
          label: 'Monthly Income',
          value: _formatCurrency(lead.monthlyIncome),
        ),
        if ((lead.disbursedAmount ?? 0) > 0)
          CrmDetailRow(
            icon: Icons.verified_outlined,
            label: 'Disbursement Amount',
            value: _formatCurrency(lead.disbursedAmount, decimals: true),
          ),
        CrmDetailRow(
          icon: Icons.person_outline,
          label: 'Assigned To',
          value: assignedVal,
        ),
        CrmDetailRow(
          icon: Icons.business_outlined,
          label: 'Dealer',
          value: (lead.dealerName != null && lead.dealerName!.trim().isNotEmpty)
              ? lead.dealerName!.trim()
              : 'N/A',
        ),
        if (lead.carName != null && lead.carName!.trim().isNotEmpty)
          CrmDetailRow(
            icon: Icons.directions_car_outlined,
            label: 'Vehicle',
            value: lead.carName!.trim(),
          ),
        if (lead.employmentType != null &&
            lead.employmentType!.trim().isNotEmpty)
          CrmDetailRow(
            icon: Icons.work_outline,
            label: 'Employment',
            value: lead.employmentType!.trim(),
          ),
        CrmDetailRow(
          icon: Icons.source_outlined,
          label: 'Source',
          value: sourceVal,
        ),
        CrmDetailRow(
          icon: Icons.notes_outlined,
          label: 'Last Call Log',
          value: (lead.remarks != null && lead.remarks!.trim().isNotEmpty)
              ? lead.remarks!.trim()
              : 'N/A',
        ),
        CrmDetailRow(
          icon: Icons.event_outlined,
          label: 'Next Call',
          value: (lead.nextCallDate != null &&
                  lead.nextCallDate!.trim().isNotEmpty)
              ? lead.nextCallDate!.trim()
              : 'N/A',
        ),
        CrmDetailRow(
          icon: Icons.update_outlined,
          label: 'Updated',
          value: (lead.updatedAt != null && lead.updatedAt!.trim().isNotEmpty)
              ? lead.updatedAt!.trim()
              : lead.createdAt,
        ),
      ],
    );
  }

  Widget _buildCardTagChip({
    required String label,
    required Color bg,
    required Color border,
    required Color fg,
    IconData? icon,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3.5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(6),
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
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.poppins(
                fontSize: 10,
                fontWeight: FontWeight.w600,
                color: fg,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLeadCard(LeadsViewModel vm, CrmLeadModel lead, int index) {
    final statusCol = _statusColor(lead.status);
    final code = (lead.leadCode != null && lead.leadCode!.isNotEmpty)
        ? (lead.leadCode!.startsWith('#')
            ? lead.leadCode!
            : "#${lead.leadCode}")
        : "#${lead.id}";
    final customerName =
        lead.name.trim().isNotEmpty ? lead.name.trim() : 'Customer';
    final emailText = (lead.email != null &&
            lead.email!.trim().isNotEmpty &&
            lead.email!.toLowerCase() != 'null')
        ? lead.email!.trim()
        : 'N/A';
    final dealerText =
        (lead.dealerName != null && lead.dealerName!.trim().isNotEmpty)
            ? lead.dealerName!.trim()
            : 'N/A';
    final assignedName =
        (lead.assignedTo != null && lead.assignedTo!.trim().isNotEmpty)
            ? lead.assignedTo!.trim()
            : ((lead.sourcingManager != null &&
                    lead.sourcingManager!.trim().isNotEmpty)
                ? 'SM: ${lead.sourcingManager!.trim()}'
                : 'Unassigned');
    final isUnassigned = assignedName == 'Unassigned';
    final sourceLabel = lead.leadSource.trim().isNotEmpty
        ? '${lead.leadSource[0].toUpperCase()}${lead.leadSource.substring(1)}'
        : 'N/A';
    final lastCallText =
        (lead.lastCallDate != null && lead.lastCallDate!.trim().isNotEmpty)
            ? lead.lastCallDate!.trim()
            : 'N/A';
    final nextCallText =
        (lead.nextCallDate != null && lead.nextCallDate!.trim().isNotEmpty)
            ? lead.nextCallDate!.trim()
            : 'N/A';
    final uiNode = lead.rawJson?['ui'];
    final nextCallIsPast =
        uiNode is Map && (uiNode['next_call_is_past'] == true);
    final updatedText =
        (lead.updatedAt != null && lead.updatedAt!.trim().isNotEmpty)
            ? lead.updatedAt!.trim()
            : lead.createdAt;
    final hasDisbursement = (lead.disbursedAmount ?? 0) > 0;
    final loanTypeDisplay = (lead.loanSubType != null &&
            lead.loanSubType!.trim().isNotEmpty &&
            !lead.type.toLowerCase().contains(lead.loanSubType!.toLowerCase()))
        ? '${lead.type} - ${lead.loanSubType!.trim()}'
        : lead.type;
    final secondaryProfileTag =
        (lead.incomeSource != null && lead.incomeSource!.trim().isNotEmpty)
            ? lead.incomeSource!.trim()
            : ((lead.leadMovedBy != null && lead.leadMovedBy!.trim().isNotEmpty)
                ? lead.leadMovedBy!.trim()
                : null);

    return GestureDetector(
      onTap: () => _showLeadDetailsDialog(lead),
      child: Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: context.cardBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: context.borderColor),
        boxShadow: [
          BoxShadow(
            color:
                Colors.black.withValues(alpha: context.isDark ? 0.25 : 0.035),
            blurRadius: 12,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 1. Header Row: #Index #Code • Name + Status Pill
            Row(
              children: [
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 7, vertical: 2.5),
                  decoration: BoxDecoration(
                    color: context.surfaceBg,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    "#$index",
                    style: GoogleFonts.poppins(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                      color: context.textSecondary,
                    ),
                  ),
                ),
                const SizedBox(width: 7),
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
                            color: const Color(0xFF059669),
                          ),
                        ),
                        TextSpan(
                          text: "  •  ",
                          style: GoogleFonts.poppins(
                            fontSize: 12,
                            color: context.textMuted,
                          ),
                        ),
                        TextSpan(
                          text: customerName,
                          style: GoogleFonts.poppins(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                            color: context.textPrimary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                  decoration: BoxDecoration(
                    color: statusCol.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 6,
                        height: 6,
                        decoration: BoxDecoration(
                          color: statusCol,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 5),
                      Text(
                        lead.status.toUpperCase(),
                        style: GoogleFonts.poppins(
                          fontSize: 9.5,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.3,
                          color: statusCol,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),

            // 2. Contact + OTP Verification + WhatsApp + Assignee Row
            Row(
              children: [
                GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () {
                    if (lead.phone.isNotEmpty) {
                      vm.makePhoneCall(lead.phone);
                    }
                  },
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.phone_outlined,
                          size: 14, color: context.accentBlue),
                      const SizedBox(width: 5),
                      Text(
                        lead.phone.isNotEmpty ? lead.phone : 'N/A',
                        style: GoogleFonts.poppins(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: context.textPrimary,
                        ),
                      ),
                    ],
                  ),
                ),
                if (lead.isPhoneVerified != null) ...[
                  const SizedBox(width: 6),
                  Tooltip(
                    message: lead.isPhoneVerified! ? 'Verified' : 'Non-Verified',
                    child: Container(
                      width: 16,
                      height: 16,
                      decoration: BoxDecoration(
                        color: lead.isPhoneVerified!
                            ? const Color(0xFFDCFCE7)
                            : const Color(0xFFFEE2E2),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        lead.isPhoneVerified! ? Icons.check : Icons.close,
                        size: 11,
                        color: lead.isPhoneVerified!
                            ? const Color(0xFF16A34A)
                            : const Color(0xFFEF4444),
                      ),
                    ),
                  ),
                ],
                if (lead.phone.isNotEmpty) ...[
                  const SizedBox(width: 6),
                  GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => vm.openWhatsApp(lead.phone, lead.name),
                    child: const Icon(
                      Icons.chat_bubble_outline,
                      size: 14,
                      color: Color(0xFF059669),
                    ),
                  ),
                ],
                const Spacer(),
                GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => _openAssignLeadModal(lead),
                  child: _buildCardTagChip(
                    icon: Icons.person_outline,
                    label: assignedName,
                    bg: isUnassigned
                        ? (context.isDark
                            ? const Color(0xFF7F1D1D).withValues(alpha: 0.3)
                            : const Color(0xFFFEF2F2))
                        : (context.isDark
                            ? const Color(0xFF065F46).withValues(alpha: 0.3)
                            : const Color(0xFFECFDF5)),
                    border: isUnassigned
                        ? const Color(0xFFFECACA)
                        : const Color(0xFFA7F3D0),
                    fg: isUnassigned
                        ? const Color(0xFFDC2626)
                        : const Color(0xFF059669),
                  ),
                ),
              ],
            ),

            // Vehicle & RC Badge (matches Website car box + dark RC pill)
            if ((lead.carName != null && lead.carName!.trim().isNotEmpty) ||
                (lead.regNo != null && lead.regNo!.trim().isNotEmpty)) ...[
              const SizedBox(height: 7),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: context.surfaceBg,
                  borderRadius: BorderRadius.circular(7),
                  border: Border.all(color: context.borderColor),
                ),
                child: Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.directions_car_outlined,
                            size: 13.5, color: Color(0xFF059669)),
                        const SizedBox(width: 5),
                        Flexible(
                          child: Text(
                            (lead.carName != null &&
                                    lead.carName!.trim().isNotEmpty)
                                ? lead.carName!.trim()
                                : 'Vehicle Details',
                            style: GoogleFonts.poppins(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              color: context.textPrimary,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                    if (lead.regNo != null && lead.regNo!.trim().isNotEmpty)
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 6, vertical: 1.5),
                        decoration: BoxDecoration(
                          color: const Color(0xFF0F172A),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          "RC: ${lead.regNo!.trim().toUpperCase()}",
                          style: GoogleFonts.poppins(
                            fontSize: 9.5,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.4,
                            color: Colors.white,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ],

            // Dealer & Address Row (matches Website)
            const SizedBox(height: 6),
            Row(
              children: [
                Icon(Icons.storefront_outlined,
                    size: 13.5, color: context.textMuted),
                const SizedBox(width: 5),
                Expanded(
                  child: Text(
                    "Dealer: $dealerText",
                    style: GoogleFonts.poppins(
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                      color: context.textSecondary,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                if (lead.city != null && lead.city!.trim().isNotEmpty) ...[
                  const SizedBox(width: 8),
                  Icon(Icons.location_on_outlined,
                      size: 13.5, color: context.textMuted),
                  const SizedBox(width: 3),
                  Expanded(
                    child: Text(
                      lead.city!.trim(),
                      style: GoogleFonts.poppins(
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
                        color: context.textSecondary,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ],
            ),

            if (emailText != 'N/A') ...[
              const SizedBox(height: 4),
              Row(
                children: [
                  Icon(Icons.mail_outline,
                      size: 13.5, color: context.textMuted),
                  const SizedBox(width: 5),
                  Expanded(
                    child: Text(
                      emailText,
                      style: GoogleFonts.poppins(
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
                        color: context.textSecondary,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ],

            const SizedBox(height: 9),

            // 3. Unified Compact Tag Strip
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                _buildCardTagChip(
                  label: loanTypeDisplay,
                  bg: context.isDark
                      ? const Color(0xFF1E3A8A).withValues(alpha: 0.35)
                      : const Color(0xFFEFF6FF),
                  border: context.isDark
                      ? const Color(0xFF1D4ED8)
                      : const Color(0xFFDBEAFE),
                  fg: context.accentBlue,
                ),
                if (lead.caseType != null && lead.caseType!.trim().isNotEmpty)
                  _buildCardTagChip(
                    icon: Icons.all_inclusive_rounded,
                    label: lead.caseType!.trim(),
                    bg: context.isDark
                        ? const Color(0xFF065F46).withValues(alpha: 0.3)
                        : const Color(0xFFECFDF5),
                    border: const Color(0xFFD1FAE5),
                    fg: const Color(0xFF059669),
                  ),
                if (lead.employmentType != null &&
                    lead.employmentType!.trim().isNotEmpty)
                  _buildCardTagChip(
                    icon: Icons.work_outline,
                    label: lead.employmentType!.trim(),
                    bg: context.surfaceBg,
                    border: context.borderColor,
                    fg: context.textSecondary,
                  ),
                if (secondaryProfileTag != null)
                  _buildCardTagChip(
                    label: secondaryProfileTag,
                    bg: context.surfaceBg,
                    border: context.borderColor,
                    fg: context.textSecondary,
                  ),
                if (sourceLabel != 'N/A')
                  _buildCardTagChip(
                    label: sourceLabel,
                    bg: context.surfaceBg,
                    border: context.borderColor,
                    fg: context.textSecondary,
                  ),
              ],
            ),
            const SizedBox(height: 10),

            // 4. Unified Financial Highlight Strip (Single clean container)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
              decoration: BoxDecoration(
                color: context.surfaceBg,
                borderRadius: BorderRadius.circular(11),
                border: Border.all(color: context.borderColor),
              ),
              child: Column(
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              "MONTHLY INCOME",
                              style: GoogleFonts.poppins(
                                fontSize: 9,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 0.5,
                                color: context.textMuted,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              _formatCurrency(lead.monthlyIncome),
                              style: GoogleFonts.poppins(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: context.textPrimary,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                      Container(
                        margin: const EdgeInsets.symmetric(horizontal: 10),
                        width: 1,
                        height: 28,
                        color: context.borderColor,
                      ),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              "REQUIRED LOAN",
                              style: GoogleFonts.poppins(
                                fontSize: 9,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 0.5,
                                color: context.textMuted,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              _formatCurrency(lead.amount),
                              style: GoogleFonts.poppins(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: (lead.amount ?? 0) > 0
                                    ? const Color(0xFF059669)
                                    : context.textSecondary,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  if (hasDisbursement) ...[
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 7),
                      child: Divider(height: 1, color: context.borderColor),
                    ),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          "DISBURSED AMOUNT",
                          style: GoogleFonts.poppins(
                            fontSize: 9.5,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.4,
                            color: const Color(0xFF059669),
                          ),
                        ),
                        Text(
                          _formatCurrency(lead.disbursedAmount, decimals: true),
                          style: GoogleFonts.poppins(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                            color: const Color(0xFF059669),
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 9),

            // 5. Call Logs & Updated Footer (matches Website Last / Next dates + overdue highlight)
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text.rich(
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        TextSpan(
                          text: "Last: ",
                          style: GoogleFonts.poppins(
                            fontSize: 10.5,
                            color: context.textMuted,
                          ),
                          children: [
                            TextSpan(
                              text: _formatCompactDateTime(lastCallText),
                              style: GoogleFonts.poppins(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w600,
                                color: context.textPrimary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text.rich(
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        TextSpan(
                          text: "Next: ",
                          style: GoogleFonts.poppins(
                            fontSize: 10.5,
                            color: context.textMuted,
                          ),
                          children: [
                            TextSpan(
                              text: _formatCompactDateTime(nextCallText),
                              style: GoogleFonts.poppins(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w700,
                                color: nextCallIsPast && nextCallText != 'N/A'
                                    ? const Color(0xFFDC2626)
                                    : context.accentBlue,
                              ),
                            ),
                          ],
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
                        fontSize: 9,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.4,
                        color: context.textMuted,
                      ),
                    ),
                    const SizedBox(height: 1.5),
                    Text(
                      updatedText,
                      style: GoogleFonts.poppins(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: context.textSecondary,
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 10),
            Divider(height: 1, color: context.borderColor),
            const SizedBox(height: 10),

            // 6. Action Buttons matching Website (Call/Status, Documents, History, Edit, Delete)
            Row(
              children: [
                if (RbacHelper.canLeadAction(context,
                        leadFlag: lead.canStatus, action: 'status') ||
                    lead.canMove == true) ...[
                  Expanded(
                    child: _buildActionBtn(
                      icon: Icons.call_outlined,
                      tooltip: 'Call / Status',
                      bg: context.isDark
                          ? AppColors.primary.withValues(alpha: 0.22)
                          : const Color(0xFFEFF6FF),
                      fg: AppColors.primary,
                      borderColor: context.isDark
                          ? AppColors.primary.withValues(alpha: 0.45)
                          : const Color(0xFFBFDBFE),
                      onTap: () => _showUpdateStatusDialog(lead),
                    ),
                  ),
                  const SizedBox(width: 6),
                ],
                if (RbacHelper.canLeadAction(context,
                    leadFlag: lead.canViewDocuments, action: 'view')) ...[
                  Expanded(
                    child: _buildActionBtn(
                      icon: Icons.folder_open_outlined,
                      tooltip: 'View Lead Documents',
                      bg: const Color(0xFF0284C7),
                      fg: Colors.white,
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => LeadDocumentsScreen(lead: lead),
                          ),
                        );
                      },
                    ),
                  ),
                  const SizedBox(width: 6),
                ],
                Expanded(
                  child: _buildActionBtn(
                    icon: Icons.history_rounded,
                    tooltip: 'Activity Timeline',
                    bg: context.surfaceBg,
                    fg: context.textSecondary,
                    borderColor: context.borderColor,
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => LeadTimelineScreen(lead: lead),
                        ),
                      );
                    },
                  ),
                ),
                if (RbacHelper.canLeadAction(context,
                    leadFlag: lead.canEdit, action: 'edit')) ...[
                  const SizedBox(width: 6),
                  Expanded(
                    child: _buildActionBtn(
                      icon: Icons.edit_outlined,
                      bg: const Color(0xFFFFFBEB),
                      fg: const Color(0xFFD97706),
                      borderColor: const Color(0xFFFDE68A),
                      onTap: () async {
                        await Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => EditLoanLeadScreen(lead: lead),
                          ),
                        );
                        if (mounted) {
                          _loadLeadsFromApi();
                        }
                      },
                    ),
                  ),
                ],
                if (RbacHelper.canLeadAction(context,
                    leadFlag: lead.canDelete, action: 'delete')) ...[
                  const SizedBox(width: 6),
                  Expanded(
                    child: _buildActionBtn(
                      icon: Icons.delete_outline,
                      bg: const Color(0xFFFEF2F2),
                      fg: const Color(0xFFDC2626),
                      borderColor: const Color(0xFFFECACA),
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
                                  final messenger =
                                      ScaffoldMessenger.of(context);
                                  Navigator.pop(ctx);
                                  try {
                                    await vm.deleteLead(lead.id);
                                    if (mounted) {
                                      setState(() {
                                        _apiLeads
                                            .removeWhere((l) => l.id == lead.id);
                                      });
                                      _loadLeadsFromApi();
                                    }
                                    messenger.showSnackBar(
                                      SnackBar(
                                        content: Text("Lead $code deleted"),
                                        backgroundColor:
                                            const Color(0xFFDC2626),
                                      ),
                                    );
                                  } catch (e) {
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
                                child: const Text("Delete"),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
      ),
    );
  }

  Widget _buildActionBtn({
    required IconData icon,
    required Color bg,
    required Color fg,
    required VoidCallback onTap,
    String? tooltip,
    Color? borderColor,
  }) {
    final button = InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(9),
      child: Container(
        height: 36,
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(9),
          border: borderColor != null ? Border.all(color: borderColor) : null,
        ),
        alignment: Alignment.center,
        child: Icon(icon, size: 17, color: fg),
      ),
    );
    if (tooltip != null && tooltip.isNotEmpty) {
      return Tooltip(message: tooltip, child: button);
    }
    return button;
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
            if (isLoading &&
                errorMsg == null &&
                roleTypes.isEmpty &&
                allAdmins.isEmpty) {
              Future.microtask(() async {
                try {
                  final response = await DioClient().get(
                    ApiConfig.leadsStaffAdministrators,
                    queryParameters: {'lead_id': lead.id},
                  );
                  final data = response.data is Map
                      ? response.data['data'] ?? response.data
                      : null;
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
                    final rawAdmins = data['administrators'] ??
                        data['employees'] ??
                        data['staff'] ??
                        [];
                    if (rawAdmins is List) {
                      for (final a in rawAdmins) {
                        if (a is Map) {
                          parsedAdmins.add(Map<String, dynamic>.from(a));
                        }
                      }
                    }
                    final currentRole = data['current_role_id']?.toString() ??
                        data['role_id']?.toString();
                    final currentAdmin = data['current_admin_id']?.toString() ??
                        data['administrator_id']?.toString() ??
                        data['assigned_to']?.toString();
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
                      final rName =
                          (a['role_name'] ?? a['role'] ?? a['department'] ?? '')
                              .toString();
                      final rId = (a['role_id'] ?? rName).toString();
                      if (rName.isNotEmpty && seen.add(rId)) {
                        parsedRoles.add({'id': rId, 'name': rName});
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
                    final rId =
                        (a['role_id'] ?? a['role_name'] ?? a['role'] ?? '')
                            .toString();
                    return rId == selectedRoleId || rId.isEmpty;
                  }).toList();

            return Dialog(
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16)),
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
                        const Icon(Icons.person_add_alt_1_outlined,
                            color: Color(0xFF10B981), size: 20),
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
                          child: Icon(Icons.close,
                              size: 20, color: context.textSecondary),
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
                          style: GoogleFonts.poppins(
                              color: const Color(0xFFEF4444), fontSize: 13),
                        ),
                      )
                    else ...[
                      Row(
                        children: [
                          const Icon(Icons.badge_outlined,
                              size: 15, color: Color(0xFF10B981)),
                          const SizedBox(width: 6),
                          Text(
                            'SELECT ROLE TYPE ',
                            style: GoogleFonts.poppins(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                              color: context.textSecondary,
                            ),
                          ),
                          const Text('*',
                              style: TextStyle(
                                  color: Color(0xFFEF4444),
                                  fontWeight: FontWeight.bold)),
                        ],
                      ),
                      const SizedBox(height: 8),
                      DropdownButtonFormField<String>(
                        value: roleTypes.any((r) =>
                                (r['id'] ?? r['name']).toString() ==
                                selectedRoleId)
                            ? selectedRoleId
                            : null,
                        hint: Text('Select Role Type',
                            style: GoogleFonts.poppins(fontSize: 13)),
                        isExpanded: true,
                        decoration: InputDecoration(
                          contentPadding: const EdgeInsets.symmetric(
                              horizontal: 14, vertical: 12),
                          border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10)),
                        ),
                        items: roleTypes.map((r) {
                          final id = (r['id'] ?? r['name']).toString();
                          final name =
                              (r['name'] ?? r['label'] ?? id).toString();
                          return DropdownMenuItem(
                              value: id,
                              child: Text(name,
                                  style: GoogleFonts.poppins(fontSize: 13)));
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
                          const Icon(Icons.person_outline,
                              size: 15, color: Color(0xFF10B981)),
                          const SizedBox(width: 6),
                          Text(
                            'SELECT EMPLOYEE / ADMINISTRATOR ',
                            style: GoogleFonts.poppins(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                              color: context.textSecondary,
                            ),
                          ),
                          const Text('*',
                              style: TextStyle(
                                  color: Color(0xFFEF4444),
                                  fontWeight: FontWeight.bold)),
                        ],
                      ),
                      const SizedBox(height: 8),
                      DropdownButtonFormField<String>(
                        value: filteredAdmins.any((a) =>
                                (a['id'] ?? a['admin_id'] ?? a['name'])
                                    .toString() ==
                                selectedAdminId)
                            ? selectedAdminId
                            : null,
                        hint: Text('Select Employee / Administrator',
                            style: GoogleFonts.poppins(fontSize: 13)),
                        isExpanded: true,
                        decoration: InputDecoration(
                          contentPadding: const EdgeInsets.symmetric(
                              horizontal: 14, vertical: 12),
                          border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10)),
                        ),
                        items: filteredAdmins.map((a) {
                          final id = (a['id'] ?? a['admin_id'] ?? a['name'])
                              .toString();
                          final name =
                              (a['name'] ?? a['full_name'] ?? id).toString();
                          return DropdownMenuItem(
                              value: id,
                              child: Text(name,
                                  style: GoogleFonts.poppins(fontSize: 13)));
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
                            style: GoogleFonts.poppins(
                                fontSize: 14, fontWeight: FontWeight.w600),
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF06B6D4),
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10)),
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
