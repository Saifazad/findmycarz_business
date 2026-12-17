import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../core/constants/api_config.dart';
import '../../core/network/dio_client.dart';
import '../../core/theme/app_colors.dart';
import '../widgets/admin_profile_avatar.dart';
import '../widgets/crm_drawer.dart';
import '../widgets/custom_back_button.dart';

class DealersScreen extends StatefulWidget {
  const DealersScreen({super.key});

  @override
  State<DealersScreen> createState() => _DealersScreenState();
}

class _DealersScreenState extends State<DealersScreen> {
  final DioClient _dioClient = DioClient();
  final TextEditingController _searchCtrl = TextEditingController();

  bool _isLoading = true;
  String? _error;
  String _statusFilter = ''; // '' = All, '1' = Active, '2' = Unapproved, '0' = Inactive
  Map<String, dynamic> _stats = {};
  List<Map<String, dynamic>> _dealers = [];

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final results = await Future.wait([
        _dioClient.get(ApiConfig.dealersStats),
        _dioClient.get(
          ApiConfig.dealers,
          queryParameters: {
            'per_page': 50,
            if (_searchCtrl.text.trim().isNotEmpty)
              'search': _searchCtrl.text.trim(),
            if (_statusFilter.isNotEmpty) 'status': _statusFilter,
          },
        ),
      ]);

      final statsRes = results[0];
      final listRes = results[1];

      Map<String, dynamic> parsedStats = {};
      if (statsRes.statusCode == 200 && statsRes.data is Map) {
        final root = Map<String, dynamic>.from(statsRes.data as Map);
        parsedStats = root['data'] is Map
            ? Map<String, dynamic>.from(root['data'] as Map)
            : root;
      }

      final parsedDealers = <Map<String, dynamic>>[];
      if (listRes.statusCode == 200 && listRes.data is Map) {
        final root = Map<String, dynamic>.from(listRes.data as Map);
        final dataNode = root['data'];
        dynamic rawItems;
        if (dataNode is Map && dataNode['data'] is List) {
          rawItems = dataNode['data'];
        } else if (dataNode is Map && dataNode['items'] is List) {
          rawItems = dataNode['items'];
        } else if (dataNode is List) {
          rawItems = dataNode;
        }
        if (rawItems is List) {
          for (final item in rawItems) {
            if (item is Map) {
              parsedDealers.add(Map<String, dynamic>.from(item));
            }
          }
        }
      }

