import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_colors.dart';
import '../../viewmodels/payout_viewmodel.dart';
import '../widgets/admin_profile_avatar.dart';
import '../widgets/crm_drawer.dart';
import '../widgets/custom_back_button.dart';

class PayoutOperationsScreen extends StatefulWidget {
  const PayoutOperationsScreen({super.key});

  @override
  State<PayoutOperationsScreen> createState() => _PayoutOperationsScreenState();
}

class _PayoutOperationsScreenState extends State<PayoutOperationsScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  // Records Tab
  bool _loadingRecords = true;
  Map<String, dynamic> _stats = {};
  List<Map<String, dynamic>> _records = [];
  String _recordStatus = 'ALL';
  final TextEditingController _recordSearchCtrl = TextEditingController();

  // Calculator Tab
  dynamic _calcCategoryId;
  int? _calcBankId;
  final TextEditingController _calcAmountCtrl =
      TextEditingController(text: "500000");
  final TextEditingController _calcRoiCtrl =
      TextEditingController(text: "12.5");
  final TextEditingController _calcTenureCtrl =
      TextEditingController(text: "48");
  bool _calculating = false;
  Map<String, dynamic>? _calcResult;

  // Slabs & Approvals Tab
  bool _loadingSlabs = true;
  List<Map<String, dynamic>> _slabs = [];
  List<Map<String, dynamic>> _approvals = [];

  // PDD Pending Tab
  bool _loadingPdd = true;
  List<Map<String, dynamic>> _pddBuckets = [];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadAll();
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    _recordSearchCtrl.dispose();
    _calcAmountCtrl.dispose();
    _calcRoiCtrl.dispose();
    _calcTenureCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadAll() async {
    final vm = context.read<PayoutViewModel>();
    await vm.fetchOptions();
    if (!mounted) return;
    if (_calcCategoryId == null && vm.categoryOptions.isNotEmpty) {
      _calcCategoryId = vm.categoryOptions.first['id'];
    }
    if (_calcBankId == null && vm.bankOptions.isNotEmpty) {
      _calcBankId = int.tryParse(vm.bankOptions.first['id'].toString());
    }
    await Future.wait([
      _loadRecords(),
      _loadSlabsAndApprovals(),
      _loadPddPending(),
    ]);
  }

  Future<void> _loadRecords() async {
    setState(() => _loadingRecords = true);
    final vm = context.read<PayoutViewModel>();
    try {
      final results = await Future.wait([
        vm.fetchPayoutStats(),
        vm.fetchPayoutRecords(
          search: _recordSearchCtrl.text,
          status: _recordStatus,
        ),
      ]);
      if (!mounted) return;
      setState(() {
        _stats = results[0] as Map<String, dynamic>;
        _records = results[1] as List<Map<String, dynamic>>;
        _loadingRecords = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loadingRecords = false);
    }
  }

  Future<void> _loadSlabsAndApprovals() async {
    setState(() => _loadingSlabs = true);
    final vm = context.read<PayoutViewModel>();
    try {
      final results = await Future.wait([
        vm.fetchSlabs(type: 'OUTWARD'),
        vm.fetchApprovals(),
      ]);
      if (!mounted) return;
      final approvalsData = results[1] as Map<String, dynamic>;
      final rawReq = approvalsData['data'];
      final approvalsList = <Map<String, dynamic>>[];
      if (rawReq is List) {
        approvalsList.addAll(
            rawReq.whereType<Map>().map((e) => Map<String, dynamic>.from(e)));
      } else if (rawReq is Map && rawReq['data'] is List) {
        approvalsList.addAll((rawReq['data'] as List)
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e)));
      }
      setState(() {
        _slabs = results[0] as List<Map<String, dynamic>>;
        _approvals = approvalsList;
        _loadingSlabs = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loadingSlabs = false);
    }
  }

  Future<void> _loadPddPending() async {
    setState(() => _loadingPdd = true);
    final vm = context.read<PayoutViewModel>();
    try {
      final data = await vm.fetchPddPending();
      if (!mounted) return;
      final dNode = data['data'] is Map
          ? Map<String, dynamic>.from(data['data'] as Map)
          : data;
      final rawBuckets =
          dNode['dealers'] ?? dNode['buckets'] ?? dNode['dealer_buckets'] ?? [];
      setState(() {
        _pddBuckets = rawBuckets is List
            ? rawBuckets
                .whereType<Map>()
                .map((e) => Map<String, dynamic>.from(e))
                .toList()
            : [];
        _loadingPdd = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loadingPdd = false);
    }
  }

  Future<void> _runCalculation() async {
    final amount = double.tryParse(_calcAmountCtrl.text.trim()) ?? 0;
    final roi = double.tryParse(_calcRoiCtrl.text.trim()) ?? 0;
    final tenure = int.tryParse(_calcTenureCtrl.text.trim()) ?? 0;
    if (_calcCategoryId == null || amount <= 0 || tenure <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Please enter valid Category, Amount, ROI & Tenure"),
          backgroundColor: Color(0xFFEF4444),
        ),
      );
      return;
    }

    setState(() => _calculating = true);
    try {
      final res = await context.read<PayoutViewModel>().calculatePayout(
            categoryId: _calcCategoryId,
            amount: amount,
            roi: roi,
            tenure: tenure,
            bankId: _calcBankId,
          );
      if (!mounted) return;
      setState(() {
        _calcResult = res;
        _calculating = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _calculating = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString().replaceFirst('Exception: ', '')),
          backgroundColor: const Color(0xFFEF4444),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.scaffoldBg,
      drawer: const CrmDrawer(),
      appBar: AppBar(
        backgroundColor: context.cardBg,
        elevation: 0,
        leading: const CustomBackButton(),
        title: Text(
          "Payout Operations",
          style: GoogleFonts.poppins(
            fontSize: 17,
            fontWeight: FontWeight.w700,
            color: context.textPrimary,
          ),
        ),
        actions: const [
          Padding(
            padding: EdgeInsets.only(right: 12),
            child: AdminProfileAvatar(),
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          isScrollable: true,
          labelColor: const Color(0xFF0284C7),
          unselectedLabelColor: context.textMuted,
          indicatorColor: const Color(0xFF0284C7),
          tabs: const [
            Tab(text: "Records"),
            Tab(text: "Calculator"),
            Tab(text: "Slabs & Approvals"),
            Tab(text: "PDD Pending"),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildRecordsTab(),
          _buildCalculatorTab(),
          _buildSlabsAndApprovalsTab(),
          _buildPddTab(),
        ],
      ),
    );
  }

  Widget _buildRecordsTab() {
    return RefreshIndicator(
      onRefresh: _loadRecords,
      child: ListView(
        padding: const EdgeInsets.all(14),
        children: [
          if (_stats.isNotEmpty)
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                _statBox("Total Records", "${_stats['total_records'] ?? _records.length}"),
                _statBox("Pending Lock", "${_stats['calculated_count'] ?? 0}"),
                _statBox("Paid Count", "${_stats['paid_count'] ?? 0}"),
              ],
            ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _recordSearchCtrl,
                  onSubmitted: (_) => _loadRecords(),
                  decoration: InputDecoration(
                    hintText: "Search lead ID / customer...",
                    prefixIcon: const Icon(Icons.search, size: 18),
                    isDense: true,
                    filled: true,
                    fillColor: context.cardBg,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: BorderSide(color: context.borderColor),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              DropdownButton<String>(
                value: _recordStatus,
                items: const ['ALL', 'CALCULATED', 'LOCKED', 'INVOICED', 'PAID']
                    .map((s) => DropdownMenuItem(value: s, child: Text(s)))
                    .toList(),
                onChanged: (v) {
                  if (v != null) {
                    setState(() => _recordStatus = v);
                    _loadRecords();
                  }
                },
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (_loadingRecords)
            const Padding(
              padding: EdgeInsets.all(32),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (_records.isEmpty)
            Padding(
              padding: const EdgeInsets.all(32),
              child: Center(
                child: Text("No payout records found.",
                    style: GoogleFonts.poppins(color: context.textMuted)),
              ),
            )
          else
            ..._records.map((rec) {
              final lead = rec['lead'] is Map
                  ? Map<String, dynamic>.from(rec['lead'] as Map)
                  : <String, dynamic>{};
              final dealer = rec['dealer'] is Map
                  ? Map<String, dynamic>.from(rec['dealer'] as Map)
                  : <String, dynamic>{};
              final bank = rec['bank'] is Map
                  ? Map<String, dynamic>.from(rec['bank'] as Map)
                  : <String, dynamic>{};
              final outward = rec['outward'] is Map
                  ? Map<String, dynamic>.from(rec['outward'] as Map)
                  : <String, dynamic>{};
              final recId = int.tryParse((rec['id'] ?? '').toString()) ?? 0;
              final status = (rec['status'] ?? 'CALCULATED').toString();

              return Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: context.cardBg,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: context.borderColor),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            "${lead['applicant_name'] ?? 'Lead'} (${lead['lead_id'] ?? '#$recId'})",
                            style: GoogleFonts.poppins(
                                fontSize: 13.5, fontWeight: FontWeight.w700),
                          ),
                        ),
                        PopupMenuButton<String>(
                          onSelected: (nextStatus) async {
                            final ok = await context
                                .read<PayoutViewModel>()
                                .updateRecordStatus(recId, nextStatus);
                            if (ok) _loadRecords();
                          },
                          itemBuilder: (_) => const [
                            PopupMenuItem(
                                value: 'CALCULATED', child: Text('CALCULATED')),
                            PopupMenuItem(value: 'LOCKED', child: Text('LOCKED')),
                            PopupMenuItem(
                                value: 'INVOICED', child: Text('INVOICED')),
                            PopupMenuItem(value: 'PAID', child: Text('PAID')),
                          ],
                          child: Chip(
                            label: Text(status,
                                style: const TextStyle(fontSize: 11)),
                          ),
                        ),
                      ],
                    ),
                    Text(
                      "Bank: ${bank['name'] ?? '--'} • Dealer: ${dealer['name'] ?? '--'}",
                      style: GoogleFonts.poppins(
                          fontSize: 11.5, color: context.textSecondary),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      "Disbursed: ${rec['disbursed_amount_formatted'] ?? '₹0'} • Outward: ${outward['amount_formatted'] ?? '₹0'} (${outward['final_pct'] ?? 0}%)",
                      style: GoogleFonts.poppins(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: const Color(0xFF10B981)),
                    ),
                  ],
                ),
              );
            }),
        ],
      ),
    );
  }

  Widget _buildCalculatorTab() {
    final vm = context.watch<PayoutViewModel>();
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: context.cardBg,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: context.borderColor),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                "Dual Payout Calculator",
                style: GoogleFonts.poppins(
                    fontSize: 15, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 12),
              if (vm.categoryOptions.isNotEmpty)
                DropdownButtonFormField<dynamic>(
                  value: _calcCategoryId,
                  decoration: InputDecoration(
                    labelText: "Loan Category",
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10)),
                  ),
                  items: vm.categoryOptions
                      .map((c) => DropdownMenuItem<dynamic>(
                            value: c['id'],
                            child: Text((c['name'] ?? c['code']).toString()),
                          ))
                      .toList(),
                  onChanged: (v) => setState(() => _calcCategoryId = v),
                ),
              const SizedBox(height: 10),
              if (vm.bankOptions.isNotEmpty)
                DropdownButtonFormField<int>(
                  value: _calcBankId,
                  decoration: InputDecoration(
                    labelText: "Bank",
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10)),
                  ),
                  items: vm.bankOptions
                      .map((b) => DropdownMenuItem<int>(
                            value: int.tryParse(b['id'].toString()),
                            child: Text((b['name'] ?? 'Bank').toString()),
                          ))
                      .toList(),
                  onChanged: (v) => setState(() => _calcBankId = v),
                ),
              const SizedBox(height: 10),
              TextField(
                controller: _calcAmountCtrl,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: "Loan Amount (₹)",
                  border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10)),
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _calcRoiCtrl,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      decoration: InputDecoration(
                        labelText: "ROI (%)",
                        border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10)),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextField(
                      controller: _calcTenureCtrl,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(
                        labelText: "Tenure (Months)",
                        border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10)),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                height: 44,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF0284C7),
                    foregroundColor: Colors.white,
                  ),
                  onPressed: _calculating ? null : _runCalculation,
                  child: _calculating
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                              strokeWidth: 2, color: Colors.white),
                        )
                      : const Text("Calculate Payout"),
                ),
              ),
            ],
          ),
        ),
        if (_calcResult != null) ...[
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: context.cardBg,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0xFF10B981)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: _calcResult!.entries
                  .map((e) => Padding(
                        padding: const EdgeInsets.symmetric(vertical: 3),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(e.key,
                                style: GoogleFonts.poppins(
                                    fontSize: 12, color: context.textMuted)),
                            Text("${e.value}",
                                style: GoogleFonts.poppins(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w600)),
                          ],
                        ),
                      ))
                  .toList(),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildSlabsAndApprovalsTab() {
    if (_loadingSlabs) {
      return const Center(child: CircularProgressIndicator());
    }
    return RefreshIndicator(
      onRefresh: _loadSlabsAndApprovals,
      child: ListView(
        padding: const EdgeInsets.all(14),
        children: [
          Text(
            "Slab Change Approvals (${_approvals.length})",
            style:
                GoogleFonts.poppins(fontSize: 14, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          if (_approvals.isEmpty)
            Text("No pending approval requests.",
                style: GoogleFonts.poppins(
                    fontSize: 12, color: context.textMuted))
          else
            ..._approvals.map((req) {
              final id = int.tryParse((req['id'] ?? '').toString()) ?? 0;
              final status = (req['status'] ?? 'PENDING').toString();
              return Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: context.cardBg,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: context.borderColor),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text("Request #$id",
                            style: GoogleFonts.poppins(
                                fontWeight: FontWeight.w700)),
                        Text(status,
                            style: GoogleFonts.poppins(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w600,
                                color: const Color(0xFF0284C7))),
                      ],
                    ),
                    const SizedBox(height: 6),
                    if (status == 'PENDING')
                      Row(
                        children: [
                          ElevatedButton(
                            style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFF10B981),
                                foregroundColor: Colors.white),
                            onPressed: () async {
                              final ok = await context
                                  .read<PayoutViewModel>()
                                  .processApproval(
                                    requestId: id,
                                    decision: 'APPROVE',
                                    approverRole: 'SUPERADMIN',
                                  );
                              if (ok) _loadSlabsAndApprovals();
                            },
                            child: const Text("Approve"),
                          ),
                          const SizedBox(width: 8),
                          OutlinedButton(
                            onPressed: () async {
                              final ok = await context
                                  .read<PayoutViewModel>()
                                  .processApproval(
                                    requestId: id,
                                    decision: 'REJECT',
                                    approverRole: 'SUPERADMIN',
                                  );
                              if (ok) _loadSlabsAndApprovals();
                            },
                            child: const Text("Reject"),
                          ),
                        ],
                      ),
                  ],
                ),
              );
            }),
          const Divider(height: 24),
          Text(
            "Outward Payout Slabs (${_slabs.length})",
            style:
                GoogleFonts.poppins(fontSize: 14, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          ..._slabs.map((slab) {
            final bankName = slab['bank'] is Map
                ? (slab['bank']['name'] ?? 'All Banks').toString()
                : 'All Banks';
            final catName = slab['category'] is Map
                ? (slab['category']['name'] ?? 'Category').toString()
                : 'Category';
            return ListTile(
              dense: true,
              contentPadding: EdgeInsets.zero,
              title: Text("$bankName • $catName",
                  style: GoogleFonts.poppins(
                      fontSize: 12.5, fontWeight: FontWeight.w600)),
              subtitle: Text(
                  "Base: ${slab['base_payout_percentage'] ?? 0}% • Min: ${slab['min_amount'] ?? 0} - Max: ${slab['max_amount'] ?? '∞'}",
                  style: GoogleFonts.poppins(fontSize: 11)),
            );
          }),
        ],
      ),
    );
  }

  Widget _buildPddTab() {
    if (_loadingPdd) {
      return const Center(child: CircularProgressIndicator());
    }
    return RefreshIndicator(
      onRefresh: _loadPddPending,
      child: ListView(
        padding: const EdgeInsets.all(14),
        children: [
          if (_pddBuckets.isEmpty)
            Padding(
              padding: const EdgeInsets.all(32),
              child: Center(
                child: Text("No PDD pending dealer buckets.",
                    style: GoogleFonts.poppins(color: context.textMuted)),
              ),
            )
          else
            ..._pddBuckets.map((b) {
              return Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: context.cardBg,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: context.borderColor),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text((b['dealer_name'] ?? 'Dealer').toString(),
                              style: GoogleFonts.poppins(
                                  fontSize: 13.5, fontWeight: FontWeight.w700)),
                          Text(
                              "${b['role_name'] ?? ''} • Pending Leads: ${b['pending_count'] ?? 0}",
                              style: GoogleFonts.poppins(
                                  fontSize: 11.5, color: context.textMuted)),
                        ],
                      ),
                    ),
                    Text(
                      "₹${b['pending_payout'] ?? 0}",
                      style: GoogleFonts.poppins(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                          color: const Color(0xFFF59E0B)),
                    ),
                  ],
                ),
              );
            }),
        ],
      ),
    );
  }

  Widget _statBox(String label, String val) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: context.cardBg,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: context.borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(val,
              style: GoogleFonts.poppins(
                  fontSize: 15, fontWeight: FontWeight.w700)),
          Text(label,
              style:
                  GoogleFonts.poppins(fontSize: 11, color: context.textMuted)),
        ],
      ),
    );
  }
}
