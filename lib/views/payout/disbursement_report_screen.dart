import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../../core/constants/api_config.dart';
import '../../core/network/dio_client.dart';
import '../../core/theme/app_colors.dart';
import '../../viewmodels/theme_viewmodel.dart';
import '../widgets/admin_profile_avatar.dart';
import '../widgets/crm_drawer.dart';
import '../widgets/custom_back_button.dart';

class DisbursementReportScreen extends StatefulWidget {
  const DisbursementReportScreen({super.key});

  @override
  State<DisbursementReportScreen> createState() =>
      _DisbursementReportScreenState();
}

class _DisbursementReportScreenState extends State<DisbursementReportScreen> {
  final DioClient _dioClient = DioClient();
  bool _isLoading = true;
  String? _error;

  Map<String, dynamic> _summary = {};
  List<Map<String, dynamic>> _items = [];

  DateTime? _fromDate;
  DateTime? _toDate;
  String _selectedBank = 'all';
  String _selectedProduct = 'all';
  String _selectedCase = 'all';

  List<Map<String, String>> _bankOptions = [
    {'value': 'all', 'label': '-- All Banks --'}
  ];
  List<Map<String, String>> _productOptions = [
    {'value': 'all', 'label': '-- All Products --'}
  ];
  List<Map<String, String>> _caseOptions = [
    {'value': 'all', 'label': '-- All Cases --'}
  ];

  @override
  void initState() {
    super.initState();
    _fetchReport();
  }

  String _fmtDateParam(DateTime? d) {
    if (d == null) return '';
    return '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
  }

  String _fmtDateDisplay(DateTime? d) {
    if (d == null) return 'dd-mm-yyyy';
    return '${d.day.toString().padLeft(2, '0')}-${d.month.toString().padLeft(2, '0')}-${d.year}';
  }

  String _fmtCurrency(dynamic val) {
    final numVal = double.tryParse(val?.toString() ?? '') ?? 0;
    final fixed = numVal.toStringAsFixed(2);
    final parts = fixed.split('.');
    final intPart = parts[0];
    final decPart = parts[1];
    final reg = RegExp(r'\B(?=(\d{3})+(?!\d))');
    final formattedInt = intPart.replaceAllMapped(reg, (m) => ',');
    return '₹ $formattedInt.$decPart';
  }

  Future<void> _fetchReport() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final queryParams = <String, dynamic>{
        'from_date': _fmtDateParam(_fromDate),
        'to_date': _fmtDateParam(_toDate),
        'bank_id': _selectedBank,
        'loan_type': _selectedProduct,
        'case_type': _selectedCase,
        'page': 1,
      };
      final res = await _dioClient.get(
        ApiConfig.disbursementReport,
        queryParameters: queryParams,
      );
      final body = res.data;
      Map<String, dynamic> summaryMap = {};
      final list = <Map<String, dynamic>>[];

      if (body is Map) {
        final data = body['data'];
        if (data is Map) {
          if (data['filtered_summary'] is Map) {
            summaryMap = Map<String, dynamic>.from(data['filtered_summary']);
          } else if (data['summary'] is Map) {
            summaryMap = Map<String, dynamic>.from(data['summary']);
          }
          final raw =
              data['items'] ?? data['leads'] ?? data['data'] ?? const [];
          if (raw is List) {
            for (final item in raw) {
              if (item is Map) list.add(Map<String, dynamic>.from(item));
            }
          }
        } else {
          if (body['summary'] is Map) {
            summaryMap = Map<String, dynamic>.from(body['summary']);
          }
          final raw = body['items'] ?? body['data'] ?? const [];
          if (raw is List) {
            for (final item in raw) {
              if (item is Map) list.add(Map<String, dynamic>.from(item));
            }
          }
        }
      }

      final banks = <Map<String, String>>[
        {'value': 'all', 'label': '-- All Banks --'}
      ];
      final products = <Map<String, String>>[
        {'value': 'all', 'label': '-- All Products --'}
      ];
      final cases = <Map<String, String>>[
        {'value': 'all', 'label': '-- All Cases --'}
      ];

      if (body is Map && body['data'] is Map) {
        final data = body['data'] as Map;
        if (data['banks'] is List) {
          for (final b in data['banks'] as List) {
            if (b is Map && b['id'] != null && b['name'] != null) {
              banks.add({
                'value': b['id'].toString(),
                'label': b['name'].toString(),
              });
            }
          }
        }
        if (data['categories'] is List) {
          for (final c in data['categories'] as List) {
            if (c is Map && c['name'] != null) {
              products.add({
                'value': (c['code'] ?? c['id']).toString(),
                'label': c['name'].toString(),
              });
            }
          }
        }
        if (data['case_types'] is List) {
          for (final ct in data['case_types'] as List) {
            if (ct is Map && ct['value'] != null && ct['label'] != null) {
              cases.add({
                'value': ct['value'].toString(),
                'label': ct['label'].toString(),
              });
            }
          }
        }
      }