      if (!mounted) return;
      setState(() {
        _stats = parsedStats;
        _dealers = parsedDealers;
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

  Future<void> _openUpdateLimitDialog(Map<String, dynamic> dealer) async {
    final dealerId = dealer['id'].toString();
    final limits = dealer['limits'] is Map
        ? Map<String, dynamic>.from(dealer['limits'] as Map)
        : <String, dynamic>{};

    final limitCtrl = TextEditingController(
        text: (limits['limit_amount'] ?? '0').toString());
    final carsCtrl =
        TextEditingController(text: (limits['no_of_cars'] ?? '0').toString());
    final limit60Ctrl = TextEditingController(
        text: (limits['limit_60_days'] ?? '0').toString());
    final msgCtrl = TextEditingController(
        text: (limits['limit_message'] ?? '').toString());
    bool isSaving = false;

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDlgState) => AlertDialog(
          backgroundColor: context.cardBg,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          title: Text(
            "Update Dealer Limit",
            style: GoogleFonts.poppins(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: context.textPrimary,
            ),
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  "${dealer['full_name'] ?? 'Dealer'} (${dealer['administrator_id'] ?? ''})",
                  style: GoogleFonts.poppins(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: context.textSecondary,
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: limitCtrl,
                  keyboardType: TextInputType.number,
                  enabled: !isSaving,
                  decoration: InputDecoration(
                    labelText: "Limit Amount (₹)",
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10)),
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: carsCtrl,
                  keyboardType: TextInputType.number,
                  enabled: !isSaving,
                  decoration: InputDecoration(
                    labelText: "Max Cars Allowed",
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10)),
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: limit60Ctrl,
                  keyboardType: TextInputType.number,
                  enabled: !isSaving,
                  decoration: InputDecoration(
                    labelText: "60 Days Limit (₹)",
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10)),
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: msgCtrl,
                  maxLines: 2,
                  enabled: !isSaving,
                  decoration: InputDecoration(
                    labelText: "Limit Remark / Message",
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10)),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: isSaving ? null : () => Navigator.pop(ctx),
              child: const Text("Cancel"),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF0284C7),
                foregroundColor: Colors.white,
              ),
              onPressed: isSaving
                  ? null
                  : () async {
                      final amount = double.tryParse(limitCtrl.text.trim()) ?? -1;
                      if (amount < 0) return;
                      setDlgState(() => isSaving = true);
                      try {
                        final res = await _dioClient.post(
                          ApiConfig.dealerLimit(dealerId),
                          data: {
                            'limit_amount': amount,
                            if (int.tryParse(carsCtrl.text.trim()) != null)
                              'no_of_cars': int.parse(carsCtrl.text.trim()),
                            if (double.tryParse(limit60Ctrl.text.trim()) != null)
                              'limit_60_days':
                                  double.parse(limit60Ctrl.text.trim()),
                            if (msgCtrl.text.trim().isNotEmpty)
                              'limit_message': msgCtrl.text.trim(),
                          },
                        );
                        if (!ctx.mounted) return;
                        Navigator.pop(ctx);
                        if (res.statusCode == 200 || res.statusCode == 201) {
                          _loadData();
                          ScaffoldMessenger.of(this.context).showSnackBar(
                            const SnackBar(
                              content: Text("Dealer limit updated"),
                              backgroundColor: Color(0xFF10B981),
                            ),
                          );
                        }
                      } catch (e) {
                        if (!ctx.mounted) return;
                        Navigator.pop(ctx);
                        ScaffoldMessenger.of(this.context).showSnackBar(
                          SnackBar(
                            content: Text(
                                e.toString().replaceFirst('Exception: ', '')),
                            backgroundColor: const Color(0xFFEF4444),
                          ),
                        );
                      }
                    },
              child: isSaving
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: Colors.white),
                    )
                  : const Text("Save Limit"),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _openDealerPayoutRates(Map<String, dynamic> dealer) async {
    final dealerId = dealer['id'].toString();
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: context.cardBg,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return FutureBuilder(
          future: _dioClient.get(ApiConfig.dealerPayoutRates(dealerId)),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const SizedBox(
                height: 220,
                child: Center(child: CircularProgressIndicator()),
              );
            }
            final res = snapshot.data;
            if (res == null || res.data is! Map) {
              return const SizedBox(
                height: 180,
                child: Center(child: Text("Failed to load payout rates")),
              );
            }
            final root = Map<String, dynamic>.from(res.data as Map);
            final data = root['data'] is Map
                ? Map<String, dynamic>.from(root['data'] as Map)
                : root;
            final banks = (data['banks'] as List? ?? [])
                .whereType<Map>()
                .map((e) => Map<String, dynamic>.from(e))
                .toList();
            final categories = (data['categories'] as List? ?? [])
                .whereType<Map>()
                .map((e) => Map<String, dynamic>.from(e))
                .toList();
            final rawRates = data['rates'] is Map
                ? Map<String, dynamic>.from(data['rates'] as Map)
                : <String, dynamic>{};

            final controllers = <String, Map<String, TextEditingController>>{};
            for (final bank in banks) {
              final bId = bank['id'].toString();
              final bankRates = rawRates[bId] is Map
                  ? Map<String, dynamic>.from(rawRates[bId] as Map)
                  : <String, dynamic>{};
              controllers[bId] = {};
              for (final cat in categories) {
                final cId = cat['id'].toString();
                controllers[bId]![cId] = TextEditingController(
                  text: (bankRates[cId] ?? '').toString(),
                );
              }
            }

            bool isSaving = false;
            return StatefulBuilder(
              builder: (sCtx, setSheetState) {
                return DraggableScrollableSheet(
                  expand: false,
                  initialChildSize: 0.72,
                  maxChildSize: 0.92,
                  builder: (_, scrollCtrl) => Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Text(
                                "Outward Payout Matrix • ${dealer['full_name'] ?? ''}",
                                style: GoogleFonts.poppins(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                  color: context.textPrimary,
                                ),
                              ),
                            ),
                            IconButton(
                              onPressed: () => Navigator.pop(ctx),
                              icon: const Icon(Icons.close),
                            ),
                          ],
                        ),
                        const Divider(),
                        Expanded(
                          child: ListView.builder(
                            controller: scrollCtrl,
                            itemCount: banks.length,
                            itemBuilder: (_, bIdx) {
                              final bank = banks[bIdx];
                              final bId = bank['id'].toString();
                              return Container(
                                margin: const EdgeInsets.only(bottom: 12),
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: context.inputBg,
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(color: context.borderColor),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      (bank['name'] ?? 'Bank').toString(),
                                      style: GoogleFonts.poppins(
                                        fontSize: 13.5,
                                        fontWeight: FontWeight.w700,
                                        color: context.textPrimary,
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    Wrap(
                                      spacing: 8,
                                      runSpacing: 8,
                                      children: categories.map((cat) {
                                        final cId = cat['id'].toString();
                                        return SizedBox(
                                          width: 145,
                                          child: TextField(
                                            controller: controllers[bId]![cId],
                                            keyboardType: const TextInputType
                                                .numberWithOptions(
                                                decimal: true),
                                            decoration: InputDecoration(
                                              labelText:
                                                  (cat['name'] ?? cat['code'])
                                                      .toString(),
                                              suffixText: "%",
                                              isDense: true,
                                              border: OutlineInputBorder(
                                                borderRadius:
                                                    BorderRadius.circular(8),
                                              ),
                                            ),
                                          ),
                                        );
                                      }).toList(),
                                    ),
                                  ],
                                ),
                              );
                            },
                          ),
                        ),
                        const SizedBox(height: 8),
                        SizedBox(
                          width: double.infinity,
                          height: 44,
                          child: ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF10B981),
                              foregroundColor: Colors.white,
                            ),
                            onPressed: isSaving
                                ? null
                                : () async {
                                    setSheetState(() => isSaving = true);
                                    final payloadRates =
                                        <String, Map<String, dynamic>>{};
                                    controllers.forEach((bId, catMap) {
                                      payloadRates[bId] = {};
                                      catMap.forEach((cId, ctrl) {
                                        final v = double.tryParse(
                                            ctrl.text.trim());
                                        if (v != null) {
                                          payloadRates[bId]![cId] = v;
                                        }
                                      });
                                    });
                                    try {
                                      final saveRes = await _dioClient.post(
                                        ApiConfig.dealerPayoutRates(dealerId),
                                        data: {'rates': payloadRates},
                                      );
                                      if (!ctx.mounted) return;
                                      Navigator.pop(ctx);
                                      if (saveRes.statusCode == 200 ||
                                          saveRes.statusCode == 201) {
                                        ScaffoldMessenger.of(this.context)
                                            .showSnackBar(
                                          const SnackBar(
                                            content: Text(
                                                "Dealer payout rates saved"),
                                            backgroundColor: Color(0xFF10B981),
                                          ),
                                        );
                                      }
                                    } catch (e) {
                                      if (!ctx.mounted) return;
                                      Navigator.pop(ctx);
                                      ScaffoldMessenger.of(this.context)
                                          .showSnackBar(
                                        SnackBar(
                                          content: Text(e
                                              .toString()
                                              .replaceFirst('Exception: ', '')),
                                          backgroundColor:
                                              const Color(0xFFEF4444),
                                        ),
                                      );
                                    }
                                  },
                            child: isSaving
                                ? const SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(
                                        strokeWidth: 2, color: Colors.white),
                                  )
                                : const Text("Save Payout Rates"),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            );
          },
        );
      },
    );
  }

  Future<void> _openDealerDetails(Map<String, dynamic> dealer) async {
    final dealerId = dealer['id'].toString();
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: context.cardBg,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return FutureBuilder(
          future: Future.wait([
            _dioClient.get('${ApiConfig.dealers}/$dealerId'),
            _dioClient.get(ApiConfig.dealerLeads(dealerId)),
            _dioClient.get(ApiConfig.dealerCars(dealerId)),
          ]),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const SizedBox(
                height: 240,
                child: Center(child: CircularProgressIndicator()),
              );
            }
            final responses = snapshot.data ?? [];
            List extractList(int idx) {
              if (idx >= responses.length || responses[idx].data is! Map) {
                return [];
              }
              final root = Map<String, dynamic>.from(responses[idx].data as Map);
              final d = root['data'];
              if (d is List) return d;
              if (d is Map && d['data'] is List) return d['data'] as List;
              return [];
            }

            final leads = extractList(1);
            final cars = extractList(2);

            return DraggableScrollableSheet(
              expand: false,
              initialChildSize: 0.65,
              maxChildSize: 0.9,
              builder: (_, scrollCtrl) => ListView(
                controller: scrollCtrl,
                padding: const EdgeInsets.all(16),
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          "${dealer['full_name'] ?? 'Dealer'}",
                          style: GoogleFonts.poppins(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: context.textPrimary,
                          ),
                        ),
                      ),
                      IconButton(
                        onPressed: () => Navigator.pop(ctx),
                        icon: const Icon(Icons.close),
                      ),
                    ],
                  ),
                  Text(
                    "${dealer['administrator_id'] ?? ''} • ${dealer['phone'] ?? ''}",
                    style: GoogleFonts.poppins(
                      fontSize: 12,
                      color: context.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    "Dealer Leads (${leads.length})",
                    style: GoogleFonts.poppins(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: context.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  if (leads.isEmpty)
                    Text("No leads assigned.",
                        style: GoogleFonts.poppins(
                            fontSize: 12, color: context.textMuted))
                  else
                    ...leads.take(10).map((item) {
                      final m = item is Map
                          ? Map<String, dynamic>.from(item)
                          : <String, dynamic>{};
                      return ListTile(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        leading: const Icon(Icons.assignment_outlined,
                            size: 18, color: Color(0xFF0284C7)),
                        title: Text(
                          (m['full_name'] ?? m['lead_id'] ?? 'Lead').toString(),
                          style: GoogleFonts.poppins(
                              fontSize: 12.5, fontWeight: FontWeight.w600),
                        ),
                        subtitle: Text(
                          "${m['lead_id'] ?? ''} • ${m['lead_status'] ?? m['status'] ?? ''}",
                          style: GoogleFonts.poppins(fontSize: 11),
                        ),
                      );
                    }),
                  const Divider(height: 24),
                  Text(
                    "Dealer Cars (${cars.length})",
                    style: GoogleFonts.poppins(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: context.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  if (cars.isEmpty)
                    Text("No cars assigned.",
                        style: GoogleFonts.poppins(
                            fontSize: 12, color: context.textMuted))
                  else
                    ...cars.take(10).map((item) {
                      final m = item is Map
                          ? Map<String, dynamic>.from(item)
                          : <String, dynamic>{};
                      return ListTile(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        leading: const Icon(Icons.directions_car_outlined,
                            size: 18, color: Color(0xFF10B981)),
                        title: Text(
                          (m['car_name'] ?? m['car_uid'] ?? 'Vehicle')
                              .toString(),
                          style: GoogleFonts.poppins(
                              fontSize: 12.5, fontWeight: FontWeight.w600),
                        ),
                        subtitle: Text(
                          "${m['car_uid'] ?? ''} • ${m['registration_number'] ?? ''}",
                          style: GoogleFonts.poppins(fontSize: 11),
                        ),
                      );
                    }),
                ],
              ),
            );
          },
        );
      },
    );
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
          "Dealers & Limits",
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
      ),
      body: RefreshIndicator(
        onRefresh: _loadData,
        child: ListView(
          padding: const EdgeInsets.all(14),
          children: [
            // KPI Row
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _kpiChip("Total Dealers", "${_stats['total_dealers'] ?? _dealers.length}",
                      const Color(0xFF0284C7)),
                  const SizedBox(width: 10),
                  _kpiChip("Active", "${_stats['active_dealers'] ?? 0}",
                      const Color(0xFF10B981)),
                  const SizedBox(width: 10),
                  _kpiChip("Warning", "${_stats['warning_count'] ?? 0}",
                      const Color(0xFFF59E0B)),
                  const SizedBox(width: 10),
                  _kpiChip("Exceeded", "${_stats['exceeded_count'] ?? 0}",
                      const Color(0xFFEF4444)),
                ],
              ),
            ),
            const SizedBox(height: 12),
            // Search & Filter
            TextField(
              controller: _searchCtrl,
              onSubmitted: (_) => _loadData(),
              decoration: InputDecoration(
                hintText: "Search dealer name, code, phone, city...",
                prefixIcon: const Icon(Icons.search, size: 19),
                suffixIcon: IconButton(
                  icon: const Icon(Icons.arrow_forward_rounded, size: 19),
                  onPressed: _loadData,
                ),
                filled: true,
                fillColor: context.cardBg,
                isDense: true,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: context.borderColor),
                ),
              ),
            ),
            const SizedBox(height: 10),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _filterPill("All", ''),
                  const SizedBox(width: 8),
                  _filterPill("Active", '1'),
                  const SizedBox(width: 8),
                  _filterPill("Unapproved", '2'),
                  const SizedBox(width: 8),
                  _filterPill("Inactive", '0'),
                ],
              ),
            ),
            const SizedBox(height: 14),
            if (_isLoading)
              const Padding(
                padding: EdgeInsets.all(40),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (_error != null)
              Center(
                child: Text(_error!,
                    style: GoogleFonts.poppins(color: Colors.redAccent)),
              )
            else if (_dealers.isEmpty)
              Center(
                child: Padding(
                  padding: const EdgeInsets.all(40),
                  child: Text("No dealers found.",
                      style: GoogleFonts.poppins(color: context.textMuted)),
                ),
              )
            else
              ..._dealers.map(_buildDealerCard),
          ],
        ),
      ),
    );
  }

  Widget _kpiChip(String label, String value, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: context.cardBg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: context.borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            value,
            style: GoogleFonts.poppins(
                fontSize: 16, fontWeight: FontWeight.w700, color: color),
          ),
          Text(
            label,
            style: GoogleFonts.poppins(fontSize: 11, color: context.textMuted),
          ),
        ],
      ),
    );
  }

  Widget _filterPill(String label, String statusVal) {
    final selected = _statusFilter == statusVal;
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) {
        setState(() => _statusFilter = statusVal);
        _loadData();
      },
    );
  }

  Widget _buildDealerCard(Map<String, dynamic> d) {
    final limits = d['limits'] is Map
        ? Map<String, dynamic>.from(d['limits'] as Map)
        : <String, dynamic>{};
    final role = d['role'] is Map ? d['role']['name']?.toString() ?? 'Dealer' : 'Dealer';
    final statusLabel = (d['status_label'] ?? 'Active').toString();
    final utilPct =
        (double.tryParse((limits['utilization_percentage'] ?? 0).toString()) ??
                0)
            .clamp(0, 100) /
            100;
    final exceeded = limits['is_limit_exceeded'] == true;
    final warning = limits['is_limit_warning'] == true;
    final barColor = exceeded
        ? const Color(0xFFEF4444)
        : warning
            ? const Color(0xFFF59E0B)
            : const Color(0xFF10B981);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: context.cardBg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: context.borderColor),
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
                    Text(
                      (d['full_name'] ?? 'Dealer').toString(),
                      style: GoogleFonts.poppins(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w700,
                        color: context.textPrimary,
                      ),
                    ),
                    Text(
                      "${d['administrator_id'] ?? ''} • $role",
                      style: GoogleFonts.poppins(
                        fontSize: 11.5,
                        color: context.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: statusLabel == 'Active'
                      ? const Color(0xFFECFDF5)
                      : const Color(0xFFFEF2F2),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  statusLabel,
                  style: GoogleFonts.poppins(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: statusLabel == 'Active'
                        ? const Color(0xFF059669)
                        : const Color(0xFFDC2626),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            "Phone: ${d['phone'] ?? '--'} • Active Leads: ${limits['active_leads_count'] ?? 0} • Cars: ${limits['inventory_cars_count'] ?? 0}",
            style: GoogleFonts.poppins(
              fontSize: 11.5,
              color: context.textSecondary,
            ),
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                "Used: ${limits['active_loan_amount_formatted'] ?? '₹0'}",
                style: GoogleFonts.poppins(
                    fontSize: 11, fontWeight: FontWeight.w600),
              ),
              Text(
                "Limit: ${limits['limit_amount_formatted'] ?? '₹0'}",
                style: GoogleFonts.poppins(
                    fontSize: 11, fontWeight: FontWeight.w600),
              ),
            ],
          ),
          const SizedBox(height: 5),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: utilPct,
              minHeight: 7,
              backgroundColor: context.borderColor,
              valueColor: AlwaysStoppedAnimation<Color>(barColor),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => _openUpdateLimitDialog(d),
                  icon: const Icon(Icons.tune_rounded, size: 15),
                  label: const Text("Limit"),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => _openDealerPayoutRates(d),
                  icon: const Icon(Icons.percent_rounded, size: 15),
                  label: const Text("Rates"),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF0284C7),
                    foregroundColor: Colors.white,
                  ),
                  onPressed: () => _openDealerDetails(d),
                  icon: const Icon(Icons.visibility_outlined, size: 15),
                  label: const Text("View"),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
