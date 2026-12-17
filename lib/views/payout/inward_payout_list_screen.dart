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

class InwardPayoutListScreen extends StatefulWidget {
  const InwardPayoutListScreen({super.key});

  @override
  State<InwardPayoutListScreen> createState() => _InwardPayoutListScreenState();
}

class _InwardPayoutListScreenState extends State<InwardPayoutListScreen> {
  final DioClient _dioClient = DioClient();
  bool _isLoading = true;
  String? _error;

  Map<String, dynamic> _summary = {};
  List<Map<String, dynamic>> _items = [];

  DateTime? _fromDate;
  DateTime? _toDate;
  String _selectedBank = 'all';
  String _selectedSm = 'all';
  String _selectedAsm = 'all';

  List<Map<String, String>> _bankOptions = [
    {'value': 'all', 'label': '-- All Banks --'}
  ];
  List<Map<String, String>> _smOptions = [
    {'value': 'all', 'label': '-- All SM --'}
  ];
  List<Map<String, String>> _asmOptions = [
    {'value': 'all', 'label': '-- All ASM --'}
  ];

  @override
  void initState() {
    super.initState();
    _fetchList();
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
    final reg = RegExp(r'\B(?=(\d{3})+(?!\d))');
    final formattedInt = parts[0].replaceAllMapped(reg, (m) => ',');
    return '₹ $formattedInt.${parts[1]}';
  }

  Future<void> _fetchList() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final res = await _dioClient.get(
        ApiConfig.inwardPayouts,
        queryParameters: {
          'from_date': _fmtDateParam(_fromDate),
          'to_date': _fmtDateParam(_toDate),
          'bank_id': _selectedBank,
          'sm_id': _selectedSm,
          'asm_id': _selectedAsm,
          'page': 1,
        },
      );
      final body = res.data;
      Map<String, dynamic> summaryMap = {};
      final list = <Map<String, dynamic>>[];

