import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../../core/constants/api_config.dart';
import '../../core/network/dio_client.dart';
import '../../core/theme/app_colors.dart';
import '../../viewmodels/theme_viewmodel.dart';
import '../widgets/admin_profile_avatar.dart';
import '../widgets/custom_back_button.dart';

class BankPayoutRulesDetailScreen extends StatefulWidget {
  final Map<String, dynamic> bank;

  const BankPayoutRulesDetailScreen({super.key, required this.bank});

  @override
  State<BankPayoutRulesDetailScreen> createState() =>
      _BankPayoutRulesDetailScreenState();
}

class _BankPayoutRulesDetailScreenState
    extends State<BankPayoutRulesDetailScreen> {
  final DioClient _dioClient = DioClient();
  bool _isLoading = true;
  String? _error;
  List<Map<String, dynamic>> _rules = [];
  List<Map<String, dynamic>> _categories = [];
  Map<String, dynamic> _summary = {};

  @override
  void initState() {
    super.initState();
    _fetchBankRules();
  }

  Future<void> _fetchBankRules() async {
    final bankId =
        (widget.bank['bank_id'] ?? widget.bank['id'] ?? '').toString().trim();
    if (bankId.isEmpty) {
      setState(() {
        _rules = _extractRulesFromBank(widget.bank);
        _isLoading = false;
      });
      return;
    }
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final res = await _dioClient.get('${ApiConfig.inwardRules}/$bankId');
      final body = res.data;
      final list = <Map<String, dynamic>>[];
      final cats = <Map<String, dynamic>>[];
      Map<String, dynamic> summaryMap = {};

      if (body is Map) {
        final data = body['data'];
        if (data is Map) {
          if (data['summary'] is Map) {
            summaryMap = Map<String, dynamic>.from(data['summary']);
          }
          final rawCats = data['categories'];
          if (rawCats is List) {
            for (final c in rawCats) {
              if (c is Map) cats.add(Map<String, dynamic>.from(c));
            }
          }
          final raw = data['rules'] ?? data['items'] ?? data['data'] ?? const [];
          if (raw is List) {
            for (final item in raw) {
              if (item is Map) list.add(Map<String, dynamic>.from(item));
            }
          }
        } else {
          if (body['summary'] is Map) {
            summaryMap = Map<String, dynamic>.from(body['summary']);
          }
          final raw = body['rules'] ?? body['data'] ?? const [];
          if (raw is List) {
            for (final item in raw) {
              if (item is Map) list.add(Map<String, dynamic>.from(item));
            }
          }
        }
      } else if (body is List) {
        for (final item in body) {
          if (item is Map) list.add(Map<String, dynamic>.from(item));
        }
      }

      if (!mounted) return;
      setState(() {
        _summary = summaryMap;
        _categories = cats;
        _rules = list;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString().replaceFirst('Exception: ', '');
        _isLoading = false;
      });
    }
  }

  List<Map<String, dynamic>> _extractRulesFromBank(Map<String, dynamic> bank) {
    final raw = bank['rules'] ?? bank['products'] ?? bank['items'] ?? const [];
    final list = <Map<String, dynamic>>[];
    if (raw is List) {
      for (final item in raw) {
        if (item is Map) list.add(Map<String, dynamic>.from(item));
      }
    }
    return list;
  }

  @override
  Widget build(BuildContext context) {
    final isDark = context.watch<ThemeViewModel>().isDarkMode;
    final bankName =
        (widget.bank['bank_name'] ?? widget.bank['name'] ?? 'Bank').toString();
    final isActive = widget.bank['is_active'] != false &&
        widget.bank['status']?.toString().toLowerCase() != 'inactive';
    final rules = _rules;

    double sumRate = 0;
    int rateCount = 0;
    for (final r in rules) {
      final rawRate = r['base_payout'] ?? r['base_rate'] ?? r['rate'];
      final parsed = double.tryParse(rawRate?.toString() ?? '');
      if (parsed != null) {
        sumRate += parsed;
        rateCount++;
      }
    }
    final avgRate = _summary['avg_base_payout'] != null
        ? _summary['avg_base_payout'].toString()
        : (rateCount > 0 ? (sumRate / rateCount).toStringAsFixed(2) : '0.00');

    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF0F172A) : AppColors.background,
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showAddRuleDialog(isDark, advanced: false),
        backgroundColor: AppColors.primary,
        icon: const Icon(Icons.add, color: Colors.white),
        label: Text(
          'Add New Rule',
          style: GoogleFonts.poppins(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: Colors.white,
          ),
        ),
      ),
      appBar: AppBar(
        backgroundColor: isDark ? const Color(0xFF1E293B) : Colors.white,
        elevation: 0.5,
        leading: CustomBackButton(isDarkMode: isDark),
        title: Text(
          '$bankName — Payout Rules',
          style: GoogleFonts.poppins(
            fontSize: 15.5,
            fontWeight: FontWeight.bold,
            color: isDark ? Colors.white : const Color(0xFF0F172A),
          ),
          overflow: TextOverflow.ellipsis,
        ),
        actions: const [
          AdminProfileAvatar(),
          SizedBox(width: 14),
        ],
      ),
      body: _isLoading
          ? const Center(
              child: CircularProgressIndicator(color: AppColors.primary),
            )
          : _error != null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          _error!,
                          textAlign: TextAlign.center,
                          style: GoogleFonts.poppins(
                            fontSize: 13,
                            color: Colors.redAccent,
                          ),
                        ),
                        const SizedBox(height: 12),
                        ElevatedButton(
                          onPressed: _fetchBankRules,
                          child: const Text('Retry'),
                        ),
                      ],
                    ),
                  ),
                )
              : RefreshIndicator(
                  onRefresh: _fetchBankRules,
                  child: ListView(
                    padding: const EdgeInsets.all(14),
        children: [
                      // 4 Summary Cards (2x2 Grid)
          Row(
            children: [
              Expanded(
                child: _buildStatCard(
                  isDark: isDark,
                  title: 'SELECTED BANK',
                  value: bankName,
                  subtitle: isActive ? 'Active Partner' : 'Inactive',
                  accentColor: const Color(0xFF059669),
                  icon: Icons.account_balance_outlined,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _buildStatCard(
                  isDark: isDark,
                  title: 'PRODUCTS / RULES',
                  value: '${rules.length} Rules',
                  subtitle: 'Multi-Rule',
                  accentColor: const Color(0xFF0284C7),
                  icon: Icons.layers_outlined,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _buildStatCard(
                  isDark: isDark,
                  title: 'AVG BASE PAYOUT',
                  value: '$avgRate%',
                  subtitle: 'Standard rate average',
                  accentColor: const Color(0xFF10B981),
                  icon: Icons.percent_rounded,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _buildStatCard(
                  isDark: isDark,
                  title: 'DEDUCTIONS ACTIVE',
                  value: 'Tenure + ROI',
                  subtitle: 'All rules configured',
                  accentColor: const Color(0xFFD97706),
                  icon: Icons.filter_alt_outlined,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          if (rules.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 40),
              child: Center(
                child: Text(
                  'No rules configured for this bank',
                  style: GoogleFonts.poppins(
                    fontSize: 13.5,
                    color: isDark ? Colors.white60 : const Color(0xFF64748B),
                  ),
                ),
              ),
            )
          else
            ...rules.asMap().entries.map((entry) {
              final idx = entry.key + 1;
              final r = entry.value;
              final product = (r['product_name'] ??
                      r['loan_type'] ??
                      r['product'] ??
                      'Product')
                  .toString();
              final shortCode = (r['product_code'] ??
                      r['category_code'] ??
                      r['short_code'] ??
                      r['code'] ??
                      '')
                  .toString();
              final ruleName =
                  (r['rule_name'] ?? r['name'] ?? '$bankName - $product')
                      .toString();
              final rawEffective =
                  (r['effective_from'] ?? r['created_at'] ?? '').toString();
              final parsedEff = DateTime.tryParse(rawEffective);
              const months = [
                'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
                'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
              ];
              final effectiveFrom = parsedEff != null
                  ? '${parsedEff.toLocal().day} ${months[parsedEff.toLocal().month - 1]} ${parsedEff.toLocal().year}'
                  : rawEffective;
              final rawBase = double.tryParse(
                  (r['base_payout'] ?? r['base_rate'] ?? r['rate'] ?? '0')
                      .toString());
              final baseRate =
                  rawBase != null ? rawBase.toStringAsFixed(2) : '0.00';

              final tenureVal = double.tryParse(
                  (r['tenure_deduction'] ?? '').toString());
              final tenureThresh = r['tenure_threshold'] ??
                  r['min_tenure'] ??
                  r['tenure_months'];
              final tenureCond = tenureVal != null
                  ? (tenureThresh != null
                      ? '< ${tenureThresh}M → -${tenureVal.toStringAsFixed(2)}%'
                      : '-${tenureVal.toStringAsFixed(2)}%')
                  : (r['tenure_condition'] ?? r['tenure_deduction'] ?? '-')
                      .toString();

              final roiVal =
                  double.tryParse((r['roi_deduction'] ?? '').toString());
              final roiThresh =
                  r['roi_threshold'] ?? r['min_roi'] ?? r['roi_percent'];
              final roiCond = roiVal != null
                  ? (roiThresh != null
                      ? '< ${double.tryParse(roiThresh.toString())?.toStringAsFixed(2) ?? roiThresh}% → -${roiVal.toStringAsFixed(2)}%'
                      : '-${roiVal.toStringAsFixed(2)}%')
                  : (r['roi_condition'] ?? r['roi_deduction'] ?? '-')
                      .toString();
              final ruleActive = r['is_active'] != false &&
                  r['status']?.toString().toLowerCase() != 'inactive';

              return Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: isDark ? const Color(0xFF1E293B) : Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: isDark
                        ? const Color(0xFF334155)
                        : const Color(0xFFE2E8F0),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          '$idx',
                          style: GoogleFonts.poppins(
                            fontSize: 11.5,
                            fontWeight: FontWeight.bold,
                            color: isDark
                                ? Colors.white70
                                : const Color(0xFF475569),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            product,
                            style: GoogleFonts.poppins(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                              color: isDark
                                  ? Colors.white
                                  : const Color(0xFF0F172A),
                            ),
                          ),
                        ),
                        if (shortCode.isNotEmpty) ...[
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: isDark
                                  ? const Color(0xFF334155)
                                  : const Color(0xFFF1F5F9),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(
                              shortCode,
                              style: GoogleFonts.poppins(
                                fontSize: 9.5,
                                fontWeight: FontWeight.w600,
                                color: isDark
                                    ? Colors.white70
                                    : const Color(0xFF475569),
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                        ],
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 7, vertical: 2),
                          decoration: BoxDecoration(
                            color: ruleActive
                                ? const Color(0xFFECFDF5)
                                : const Color(0xFFFEF2F2),
                            borderRadius: BorderRadius.circular(5),
                          ),
                          child: Text(
                            ruleActive ? 'Active' : 'Inactive',
                            style: GoogleFonts.poppins(
                              fontSize: 9.5,
                              fontWeight: FontWeight.w600,
                              color: ruleActive
                                  ? const Color(0xFF059669)
                                  : const Color(0xFFDC2626),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      ruleName,
                      style: GoogleFonts.poppins(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color:
                            isDark ? Colors.white70 : const Color(0xFF334155),
                      ),
                    ),
                    if (effectiveFrom.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        'Effective From: $effectiveFrom',
                        style: GoogleFonts.poppins(
                          fontSize: 10.5,
                          color: isDark
                              ? Colors.white60
                              : const Color(0xFF64748B),
                        ),
                      ),
                    ],
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 6),
                          decoration: BoxDecoration(
                            color: const Color(0xFFECFDF5),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: const Color(0xFFA7F3D0)),
                          ),
                          child: Column(
                            children: [
                              Text(
                                'BASE RATE',
                                style: GoogleFonts.poppins(
                                  fontSize: 8.5,
                                  fontWeight: FontWeight.w700,
                                  color: const Color(0xFF059669),
                                ),
                              ),
                              Text(
                                '$baseRate%',
                                style: GoogleFonts.poppins(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w800,
                                  color: const Color(0xFF059669),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _buildDeductionBox(
                            isDark: isDark,
                            title: 'TENURE DEDUCTION',
                            value: tenureCond,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _buildDeductionBox(
                            isDark: isDark,
                            title: 'ROI DEDUCTION',
                            value: roiCond,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        SizedBox(
                          height: 30,
                          child: OutlinedButton.icon(
                            onPressed: () =>
                                _showAddRuleDialog(isDark, advanced: true),
                            icon: const Icon(Icons.tune_rounded,
                                size: 14, color: Color(0xFF10B981)),
                            label: Text(
                              'Advanced Form',
                              style: GoogleFonts.poppins(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: const Color(0xFF10B981),
                              ),
                            ),
                            style: OutlinedButton.styleFrom(
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 10),
                              side: const BorderSide(color: Color(0xFF10B981)),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(6),
                              ),
                            ),
                          ),
                        ),
                        const Spacer(),
                        InkWell(
                          onTap: () => _showEditRuleDialog(r, isDark),
                          borderRadius: BorderRadius.circular(6),
                          child: Container(
                            padding: const EdgeInsets.all(6),
                            decoration: BoxDecoration(
                              color: const Color(0xFFFFFBEB),
                              borderRadius: BorderRadius.circular(6),
                              border: Border.all(
                                  color: const Color(0xFFFDE68A)),
                            ),
                            child: const Icon(
                              Icons.edit_outlined,
                              size: 16,
                              color: Color(0xFFD97706),
                            ),
                          ),
                        ),
                        const SizedBox(width: 20),
                        InkWell(
                          onTap: () => _confirmDeleteRule(r, isDark),
                          borderRadius: BorderRadius.circular(6),
                          child: Container(
                            padding: const EdgeInsets.all(6),
                            decoration: BoxDecoration(
                              color: const Color(0xFFFEF2F2),
                              borderRadius: BorderRadius.circular(6),
                              border: Border.all(
                                  color: const Color(0xFFFECACA)),
                            ),
                            child: const Icon(
                              Icons.delete_outline,
                              size: 16,
                              color: Color(0xFFDC2626),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              );
            }),
                    ],
                  ),
                ),
    );
  }

  Future<void> _showAddRuleDialog(bool isDark, {bool advanced = false}) async {
    final bankId =
        (widget.bank['bank_id'] ?? widget.bank['id'] ?? '').toString().trim();
    final nameCtrl = TextEditingController();
    final rateCtrl = TextEditingController();
    final tenureThreshCtrl = TextEditingController(text: '36');
    final tenureCtrl = TextEditingController(text: '0');
    final roiThreshCtrl = TextEditingController(text: '12');
    final roiCtrl = TextEditingController(text: '0');
    String? selectedCategoryId = _categories.isNotEmpty
        ? (_categories.first['id'] ?? '').toString()
        : null;
    String status = 'Active';
    final todayStr = DateTime.now().toIso8601String().split('T').first;

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (dCtx, setDState) => AlertDialog(
          backgroundColor: isDark ? const Color(0xFF1E293B) : Colors.white,
          title: Text(
            advanced ? 'Add New Rule (Advanced)' : 'Add New Rule',
            style: GoogleFonts.poppins(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: isDark ? Colors.white : const Color(0xFF0F172A),
            ),
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (_categories.isNotEmpty) ...[
                  DropdownButtonFormField<String>(
                    initialValue: selectedCategoryId,
                    isExpanded: true,
                    decoration: const InputDecoration(labelText: 'Product / Category'),
                    items: _categories.map((c) {
                      final cid = (c['id'] ?? '').toString();
                      final cname = (c['name'] ?? c['code'] ?? cid).toString();
                      return DropdownMenuItem(value: cid, child: Text(cname));
                    }).toList(),
                    onChanged: (v) => setDState(() => selectedCategoryId = v),
                  ),
                  const SizedBox(height: 10),
                ],
                TextField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(labelText: 'Rule Name'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: rateCtrl,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(labelText: 'Base Rate (%)'),
                ),
                if (advanced) ...[
                  const SizedBox(height: 10),
                  TextField(
                    controller: tenureThreshCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                        labelText: 'Tenure Threshold (Months)'),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: tenureCtrl,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    decoration:
                        const InputDecoration(labelText: 'Tenure Deduction (%)'),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: roiThreshCtrl,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    decoration:
                        const InputDecoration(labelText: 'ROI Threshold (%)'),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: roiCtrl,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    decoration:
                        const InputDecoration(labelText: 'ROI Deduction (%)'),
                  ),
                ],
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  initialValue: status,
                  decoration: const InputDecoration(labelText: 'Status'),
                  items: const ['Active', 'Inactive']
                      .map((s) => DropdownMenuItem(value: s, child: Text(s)))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setDState(() => status = v);
                  },
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () async {
                Navigator.pop(ctx);
                try {
                  await _dioClient.post(
                    ApiConfig.inwardRulesSave,
                    data: {
                      if (bankId.isNotEmpty) 'bank_id': int.tryParse(bankId) ?? bankId,
                      if (selectedCategoryId != null &&
                          selectedCategoryId!.isNotEmpty)
                        'category_id':
                            int.tryParse(selectedCategoryId!) ?? selectedCategoryId,
                      'rule_name': nameCtrl.text.trim(),
                      'base_payout': double.tryParse(rateCtrl.text.trim()) ?? 0,
                      'tenure_threshold':
                          int.tryParse(tenureThreshCtrl.text.trim()) ?? 36,
                      'tenure_deduction':
                          double.tryParse(tenureCtrl.text.trim()) ?? 0,
                      'roi_threshold':
                          double.tryParse(roiThreshCtrl.text.trim()) ?? 12,
                      'roi_deduction':
                          double.tryParse(roiCtrl.text.trim()) ?? 0,
                      'effective_from': todayStr,
                      'status': status,
                    },
                  );
                  if (!mounted) return;
                  _fetchBankRules();
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Payout rule saved successfully!'),
                      backgroundColor: Color(0xFF10B981),
                    ),
                  );
                } catch (e) {
                  if (!mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(e.toString().replaceFirst('Exception: ', '')),
                      backgroundColor: Colors.redAccent,
                    ),
                  );
                }
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showEditRuleDialog(
      Map<String, dynamic> rule, bool isDark) async {
    final ruleId = (rule['id'] ?? '').toString().trim();
    final rateCtrl = TextEditingController(
      text: (rule['base_payout'] ?? rule['base_rate'] ?? rule['rate'] ?? '')
          .toString(),
    );
    final nameCtrl = TextEditingController(
      text: (rule['rule_name'] ?? rule['name'] ?? '').toString(),
    );
    final tenureThreshCtrl = TextEditingController(
      text: (rule['tenure_threshold'] ?? 36).toString(),
    );
    final tenureDedCtrl = TextEditingController(
      text: (rule['tenure_deduction'] ?? 0).toString(),
    );
    final roiThreshCtrl = TextEditingController(
      text: (rule['roi_threshold'] ?? 12).toString(),
    );
    final roiDedCtrl = TextEditingController(
      text: (rule['roi_deduction'] ?? 0).toString(),
    );
    String effectiveFrom = (rule['effective_from'] ?? '')
            .toString()
            .trim()
            .isNotEmpty
        ? rule['effective_from'].toString().trim().split('T').first
        : DateTime.now().toIso8601String().split('T').first;
    String status =
        rule['status']?.toString() == 'Inactive' ? 'Inactive' : 'Active';

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (dCtx, setDState) => AlertDialog(
          backgroundColor: isDark ? const Color(0xFF1E293B) : Colors.white,
          title: Text(
            'Edit Payout Rule',
            style: GoogleFonts.poppins(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: isDark ? Colors.white : const Color(0xFF0F172A),
            ),
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(labelText: 'Rule Name'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: rateCtrl,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(labelText: 'Base Rate (%)'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: tenureThreshCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                      labelText: 'Tenure Threshold (Months)'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: tenureDedCtrl,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration:
                      const InputDecoration(labelText: 'Tenure Deduction (%)'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: roiThreshCtrl,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration:
                      const InputDecoration(labelText: 'ROI Threshold (%)'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: roiDedCtrl,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration:
                      const InputDecoration(labelText: 'ROI Deduction (%)'),
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  initialValue: status,
                  decoration: const InputDecoration(labelText: 'Status'),
                  items: const ['Active', 'Inactive']
                      .map((s) => DropdownMenuItem(value: s, child: Text(s)))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setDState(() => status = v);
                  },
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () async {
                Navigator.pop(ctx);
                if (ruleId.isEmpty) return;
                try {
                  await _dioClient.post(
                    ApiConfig.inwardRulesSave,
                    data: {
                      'rule_id': int.tryParse(ruleId) ?? ruleId,
                      'rule_name': nameCtrl.text.trim(),
                      'base_payout': double.tryParse(rateCtrl.text.trim()) ?? 0,
                      'tenure_threshold':
                          int.tryParse(tenureThreshCtrl.text.trim()) ?? 36,
                      'tenure_deduction':
                          double.tryParse(tenureDedCtrl.text.trim()) ?? 0,
                      'roi_threshold':
                          double.tryParse(roiThreshCtrl.text.trim()) ?? 12,
                      'roi_deduction':
                          double.tryParse(roiDedCtrl.text.trim()) ?? 0,
                      'effective_from': effectiveFrom,
                      'status': status,
                    },
                  );
                  if (!mounted) return;
                  _fetchBankRules();
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Payout rule updated successfully!'),
                      backgroundColor: Color(0xFF10B981),
                    ),
                  );
                } catch (e) {
                  if (!mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(e.toString().replaceFirst('Exception: ', '')),
                      backgroundColor: Colors.redAccent,
                    ),
                  );
                }
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _confirmDeleteRule(
      Map<String, dynamic> rule, bool isDark) async {
    final ruleId = (rule['id'] ?? '').toString().trim();
    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: isDark ? const Color(0xFF1E293B) : Colors.white,
        title: Text(
          'Delete Rule?',
          style: GoogleFonts.poppins(
            fontSize: 15,
            fontWeight: FontWeight.w700,
            color: isDark ? Colors.white : const Color(0xFF0F172A),
          ),
        ),
        content: const Text('Are you sure you want to delete this payout rule?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent),
            onPressed: () async {
              Navigator.pop(ctx);
              if (ruleId.isEmpty) return;
              try {
                await _dioClient.delete('${ApiConfig.inwardRules}/$ruleId');
                if (!mounted) return;
                _fetchBankRules();
              } catch (e) {
                if (!mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(e.toString().replaceFirst('Exception: ', '')),
                    backgroundColor: Colors.redAccent,
                  ),
                );
              }
            },
            child: const Text('Delete', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  Widget _buildStatCard({
    required bool isDark,
    required String title,
    required String value,
    required String subtitle,
    required Color accentColor,
    required IconData icon,
  }) {
    return Container(
      height: 70,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E293B) : Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0),
        ),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: accentColor.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, size: 18, color: accentColor),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    title,
                    style: GoogleFonts.poppins(
                      fontSize: 9,
                      fontWeight: FontWeight.w700,
                      color: isDark ? Colors.white60 : const Color(0xFF64748B),
                    ),
                  ),
                ),
                Text(
                  value,
                  style: GoogleFonts.poppins(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w800,
                    color: accentColor,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    subtitle,
                    style: GoogleFonts.poppins(
                      fontSize: 9,
                      color: isDark ? Colors.white60 : const Color(0xFF64748B),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDeductionBox({
    required bool isDark,
    required String title,
    required String value,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF0F172A) : const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: GoogleFonts.poppins(
              fontSize: 8.5,
              fontWeight: FontWeight.w700,
              color: isDark ? Colors.white60 : const Color(0xFF64748B),
            ),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            style: GoogleFonts.poppins(
              fontSize: 10.5,
              fontWeight: FontWeight.w600,
              color: isDark ? Colors.white : const Color(0xFF334155),
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}