      if (!mounted) return;
      setState(() {
        _summary = summaryMap;
        _items = list;
        if (banks.length > 1) _bankOptions = banks;
        if (products.length > 1) _productOptions = products;
        if (cases.length > 1) _caseOptions = cases;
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

  Future<void> _pickDate(bool isFrom) async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: (isFrom ? _fromDate : _toDate) ?? now,
      firstDate: DateTime(2020),
      lastDate: DateTime(2030),
    );
    if (picked != null) {
      setState(() {
        if (isFrom) {
          _fromDate = picked;
        } else {
          _toDate = picked;
        }
      });
    }
  }

  void _resetFilters() {
    setState(() {
      _fromDate = null;
      _toDate = null;
      _selectedBank = 'all';
      _selectedProduct = 'all';
      _selectedCase = 'all';
    });
    _fetchReport();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = context.watch<ThemeViewModel>().isDarkMode;
    final totalDisbursed = _summary['disbursed'] ??
        _summary['total_disbursed_amount'] ??
        _summary['total_disbursed_volume'] ??
        0;
    final totalReleased =
        _summary['released'] ?? _summary['total_released_amount'] ?? 0;
    final balanceAmount = _summary['balance'] ??
        _summary['balance_disbursement_amount'] ??
        _summary['balance_amount'] ??
        0;
    final verifiedCount = _summary['cases'] ??
        _summary['verified_cases'] ??
        _summary['approved_count'] ??
        _items.length;

    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF0F172A) : AppColors.background,
      drawer: const CrmDrawer(),
      appBar: AppBar(
        backgroundColor: isDark ? const Color(0xFF1E293B) : Colors.white,
        elevation: 0.5,
        leading: CustomBackButton(isDarkMode: isDark),
        title: Text(
          'Disbursement Report',
          style: GoogleFonts.poppins(
            fontSize: 17,
            fontWeight: FontWeight.bold,
            color: isDark ? Colors.white : const Color(0xFF0F172A),
          ),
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
                          onPressed: _fetchReport,
                          child: const Text('Retry'),
                        ),
                      ],
                    ),
                  ),
                )
              : RefreshIndicator(
                  onRefresh: _fetchReport,
                  child: ListView(
                    padding: const EdgeInsets.all(14),
                    children: [
                      // Summary Cards (2 on top row + 1 full width)
                      Row(
                        children: [
                          Expanded(
                            child: _buildSummaryCard(
                              isDark: isDark,
                              title: 'TOTAL DISBURSED AMOUNT',
                              value: _fmtCurrency(totalDisbursed),
                              subtitle: '$verifiedCount Verified Cases',
                              bgColor: isDark
                                  ? const Color(0xFF064E3B)
                                      .withValues(alpha: 0.35)
                                  : const Color(0xFFECFDF5),
                              accentColor: const Color(0xFF059669),
                              icon: Icons.payments_outlined,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: _buildSummaryCard(
                              isDark: isDark,
                              title: 'TOTAL RELEASED AMOUNT',
                              value: _fmtCurrency(totalReleased),
                              subtitle: 'Funds released to parties',
                              bgColor: isDark
                                  ? const Color(0xFF1E3A8A)
                                      .withValues(alpha: 0.35)
                                  : const Color(0xFFEFF6FF),
                              accentColor: const Color(0xFF2563EB),
                              icon: Icons.account_balance_wallet_outlined,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      _buildSummaryCard(
                        isDark: isDark,
                        title: 'BALANCE DISBURSEMENT AMOUNT',
                        value: _fmtCurrency(balanceAmount),
                        subtitle:
                            'Disbursed - Released - Service - RTO Charges',
                        bgColor: isDark
                            ? const Color(0xFF78350F).withValues(alpha: 0.35)
                            : const Color(0xFFFFFBEB),
                        accentColor: const Color(0xFFD97706),
                        icon: Icons.balance_outlined,
                      ),
                      const SizedBox(height: 14),

                      // Filters Card
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color:
                              isDark ? const Color(0xFF1E293B) : Colors.white,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: isDark
                                ? const Color(0xFF334155)
                                : const Color(0xFFE2E8F0),
                          ),
                        ),
                        child: Column(
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: _buildDateBox(
                                    isDark: isDark,
                                    label: 'From Date',
                                    text: _fmtDateDisplay(_fromDate),
                                    onTap: () => _pickDate(true),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: _buildDateBox(
                                    isDark: isDark,
                                    label: 'To Date',
                                    text: _fmtDateDisplay(_toDate),
                                    onTap: () => _pickDate(false),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Row(
                              children: [
                                Expanded(
                                  child: _buildDropdown(
                                    isDark: isDark,
                                    label: 'Bank',
                                    value: _selectedBank,
                                    items: _bankOptions,
                                    allLabel: '-- All Banks --',
                                    onChanged: (v) => setState(
                                        () => _selectedBank = v ?? 'all'),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: _buildDropdown(
                                    isDark: isDark,
                                    label: 'Product',
                                    value: _selectedProduct,
                                    items: _productOptions,
                                    allLabel: '-- All Products --',
                                    onChanged: (v) => setState(
                                        () => _selectedProduct = v ?? 'all'),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Expanded(
                                  child: _buildDropdown(
                                    isDark: isDark,
                                    label: 'Case',
                                    value: _selectedCase,
                                    items: _caseOptions,
                                    allLabel: '-- All Cases --',
                                    onChanged: (v) => setState(
                                        () => _selectedCase = v ?? 'all'),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                SizedBox(
                                  height: 40,
                                  child: ElevatedButton.icon(
                                    onPressed: _fetchReport,
                                    icon: const Icon(Icons.filter_alt_outlined,
                                        size: 16, color: Colors.white),
                                    label: Text(
                                      'Filter',
                                      style: GoogleFonts.poppins(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                        color: Colors.white,
                                      ),
                                    ),
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: const Color(0xFF0284C7),
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 14),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 6),
                                InkWell(
                                  onTap: _resetFilters,
                                  borderRadius: BorderRadius.circular(8),
                                  child: Container(
                                    height: 40,
                                    width: 40,
                                    alignment: Alignment.center,
                                    decoration: BoxDecoration(
                                      border: Border.all(
                                        color: isDark
                                            ? const Color(0xFF475569)
                                            : const Color(0xFFCBD5E1),
                                      ),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Icon(
                                      Icons.refresh,
                                      size: 18,
                                      color: isDark
                                          ? Colors.white70
                                          : const Color(0xFF475569),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),

                      // Section Header
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Disbursed Leads Report',
                            style: GoogleFonts.poppins(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: isDark
                                  ? Colors.white
                                  : const Color(0xFF0F172A),
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: isDark
                                  ? const Color(0xFF1E293B)
                                  : Colors.white,
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(
                                color: isDark
                                    ? const Color(0xFF334155)
                                    : const Color(0xFFE2E8F0),
                              ),
                            ),
                            child: Text(
                              'Showing $verifiedCount Verified Leads',
                              style: GoogleFonts.poppins(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: isDark
                                    ? Colors.white70
                                    : const Color(0xFF334155),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),

                      if (_items.isEmpty)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 40),
                          child: Center(
                            child: Text(
                              'No disbursed leads found',
                              style: GoogleFonts.poppins(
                                fontSize: 13.5,
                                color: isDark
                                    ? Colors.white60
                                    : const Color(0xFF64748B),
                              ),
                            ),
                          ),
                        )
                      else
                        ..._items.asMap().entries.map((entry) {
                          final idx = entry.key + 1;
                          final item = entry.value;
                          final rawLeadId =
                              (item['lead_id'] ?? item['lead_code'] ?? item['id'] ?? idx)
                                  .toString();
                          final leadCode =
                              rawLeadId.startsWith('#') ? rawLeadId : '#$rawLeadId';
                          final rtoStatus = (item['status_label'] ??
                                  item['rto_status'] ??
                                  item['status'] ??
                                  '')
                              .toString();
                          final name = (item['full_name'] ??
                                  item['customer_name'] ??
                                  item['name'] ??
                                  '')
                              .toString();
                          final phone =
                              (item['phone_number'] ?? item['phone'] ?? '')
                                  .toString();
                          final disbDate =
                              (item['disbursed_date'] ?? item['date'] ?? '')
                                  .toString();
                          final bank =
                              (item['bank_name'] ?? item['bank'] ?? 'N/A')
                                  .toString();
                          final product = (item['loan_type_label'] ??
                                  item['product'] ??
                                  item['loan_type'] ??
                                  '')
                              .toString();
                          final rawCase = (item['dealer_case_type'] ??
                                  item['case_type'] ??
                                  '')
                              .toString()
                              .toLowerCase();
                          final caseType = rawCase == 'limit'
                              ? 'Limit Case'
                              : (rawCase == 'non_limit'
                                  ? 'Non-Limit Case'
                                  : rawCase);
                          final disbAmt = item['disbursed_amount'] ?? 0;
                          final relAmt = item['released_amount'] ?? 0;
                          final balAmt = item['balance_amount'] ?? 0;

                          return Container(
                            margin: const EdgeInsets.only(bottom: 12),
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: isDark
                                  ? const Color(0xFF1E293B)
                                  : Colors.white,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: isDark
                                    ? const Color(0xFF334155)
                                    : const Color(0xFFE2E8F0),
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.03),
                                  blurRadius: 8,
                                  offset: const Offset(0, 2),
                                ),
                              ],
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
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 7, vertical: 2),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFFE0F2FE),
                                        borderRadius: BorderRadius.circular(5),
                                      ),
                                      child: Text(
                                        leadCode,
                                        style: GoogleFonts.poppins(
                                          fontSize: 10.5,
                                          fontWeight: FontWeight.w700,
                                          color: const Color(0xFF0284C7),
                                        ),
                                      ),
                                    ),
                                    if (rtoStatus.isNotEmpty) ...[
                                      const Spacer(),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 7, vertical: 2),
                                        decoration: BoxDecoration(
                                          color: const Color(0xFFCCFBF1),
                                          borderRadius:
                                              BorderRadius.circular(5),
                                        ),
                                        child: Text(
                                          rtoStatus.toUpperCase(),
                                          style: GoogleFonts.poppins(
                                            fontSize: 9.5,
                                            fontWeight: FontWeight.w700,
                                            color: const Color(0xFF0F766E),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  phone.isNotEmpty ? '$name : $phone' : name,
                                  style: GoogleFonts.poppins(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                    color: isDark
                                        ? Colors.white
                                        : const Color(0xFF0F172A),
                                  ),
                                ),
                                if (disbDate.isNotEmpty) ...[
                                  const SizedBox(height: 2),
                                  Text(
                                    'Disbursed Date: $disbDate',
                                    style: GoogleFonts.poppins(
                                      fontSize: 11,
                                      color: isDark
                                          ? Colors.white60
                                          : const Color(0xFF64748B),
                                    ),
                                  ),
                                ],
                                const SizedBox(height: 6),
                                Row(
                                  children: [
                                    const Icon(Icons.account_balance_outlined,
                                        size: 13, color: Color(0xFF0F766E)),
                                    const SizedBox(width: 5),
                                    Expanded(
                                      child: Text(
                                        bank,
                                        style: GoogleFonts.poppins(
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.w600,
                                          color: isDark
                                              ? Colors.white70
                                              : const Color(0xFF334155),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                if (product.isNotEmpty ||
                                    caseType.isNotEmpty) ...[
                                  const SizedBox(height: 6),
                                  Wrap(
                                    spacing: 6,
                                    runSpacing: 4,
                                    children: [
                                      if (product.isNotEmpty)
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 8, vertical: 3),
                                          decoration: BoxDecoration(
                                            color: isDark
                                                ? const Color(0xFF334155)
                                                : const Color(0xFFF1F5F9),
                                            borderRadius:
                                                BorderRadius.circular(5),
                                          ),
                                          child: Text(
                                            product,
                                            style: GoogleFonts.poppins(
                                              fontSize: 10,
                                              fontWeight: FontWeight.w600,
                                              color: isDark
                                                  ? Colors.white70
                                                  : const Color(0xFF334155),
                                            ),
                                          ),
                                        ),
                                      if (caseType.isNotEmpty)
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 8, vertical: 3),
                                          decoration: BoxDecoration(
                                            color: const Color(0xFFE0F2FE),
                                            borderRadius:
                                                BorderRadius.circular(5),
                                          ),
                                          child: Text(
                                            caseType,
                                            style: GoogleFonts.poppins(
                                              fontSize: 10,
                                              fontWeight: FontWeight.w600,
                                              color: const Color(0xFF0284C7),
                                            ),
                                          ),
                                        ),
                                    ],
                                  ),
                                ],
                                const SizedBox(height: 10),
                                Row(
                                  children: [
                                    Expanded(
                                      child: _buildAmtCol(
                                        'DISBURSED AMT',
                                        _fmtCurrency(disbAmt),
                                        const Color(0xFF0D9488),
                                        isDark,
                                      ),
                                    ),
                                    Expanded(
                                      child: _buildAmtCol(
                                        'RELEASED AMT',
                                        _fmtCurrency(relAmt),
                                        const Color(0xFF16A34A),
                                        isDark,
                                      ),
                                    ),
                                    Expanded(
                                      child: _buildAmtCol(
                                        'BALANCE AMT',
                                        _fmtCurrency(balAmt),
                                        const Color(0xFFD97706),
                                        isDark,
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

  Widget _buildSummaryCard({
    required bool isDark,
    required String title,
    required String value,
    required String subtitle,
    required Color bgColor,
    required Color accentColor,
    required IconData icon,
  }) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: accentColor.withValues(alpha: 0.25)),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 18,
            backgroundColor: Colors.white,
            child: Icon(icon, size: 18, color: accentColor),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: GoogleFonts.poppins(
                    fontSize: 9.5,
                    fontWeight: FontWeight.w700,
                    color: isDark ? Colors.white70 : const Color(0xFF475569),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: GoogleFonts.poppins(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: accentColor,
                  ),
                ),
                Text(
                  subtitle,
                  style: GoogleFonts.poppins(
                    fontSize: 9.5,
                    color: accentColor,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDateBox({
    required bool isDark,
    required String label,
    required String text,
    required VoidCallback onTap,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: GoogleFonts.poppins(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: isDark ? Colors.white70 : const Color(0xFF334155),
          ),
        ),
        const SizedBox(height: 4),
        InkWell(
          onTap: onTap,
          child: Container(
            height: 40,
            padding: const EdgeInsets.symmetric(horizontal: 10),
            decoration: BoxDecoration(
              border: Border.all(
                color:
                    isDark ? const Color(0xFF475569) : const Color(0xFFCBD5E1),
              ),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  text,
                  style: GoogleFonts.poppins(
                    fontSize: 12,
                    color: isDark ? Colors.white70 : const Color(0xFF475569),
                  ),
                ),
                Icon(
                  Icons.calendar_today_outlined,
                  size: 14,
                  color: isDark ? Colors.white60 : const Color(0xFF64748B),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildDropdown({
    required bool isDark,
    required String label,
    required String value,
    required List<Map<String, String>> items,
    required String allLabel,
    required ValueChanged<String?> onChanged,
  }) {
    final validValues = items.map((e) => e['value']).toSet();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: GoogleFonts.poppins(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: isDark ? Colors.white70 : const Color(0xFF334155),
          ),
        ),
        const SizedBox(height: 4),
        Container(
          height: 40,
          padding: const EdgeInsets.symmetric(horizontal: 10),
          decoration: BoxDecoration(
            border: Border.all(
              color: isDark ? const Color(0xFF475569) : const Color(0xFFCBD5E1),
            ),
            borderRadius: BorderRadius.circular(8),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              value: validValues.contains(value) ? value : 'all',
              isExpanded: true,
              isDense: true,
              menuMaxHeight: 300,
              borderRadius: BorderRadius.circular(10),
              icon: Icon(
                Icons.keyboard_arrow_down_rounded,
                size: 18,
                color: isDark ? Colors.white60 : const Color(0xFF64748B),
              ),
              dropdownColor: isDark ? const Color(0xFF1E293B) : Colors.white,
              selectedItemBuilder: (context) => items
                  .map(
                    (e) => Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        e['label'] ?? allLabel,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.poppins(
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                          color:
                              isDark ? Colors.white : const Color(0xFF334155),
                        ),
                      ),
                    ),
                  )
                  .toList(),
              items: items
                  .map(
                    (e) => DropdownMenuItem(
                      value: e['value'],
                      child: Text(
                        e['label'] ?? allLabel,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.poppins(
                          fontSize: 12.5,
                          color:
                              isDark ? Colors.white : const Color(0xFF334155),
                        ),
                      ),
                    ),
                  )
                  .toList(),
              onChanged: onChanged,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildAmtCol(String label, String value, Color color, bool isDark) {
    return Container(
      margin: const EdgeInsets.only(right: 6),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 7),
      decoration: BoxDecoration(
        color: isDark
            ? color.withValues(alpha: 0.12)
            : color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withValues(alpha: 0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: GoogleFonts.poppins(
              fontSize: 8.5,
              fontWeight: FontWeight.w700,
              color: isDark ? Colors.white70 : const Color(0xFF64748B),
            ),
          ),
          const SizedBox(height: 2),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: GoogleFonts.poppins(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: color,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