      if (body is Map) {
        final data = body['data'];
        if (data is Map) {
          if (data['summary'] is Map) {
            summaryMap = Map<String, dynamic>.from(data['summary']);
          }
          final raw = data['items'] ?? data['data'] ?? const [];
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
      final sms = <Map<String, String>>[
        {'value': 'all', 'label': '-- All SM --'}
      ];
      final asms = <Map<String, String>>[
        {'value': 'all', 'label': '-- All ASM --'}
      ];

      if (body is Map && body['data'] is Map) {
        final data = body['data'] as Map;
        final rawBanks = data['banks'] ?? data['bank_list'];
        if (rawBanks is List) {
          for (final b in rawBanks) {
            if (b is Map && b['id'] != null && b['name'] != null) {
              banks.add({'value': b['id'].toString(), 'label': b['name'].toString()});
            }
          }
        }
        final rawSms = data['sms'] ?? data['sm_list'] ?? data['sales_managers'];
        if (rawSms is List) {
          for (final s in rawSms) {
            if (s is Map && s['id'] != null) {
              final label = (s['full_name'] ?? s['name'] ?? '').toString();
              if (label.isNotEmpty) {
                sms.add({'value': s['id'].toString(), 'label': label});
              }
            }
          }
        }
        final rawAsms = data['asms'] ?? data['asm_list'];
        if (rawAsms is List) {
          for (final a in rawAsms) {
            if (a is Map && a['id'] != null) {
              final label = (a['full_name'] ?? a['name'] ?? '').toString();
              if (label.isNotEmpty) {
                asms.add({'value': a['id'].toString(), 'label': label});
              }
            }
          }
        }
      }

      if (!mounted) return;
      setState(() {
        _summary = summaryMap;
        _items = list;
        if (banks.length > 1) _bankOptions = banks;
        if (sms.length > 1) _smOptions = sms;
        if (asms.length > 1) _asmOptions = asms;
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
    final picked = await showDatePicker(
      context: context,
      initialDate: (isFrom ? _fromDate : _toDate) ?? DateTime.now(),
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
      _selectedSm = 'all';
      _selectedAsm = 'all';
    });
    _fetchList();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = context.watch<ThemeViewModel>().isDarkMode;
    final disbursedLeads = _summary['approved_count'] ?? _items.length;
    final totalVolume = _summary['total_disbursed_volume'] ?? 0;
    final totalNetPayout = _summary['total_calculated_payout'] ?? 0;
    final volNum = double.tryParse(totalVolume.toString()) ?? 0;
    final payNum = double.tryParse(totalNetPayout.toString()) ?? 0;
    final avgRate = _summary['avg_payout_rate'] != null
        ? _summary['avg_payout_rate'].toString()
        : (volNum > 0 ? ((payNum / volNum) * 100).toStringAsFixed(3) : '0.000');

    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF0F172A) : AppColors.background,
      drawer: const CrmDrawer(),
      appBar: AppBar(
        backgroundColor: isDark ? const Color(0xFF1E293B) : Colors.white,
        elevation: 0.5,
        leading: CustomBackButton(isDarkMode: isDark),
        title: Text(
          'Payout List',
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
                          onPressed: _fetchList,
                          child: const Text('Retry'),
                        ),
                      ],
                    ),
                  ),
                )
              : RefreshIndicator(
                  onRefresh: _fetchList,
                  child: ListView(
                    padding: const EdgeInsets.all(14),
                    children: [
                      // 2x2 Summary Cards
                      Row(
                        children: [
                          Expanded(
                            child: _buildStatCard(
                              isDark: isDark,
                              title: 'DISBURSED LEADS',
                              value: '$disbursedLeads',
                              bgColor: isDark
                                  ? const Color(0xFF064E3B).withValues(alpha: 0.35)
                                  : const Color(0xFFECFDF5),
                              accentColor: const Color(0xFF059669),
                              icon: Icons.check_circle_outline_rounded,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: _buildStatCard(
                              isDark: isDark,
                              title: 'TOTAL DISBURSED VOLUME',
                              value: _fmtCurrency(totalVolume),
                              bgColor: isDark
                                  ? const Color(0xFF1E3A8A).withValues(alpha: 0.35)
                                  : const Color(0xFFEFF6FF),
                              accentColor: const Color(0xFF2563EB),
                              icon: Icons.payments_outlined,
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
                              title: 'TOTAL NET PAYOUT',
                              value: _fmtCurrency(totalNetPayout),
                              bgColor: isDark
                                  ? const Color(0xFF064E3B).withValues(alpha: 0.35)
                                  : const Color(0xFFECFDF5),
                              accentColor: const Color(0xFF059669),
                              icon: Icons.account_balance_wallet_outlined,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: _buildStatCard(
                              isDark: isDark,
                              title: 'AVG PAYOUT RATE',
                              value: '$avgRate%',
                              bgColor: isDark
                                  ? const Color(0xFF78350F).withValues(alpha: 0.35)
                                  : const Color(0xFFFFFBEB),
                              accentColor: const Color(0xFFD97706),
                              icon: Icons.percent_rounded,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),

                      // Filter Card
                      Container(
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
                                    label: 'SM',
                                    value: _selectedSm,
                                    items: _smOptions,
                                    allLabel: '-- All SM --',
                                    onChanged: (v) =>
                                        setState(() => _selectedSm = v ?? 'all'),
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
                                    label: 'ASM',
                                    value: _selectedAsm,
                                    items: _asmOptions,
                                    allLabel: '-- All ASM --',
                                    onChanged: (v) => setState(
                                        () => _selectedAsm = v ?? 'all'),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                SizedBox(
                                  height: 40,
                                  child: ElevatedButton.icon(
                                    onPressed: _fetchList,
                                    icon: const Icon(Icons.filter_alt_outlined,
                                        size: 16, color: Colors.white),
                                    label: Text(
                                      'Filter Leads',
                                      style: GoogleFonts.poppins(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                        color: Colors.white,
                                      ),
                                    ),
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: const Color(0xFF0284C7),
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 12),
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

                      if (_items.isEmpty)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 40),
                          child: Center(
                            child: Text(
                              'No payout records found',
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
                          final dealer =
                              (item['dealer_name'] ?? item['dealer'] ?? '')
                                  .toString();
                          final sm =
                              (item['sm_name'] ?? item['sm'] ?? '').toString();
                          final payoutData = item['payout_data'] is Map
                              ? item['payout_data'] as Map
                              : const {};
                          final bank = (payoutData['bank_name'] ??
                                  item['bank_name'] ??
                                  item['bank'] ??
                                  'N/A')
                              .toString();
                          final product = (payoutData['product_display_name'] ??
                                  item['loan_type_label'] ??
                                  item['product'] ??
                                  item['loan_type'] ??
                                  '')
                              .toString();
                          final disbAmt = payoutData['approved_amount'] ??
                              item['approved_amount'] ??
                              item['disbursed_amount'] ??
                              0;
                          final inwardPayout =
                              payoutData['total_payout_amount'] ??
                                  item['total_payout_amount'] ??
                                  item['inward_payout'] ??
                                  0;
                          final rawPct = payoutData['tenure_deduction_pct'] ??
                              item['tenure_deduction_pct'] ??
                              0;
                          final payoutRate =
                              (double.tryParse(rawPct.toString()) ?? 0)
                                  .toStringAsFixed(2);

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
                                          rtoStatus,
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
                                  phone.isNotEmpty ? '$name ($phone)' : name,
                                  style: GoogleFonts.poppins(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                    color: isDark
                                        ? Colors.white
                                        : const Color(0xFF0F172A),
                                  ),
                                ),
                                if (dealer.isNotEmpty || sm.isNotEmpty) ...[
                                  const SizedBox(height: 2),
                                  Text(
                                    [
                                      if (dealer.isNotEmpty) 'Dealer: $dealer',
                                      if (sm.isNotEmpty) 'SM: $sm',
                                    ].join(' | '),
                                    style: GoogleFonts.poppins(
                                      fontSize: 11,
                                      color: isDark
                                          ? Colors.white60
                                          : const Color(0xFF64748B),
                                    ),
                                  ),
                                ],
                                const SizedBox(height: 6),
                                Text(
                                  bank,
                                  style: GoogleFonts.poppins(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: isDark
                                        ? Colors.white70
                                        : const Color(0xFF334155),
                                  ),
                                ),
                                if (product.isNotEmpty)
                                  Text(
                                    product,
                                    style: GoogleFonts.poppins(
                                      fontSize: 10.5,
                                      color: isDark
                                          ? Colors.white60
                                          : const Color(0xFF64748B),
                                    ),
                                  ),
                                const SizedBox(height: 10),
                                Row(
                                  children: [
                                    Expanded(
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 10, vertical: 7),
                                        decoration: BoxDecoration(
                                          color: isDark
                                              ? const Color(0xFF0F172A)
                                              : const Color(0xFFF8FAFC),
                                          borderRadius:
                                              BorderRadius.circular(8),
                                          border: Border.all(
                                            color: isDark
                                                ? const Color(0xFF334155)
                                                : const Color(0xFFE2E8F0),
                                          ),
                                        ),
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              'DISBURSED AMOUNT',
                                              style: GoogleFonts.poppins(
                                                fontSize: 9,
                                                fontWeight: FontWeight.w700,
                                                color: isDark
                                                    ? Colors.white60
                                                    : const Color(0xFF64748B),
                                              ),
                                            ),
                                            const SizedBox(height: 2),
                                            Text(
                                              _fmtCurrency(disbAmt),
                                              style: GoogleFonts.poppins(
                                                fontSize: 12.5,
                                                fontWeight: FontWeight.w700,
                                                color: isDark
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
                                          color: isDark
                                              ? const Color(0xFF064E3B)
                                                  .withValues(alpha: 0.25)
                                              : const Color(0xFFECFDF5),
                                          borderRadius:
                                              BorderRadius.circular(8),
                                          border: Border.all(
                                            color: const Color(0xFF059669)
                                                .withValues(alpha: 0.25),
                                          ),
                                        ),
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              'INWARD PAYOUT',
                                              style: GoogleFonts.poppins(
                                                fontSize: 9,
                                                fontWeight: FontWeight.w700,
                                                color: isDark
                                                    ? Colors.white60
                                                    : const Color(0xFF64748B),
                                              ),
                                            ),
                                            const SizedBox(height: 2),
                                            Text(
                                              '${_fmtCurrency(inwardPayout)} ($payoutRate%)',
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
                              ],
                            ),
                          );
                        }),
                    ],
                  ),
                ),
    );
  }

  Widget _buildStatCard({
    required bool isDark,
    required String title,
    required String value,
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
            radius: 16,
            backgroundColor: Colors.white,
            child: Icon(icon, size: 16, color: accentColor),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: GoogleFonts.poppins(
                    fontSize: 9,
                    fontWeight: FontWeight.w700,
                    color: isDark ? Colors.white70 : const Color(0xFF475569),
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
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
}
