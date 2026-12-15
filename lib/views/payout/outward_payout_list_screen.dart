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

class OutwardPayoutListScreen extends StatefulWidget {
  const OutwardPayoutListScreen({super.key});

  @override
  State<OutwardPayoutListScreen> createState() =>
      _OutwardPayoutListScreenState();
}

class _OutwardPayoutListScreenState extends State<OutwardPayoutListScreen> {
  final DioClient _dioClient = DioClient();
  final TextEditingController _searchCtrl = TextEditingController();

  bool _isLoading = true;
  String? _error;

  Map<String, dynamic> _summary = {};
  List<Map<String, dynamic>> _items = [];

  String _selectedLoanType = 'all';
  String _selectedBank = 'all';
  String _selectedDealer = 'all';

  List<String> _loanTypeOptions = ['all'];
  List<String> _bankOptions = ['all'];
  List<String> _dealerOptions = ['all'];

  @override
  void initState() {
    super.initState();
    _fetchList();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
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
        ApiConfig.outwardPayouts,
        queryParameters: {
          'search': _searchCtrl.text.trim(),
          'loan_type': _selectedLoanType,
          'bank_id': _selectedBank,
          'dealer_id': _selectedDealer,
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

      final loanTypes = <String>{'all'};
      final banks = <String>{'all'};
      final dealers = <String>{'all'};
      for (final item in list) {
        final lt = (item['loan_type'] ?? item['product'] ?? '').toString().trim();
        final b = (item['bank_name'] ?? item['bank'] ?? '').toString().trim();
        final d =
            (item['dealer_name'] ?? item['dealer'] ?? '').toString().trim();
        if (lt.isNotEmpty) loanTypes.add(lt);
        if (b.isNotEmpty) banks.add(b);
        if (d.isNotEmpty) dealers.add(d);
      }

      if (!mounted) return;
      setState(() {
        _summary = summaryMap;
        _items = list;
        if (_loanTypeOptions.length <= 1) _loanTypeOptions = loanTypes.toList();
        if (_bankOptions.length <= 1) _bankOptions = banks.toList();
        if (_dealerOptions.length <= 1) _dealerOptions = dealers.toList();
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

  void _resetFilters() {
    _searchCtrl.clear();
    setState(() {
      _selectedLoanType = 'all';
      _selectedBank = 'all';
      _selectedDealer = 'all';
    });
    _fetchList();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = context.watch<ThemeViewModel>().isDarkMode;
    final disbursedLeads = _summary['approved_count'] ?? _items.length;
    final disbursedVolume = _summary['total_disbursed_volume'] ?? 0;
    final totalOutward = _summary['total_outward_payout'] ?? 0;
    final volNum = double.tryParse(disbursedVolume.toString()) ?? 0;
    final outNum = double.tryParse(totalOutward.toString()) ?? 0;
    final avgRate = _summary['avg_payout_rate'] != null
        ? _summary['avg_payout_rate'].toString()
        : (volNum > 0 ? ((outNum / volNum) * 100).toStringAsFixed(3) : '0.000');

    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF0F172A) : AppColors.background,
      drawer: const CrmDrawer(),
      appBar: AppBar(
        backgroundColor: isDark ? const Color(0xFF1E293B) : Colors.white,
        elevation: 0.5,
        leading: CustomBackButton(isDarkMode: isDark),
        title: Text(
          'Outward Payout List',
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
                              subtitle: 'Verified disbursed cases',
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
                              title: 'DISBURSED VOLUME',
                              value: _fmtCurrency(disbursedVolume),
                              subtitle: '',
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
                              title: 'TOTAL OUTWARD PAYOUT',
                              value: _fmtCurrency(totalOutward),
                              subtitle: '',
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
                              subtitle: '',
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
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Search Lead / Dealer',
                              style: GoogleFonts.poppins(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: isDark
                                    ? Colors.white70
                                    : const Color(0xFF334155),
                              ),
                            ),
                            const SizedBox(height: 4),
                            SizedBox(
                              height: 40,
                              child: TextField(
                                controller: _searchCtrl,
                                style: GoogleFonts.poppins(
                                  fontSize: 12,
                                  color: isDark ? Colors.white : Colors.black87,
                                ),
                                decoration: InputDecoration(
                                  hintText: 'Customer, Phone, Lead ID...',
                                  hintStyle: GoogleFonts.poppins(
                                    fontSize: 12,
                                    color: const Color(0xFF94A3B8),
                                  ),
                                  prefixIcon: const Icon(Icons.search, size: 17),
                                  contentPadding: const EdgeInsets.symmetric(
                                      horizontal: 10),
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(8),
                                    borderSide: BorderSide(
                                      color: isDark
                                          ? const Color(0xFF475569)
                                          : const Color(0xFFCBD5E1),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 10),
                            Row(
                              children: [
                                Expanded(
                                  child: _buildDropdown(
                                    isDark: isDark,
                                    label: 'Product / Loan Type',
                                    value: _selectedLoanType,
                                    items: _loanTypeOptions,
                                    allLabel: '-- All Loan Types --',
                                    onChanged: (v) => setState(
                                        () => _selectedLoanType = v ?? 'all'),
                                  ),
                                ),
                                const SizedBox(width: 8),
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
                              ],
                            ),
                            const SizedBox(height: 10),
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Expanded(
                                  child: _buildDropdown(
                                    isDark: isDark,
                                    label: 'Dealer',
                                    value: _selectedDealer,
                                    items: _dealerOptions,
                                    allLabel: '-- All Dealers --',
                                    onChanged: (v) => setState(
                                        () => _selectedDealer = v ?? 'all'),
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

                      if (_items.isEmpty)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 40),
                          child: Center(
                            child: Text(
                              'No outward payout records found',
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
                          final leadCode =
                              (item['lead_code'] ?? item['id'] ?? '#$idx')
                                  .toString();
                          final rtoStatus =
                              (item['rto_status'] ?? item['status'] ?? '')
                                  .toString();
                          final name =
                              (item['customer_name'] ?? item['name'] ?? '')
                                  .toString();
                          final phone = (item['phone'] ?? '').toString();
                          final dealer =
                              (item['dealer_name'] ?? item['dealer'] ?? '')
                                  .toString();
                          final sm =
                              (item['sm_name'] ?? item['sm'] ?? '').toString();
                          final bank =
                              (item['bank_name'] ?? item['bank'] ?? 'N/A')
                                  .toString();
                          final product =
                              (item['product'] ?? item['loan_type'] ?? '')
                                  .toString();
                          final disbAmt = item['disbursed_amount'] ?? 0;
                          final inwardAmt = item['inward_payout'] ??
                              item['calculated_payout'] ??
                              0;
                          final outwardAmt = item['outward_payout'] ?? 0;
                          final marginAmt = item['margin_amount'] ?? 0;
                          final payoutRate = item['payout_rate'] ?? '0.00';

                          return Container(
                            margin: const EdgeInsets.only(bottom: 10),
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: isDark
                                  ? const Color(0xFF1E293B)
                                  : Colors.white,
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
                                      const SizedBox(width: 6),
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
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            'DISBURSED & INWARD',
                                            style: GoogleFonts.poppins(
                                              fontSize: 9,
                                              fontWeight: FontWeight.w700,
                                              color: isDark
                                                  ? Colors.white60
                                                  : const Color(0xFF64748B),
                                            ),
                                          ),
                                          Text(
                                            _fmtCurrency(disbAmt),
                                            style: GoogleFonts.poppins(
                                              fontSize: 12,
                                              fontWeight: FontWeight.w700,
                                              color: isDark
                                                  ? Colors.white
                                                  : const Color(0xFF0F172A),
                                            ),
                                          ),
                                          Text(
                                            'Inward: ${_fmtCurrency(inwardAmt)}',
                                            style: GoogleFonts.poppins(
                                              fontSize: 10,
                                              color: const Color(0xFF059669),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            'OUTWARD PAYOUT & MARGIN',
                                            style: GoogleFonts.poppins(
                                              fontSize: 9,
                                              fontWeight: FontWeight.w700,
                                              color: isDark
                                                  ? Colors.white60
                                                  : const Color(0xFF64748B),
                                            ),
                                          ),
                                          Text(
                                            '${_fmtCurrency(outwardAmt)} ($payoutRate%)',
                                            style: GoogleFonts.poppins(
                                              fontSize: 12,
                                              fontWeight: FontWeight.w700,
                                              color: const Color(0xFF059669),
                                            ),
                                          ),
                                          Text(
                                            'Margin: ${_fmtCurrency(marginAmt)}',
                                            style: GoogleFonts.poppins(
                                              fontSize: 10,
                                              color: const Color(0xFF0284C7),
                                            ),
                                          ),
                                        ],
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
                if (subtitle.isNotEmpty)
                  Text(
                    subtitle,
                    style: GoogleFonts.poppins(
                      fontSize: 9,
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

  Widget _buildDropdown({
    required bool isDark,
    required String label,
    required String value,
    required List<String> items,
    required String allLabel,
    required ValueChanged<String?> onChanged,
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
              value: items.contains(value) ? value : 'all',
              isExpanded: true,
              isDense: true,
              borderRadius: BorderRadius.circular(10),
              icon: Icon(
                Icons.keyboard_arrow_down_rounded,
                size: 18,
                color: isDark ? Colors.white60 : const Color(0xFF64748B),
              ),
              dropdownColor: isDark ? const Color(0xFF1E293B) : Colors.white,
              items: items
                  .map(
                    (e) => DropdownMenuItem(
                      value: e,
                      child: Text(
                        e == 'all' ? allLabel : e,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.poppins(
                          fontSize: 12,
                          color: isDark ? Colors.white : const Color(0xFF334155),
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
