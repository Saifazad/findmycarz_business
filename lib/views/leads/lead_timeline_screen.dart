import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_colors.dart';
import '../../models/crm_lead_model.dart';
import '../../viewmodels/leads_viewmodel.dart';
import '../../viewmodels/theme_viewmodel.dart';
import '../administrators/modals/document_viewer_modal.dart';
import '../widgets/admin_profile_avatar.dart';
import '../widgets/custom_back_button.dart';

class LeadTimelineScreen extends StatefulWidget {
  final CrmLeadModel lead;

  const LeadTimelineScreen({
    super.key,
    required this.lead,
  });

  @override
  State<LeadTimelineScreen> createState() => _LeadTimelineScreenState();
}

class _LeadTimelineScreenState extends State<LeadTimelineScreen> {
  bool _isLoading = true;
  String? _error;
  Map<String, dynamic> _rawPayload = const {};
  List<Map<String, dynamic>> _events = const [];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _loadTimeline();
      }
    });
  }

  Future<void> _loadTimeline() async {
    if (!mounted) return;
    setState(() {
      _isLoading = true;
      _error = null;
    });

    final leadId = widget.lead.id.trim().isNotEmpty
        ? widget.lead.id.trim()
        : (widget.lead.leadCode?.trim() ?? '');

    try {
      final res = await context
          .read<LeadsViewModel>()
          .fetchLeadTimelineRaw(leadId);
      if (!mounted) return;
      final raw = res['raw'] is Map
          ? Map<String, dynamic>.from(res['raw'] as Map)
          : <String, dynamic>{};
      final events = res['events'] is List<Map<String, dynamic>>
          ? List<Map<String, dynamic>>.from(
              res['events'] as List<Map<String, dynamic>>)
          : <Map<String, dynamic>>[];
      // Sort newest first (reverse chronological, matching Website Timeline)
      events.sort((a, b) {
        final aDt = _parseDate(_pickStr(a, const [
          'created_at',
          'timestamp',
          'updated_at',
          'date',
        ]));
        final bDt = _parseDate(_pickStr(b, const [
          'created_at',
          'timestamp',
          'updated_at',
          'date',
        ]));
        if (aDt != null && bDt != null) return bDt.compareTo(aDt);
        return 0;
      });
      setState(() {
        _rawPayload = raw;
        _events = events;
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

  Map<String, dynamic> _rootMap() {
    final dataNode = _rawPayload['data'];
    if (dataNode is Map) {
      return Map<String, dynamic>.from(dataNode);
    }
    return _rawPayload;
  }

  Map<String, dynamic> _leadMap() {
    final root = _rootMap();
    final merged = <String, dynamic>{};
    if (widget.lead.rawJson != null) {
      merged.addAll(widget.lead.rawJson!);
    }
    merged.addAll(root);
    final leadNode = root['lead'] ?? _rawPayload['lead'];
    if (leadNode is Map) {
      merged.addAll(Map<String, dynamic>.from(leadNode));
    }
    return merged;
  }

  Map<String, dynamic> _paymentMap() {
    final root = _rootMap();
    final leadMap = _leadMap();
    final merged = <String, dynamic>{};

    void mergeNode(dynamic node) {
      if (node is Map) {
        merged.addAll(Map<String, dynamic>.from(node));
      }
    }

    // Lowest to highest priority so explicit /timeline fields win over rawJson fallbacks
    mergeNode(leadMap);
    mergeNode(leadMap['financials']);
    mergeNode(root['financials']);
    mergeNode(leadMap['payment']);
    mergeNode(root['summary']);
    mergeNode(root['payment']);
    mergeNode(root['payments']);
    mergeNode(_rawPayload['payments']);
    mergeNode(root['payment_breakdown']);
    mergeNode(_rawPayload['payment_breakdown']);
    return merged;
  }

  String _pickStr(Map<String, dynamic> map, List<String> keys) {
    for (final k in keys) {
      final v = map[k];
      if (v != null && v is! Map && v is! List) {
        final s = v.toString().trim();
        if (s.isNotEmpty && s.toLowerCase() != 'null') return s;
      }
    }
    return '';
  }

  double? _pickOptionalNum(Map<String, dynamic> map, List<String> keys) {
    for (final k in keys) {
      final v = map[k];
      if (v is num) return v.toDouble();
      if (v != null && v is! Map && v is! List) {
        final raw = v.toString().trim();
        if (raw.isEmpty || raw.toLowerCase() == 'null') continue;
        final cleaned = raw.replaceAll(RegExp(r'[^0-9.-]'), '');
        final parsed = double.tryParse(cleaned);
        if (parsed != null) return parsed;
      }
    }
    return null;
  }

  double _pickNum(Map<String, dynamic> map, List<String> keys) {
    return _pickOptionalNum(map, keys) ?? 0;
  }

  String _formatCurrency(double amount, {bool decimals = true}) {
    final isNeg = amount < 0;
    final absVal = amount.abs();
    final fixed = decimals ? absVal.toStringAsFixed(2) : absVal.round().toString();
    final parts = fixed.split('.');
    final intStr = parts[0];
    String formattedInt;
    if (intStr.length <= 3) {
      formattedInt = intStr;
    } else {
      final last3 = intStr.substring(intStr.length - 3);
      var rest = intStr.substring(0, intStr.length - 3);
      final chunks = <String>[];
      while (rest.length > 2) {
        chunks.insert(0, rest.substring(rest.length - 2));
        rest = rest.substring(0, rest.length - 2);
      }
      if (rest.isNotEmpty) chunks.insert(0, rest);
      formattedInt = "${chunks.join(',')},$last3";
    }
    final prefix = isNeg ? '-₹' : '₹';
    return decimals ? '$prefix$formattedInt.${parts[1]}' : '$prefix$formattedInt';
  }

  DateTime? _parseDate(String raw) {
    final s = raw.trim();
    if (s.isEmpty) return null;
    final iso = DateTime.tryParse(s);
    if (iso != null) return iso.toLocal();
    for (final fmt in const [
      'dd MMM yyyy, hh:mm a',
      'dd MMM yyyy hh:mm a',
      'dd MMM yyyy',
      'yyyy-MM-dd HH:mm:ss',
    ]) {
      try {
        return DateFormat(fmt).parse(s);
      } catch (_) {}
    }
    return null;
  }

  String _formatEventDateTime(String raw) {
    final dt = _parseDate(raw);
    if (dt == null) return raw;
    return DateFormat('dd MMM yyyy, hh:mm a').format(dt);
  }

  String _formatEventDateOnly(String raw) {
    final dt = _parseDate(raw);
    if (dt == null) return raw;
    return DateFormat('dd MMM yyyy').format(dt);
  }

  String _pickActor(Map<String, dynamic> item) {
    for (final parentKey in const [
      'created_by',
      'updated_by',
      'user',
      'actor',
      'admin',
      'officer',
      'staff',
      'causer',
      'administrator',
      'created_by_user',
      'updated_by_user',
      'action_by',
      'assigned_officer',
    ]) {
      final obj = item[parentKey];
      if (obj is Map) {
        final name = _pickStr(
          Map<String, dynamic>.from(obj),
          const ['full_name', 'name', 'username', 'email'],
        );
        if (name.isNotEmpty) return name;
      }
    }
    final flat = _pickStr(item, const [
      'action_taken_by',
      'user_name',
      'actor_name',
      'performed_by',
      'created_by_name',
      'updated_by_name',
      'causer_name',
      'admin_name',
      'staff_name',
      'officer_name',
      'created_by',
      'updated_by',
    ]);
    if (flat.isNotEmpty && !RegExp(r'^\d+$').hasMatch(flat)) {
      return flat;
    }
    return '';
  }

  List<Map<String, String>> _extractDocList(dynamic raw) {
    if (raw is! List) return const [];
    final docs = <Map<String, String>>[];
    for (final d in raw) {
      if (d is Map) {
        final m = Map<String, dynamic>.from(d);
        final name = _pickStr(m, const [
          'name',
          'label',
          'title',
          'document_name',
          'doc_name',
          'type',
          'file_name',
        ]);
        final url = _pickStr(m, const [
          'url',
          'file_url',
          'document_url',
          'path',
          'file_path',
        ]);
        if (name.isNotEmpty || url.isNotEmpty) {
          docs.add({
            'name': name.isNotEmpty ? name : 'Document',
            'url': url,
          });
        }
      } else if (d is String && d.trim().isNotEmpty) {
        docs.add({'name': d.trim(), 'url': ''});
      }
    }
    return docs;
  }

  List<Map<String, String>> _pickDocuments(
    Map<String, dynamic> item, {
    bool isCreationEvent = false,
  }) {
    final inline = _extractDocList(
      item['documents'] ??
          item['attached_documents'] ??
          item['attachments'] ??
          item['files'] ??
          item['media'],
    );
    if (inline.isNotEmpty || !isCreationEvent) return inline;

    final root = _rootMap();
    final leadMap = _leadMap();
    return _extractDocList(
      root['documents'] ??
          root['attached_documents'] ??
          leadMap['documents'] ??
          leadMap['attached_documents'],
    );
  }

  Color _statusPillColor(String status) {
    final s = status.toLowerCase();
    if (s.contains('reject') || s.contains('cancel')) {
      return const Color(0xFFDC2626);
    }
    if (s.contains('sent to bank') || s.contains('sent_to_bank')) {
      return const Color(0xFF06B6D4);
    }
    if (s.contains('new')) {
      return const Color(0xFF8E9BB0);
    }
    return const Color(0xFF10B981);
  }

  @override
  Widget build(BuildContext context) {
    final isDark = context.watch<ThemeViewModel>().isDarkMode;
    final leadMap = _leadMap();
    final payMap = _paymentMap();
    final lead = widget.lead;

    final leadCode =
        _pickStr(leadMap, ['lead_uid', 'lead_code', 'lead_id', 'code']);
    final formattedCode = leadCode.isNotEmpty
        ? (leadCode.startsWith('#') ? leadCode : '#$leadCode')
        : ((lead.leadCode != null && lead.leadCode!.isNotEmpty)
            ? (lead.leadCode!.startsWith('#')
                ? lead.leadCode!
                : '#${lead.leadCode}')
            : '#${lead.id}');

    final registeredAt = _pickStr(leadMap, ['registered_at', 'created_at']);
    final registeredText =
        registeredAt.isNotEmpty ? registeredAt : lead.createdAt;

    final statusLabel = _pickStr(leadMap, [
      'current_status_label',
      'current_status',
      'status_label',
      'lead_status',
      'status',
    ]);
    final currentStatus =
        statusLabel.isNotEmpty ? statusLabel.toUpperCase() : 'N/A';

    final applicantName =
        _pickStr(leadMap, ['applicant_name', 'full_name', 'name']);
    final displayApplicant =
        applicantName.isNotEmpty ? applicantName : lead.name;

    final phone = _pickStr(leadMap, ['phone_number', 'phone', 'mobile']);
    final displayPhone = phone.isNotEmpty ? phone : lead.phone;

    final pan = _pickStr(leadMap, ['pan_number', 'pan']);
    final displayPan =
        pan.isNotEmpty ? pan : (lead.panNumber ?? 'N/A');

    final email = _pickStr(leadMap, ['email']);
    final displayEmail = email.isNotEmpty ? email : (lead.email ?? 'N/A');

    final carName = _pickStr(leadMap, ['car_name', 'vehicle_name']);
    final displayCar = carName.isNotEmpty
        ? carName
        : ((lead.carName != null && lead.carName!.trim().isNotEmpty)
            ? lead.carName!.trim()
            : 'Car Details Not Specified');

    final loanTypeBadge = _pickStr(leadMap, ['loan_type', 'loan_type_label']);
    final displayLoanType = loanTypeBadge.isNotEmpty
        ? loanTypeBadge.replaceAll('_', ' ')
        : (lead.rawLoanType.isNotEmpty
            ? lead.rawLoanType.replaceAll('_', ' ')
            : lead.type.toUpperCase());

    final staff = _pickStr(leadMap, [
      'assigned_officer_name',
      'staff_name',
      'sm_name',
    ]);
    final staffNode = leadMap['assigned_to'] ?? leadMap['sourcing_manager'];
    final nestedStaff = staffNode is Map
        ? _pickStr(
            Map<String, dynamic>.from(staffNode),
            const ['full_name', 'name', 'username', 'email'],
          )
        : '';
    final displayStaff = staff.isNotEmpty
        ? staff
        : (nestedStaff.isNotEmpty
            ? nestedStaff
            : ((lead.assignedTo != null && lead.assignedTo!.trim().isNotEmpty)
                ? lead.assignedTo!.trim()
                : 'Unassigned'));

    final dealer = _pickStr(leadMap, ['dealer_name']);
    final displayDealer = dealer.isNotEmpty
        ? dealer
        : ((lead.dealerName != null && lead.dealerName!.trim().isNotEmpty)
            ? lead.dealerName!.trim()
            : 'None');

    final sourceRaw =
        _pickStr(leadMap, ['lead_sourse', 'lead_source', 'source']);
    final rawSrc = sourceRaw.isNotEmpty ? sourceRaw : lead.leadSource;
    final displaySource = rawSrc.isNotEmpty
        ? '${rawSrc[0].toUpperCase()}${rawSrc.substring(1)}'
        : 'N/A';

    final processCode = _pickStr(leadMap, ['process_code', 'login_code']);
    final displayProcessCode = processCode.isNotEmpty ? processCode : 'N/A';

    final totalDisbursed = _pickNum(payMap, [
      'total_disbursed',
      'disbursed_amount',
      'disbursal_loan_amount',
      'disbursed',
    ]);
    final effectiveDisbursed = totalDisbursed > 0
        ? totalDisbursed
        : (lead.disbursedAmount ?? 0);

    final totalPaid = _pickNum(payMap, [
      'total_paid_amount',
      'total_paid',
      'paid_amount',
      'total_distributed',
      'distributed_amount',
    ]);
    final totalOnHold = _pickNum(payMap, [
      'total_on_hold',
      'total_hold',
      'on_hold_amount',
      'on_hold',
    ]);
    final serviceFee = _pickNum(payMap, [
      'service_charge',
      'service_charges',
      'service_fee',
      'service',
    ]);
    final rtoFee = _pickNum(payMap, [
      'rto_charge',
      'rto_charges',
      'rto_fee',
      'rto',
    ]);
    final rawCharges = _pickOptionalNum(payMap, [
      'charges_fees',
      'total_charges',
      'total_fees',
      'charges',
    ]);
    final chargesFees = rawCharges ?? (serviceFee + rtoFee);

    final rawRemaining = _pickOptionalNum(payMap, [
      'remaining_balance',
      'available_balance',
      'available_for_release',
      'remaining_amount',
      'balance',
    ]);
    final double remainingBalance;
    if (rawRemaining != null &&
        (rawRemaining > 0 ||
            totalPaid > 0 ||
            totalOnHold > 0 ||
            chargesFees > 0 ||
            effectiveDisbursed <= 0)) {
      remainingBalance = rawRemaining;
    } else if (effectiveDisbursed > 0) {
      final computed =
          effectiveDisbursed - totalPaid - totalOnHold - chargesFees;
      remainingBalance = computed > 0 ? computed : 0;
    } else {
      remainingBalance = 0;
    }

    return Scaffold(
      backgroundColor:
          isDark ? const Color(0xFF0F172A) : AppColors.background,
      appBar: AppBar(
        backgroundColor: isDark ? const Color(0xFF1E293B) : Colors.white,
        elevation: 0.5,
        leading: CustomBackButton(isDarkMode: isDark),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              "Activity Timeline",
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.poppins(
                fontSize: 16.5,
                fontWeight: FontWeight.bold,
                color: isDark ? Colors.white : const Color(0xFF0F172A),
              ),
            ),
            Text(
              "Payment Breakdown & Lead History",
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.poppins(
                fontSize: 10.5,
                color: context.textMuted,
              ),
            ),
          ],
        ),
        actions: const [
          AdminProfileAvatar(),
          SizedBox(width: 14),
        ],
      ),
      body: _isLoading && _events.isEmpty
          ? const Center(
              child: CircularProgressIndicator(color: AppColors.primary),
            )
          : _error != null && _events.isEmpty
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
                          _error!,
                          textAlign: TextAlign.center,
                          style: GoogleFonts.poppins(
                            fontSize: 13,
                            color: context.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 12),
                        ElevatedButton.icon(
                          onPressed: _loadTimeline,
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
              : RefreshIndicator(
                  color: AppColors.primary,
                  onRefresh: _loadTimeline,
                  child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.all(14),
                    children: [
                      // Lead Meta & Current Status Strip
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 9),
                        decoration: BoxDecoration(
                          color: context.cardBg,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: context.borderColor),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    "Lead Code: $formattedCode",
                                    style: GoogleFonts.poppins(
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold,
                                      color: context.accentBlue,
                                    ),
                                  ),
                                  const SizedBox(height: 1),
                                  Text(
                                    "Registered: $registeredText",
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: GoogleFonts.poppins(
                                      fontSize: 10,
                                      color: context.textMuted,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 10, vertical: 5),
                              decoration: BoxDecoration(
                                color: _statusPillColor(currentStatus),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                "Status: $currentStatus",
                                style: GoogleFonts.poppins(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 10),

                      // 1. Dark Navy Summary Banner (compact)
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [
                              AppColors.heroNavyStart,
                              AppColors.heroNavyEnd,
                            ],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          borderRadius: BorderRadius.circular(12),
                          boxShadow: [
                            BoxShadow(
                              color: AppColors.heroNavyStart
                                  .withValues(alpha: 0.25),
                              blurRadius: 8,
                              offset: const Offset(0, 3),
                            ),
                          ],
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  flex: 7,
                                  child: _buildBannerSection(
                                    icon: Icons.person_outline,
                                    heading: "Applicant Details",
                                    primary: displayApplicant,
                                    lines: [
                                      if (displayPhone.isNotEmpty) displayPhone,
                                      "PAN: $displayPan",
                                      displayEmail,
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  flex: 4,
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 8, vertical: 6),
                                    decoration: BoxDecoration(
                                      color:
                                          Colors.white.withValues(alpha: 0.10),
                                      borderRadius: BorderRadius.circular(8),
                                      border: Border.all(
                                        color: Colors.white
                                            .withValues(alpha: 0.20),
                                      ),
                                    ),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.end,
                                      children: [
                                        Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            const Icon(Icons.payments_outlined,
                                                size: 11.5,
                                                color: Color(0xFF6EE7B7)),
                                            const SizedBox(width: 3),
                                            Flexible(
                                              child: Text(
                                                "Disbursed",
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: GoogleFonts.poppins(
                                                  fontSize: 9.5,
                                                  fontWeight: FontWeight.w600,
                                                  color: Colors.white
                                                      .withValues(alpha: 0.92),
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 2),
                                        FittedBox(
                                          fit: BoxFit.scaleDown,
                                          child: Text(
                                            _formatCurrency(effectiveDisbursed),
                                            style: GoogleFonts.poppins(
                                              fontSize: 15,
                                              fontWeight: FontWeight.bold,
                                              color: const Color(0xFF6EE7B7),
                                            ),
                                          ),
                                        ),
                                        const SizedBox(height: 1),
                                        Text(
                                          "Process: $displayProcessCode",
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: GoogleFonts.poppins(
                                            fontSize: 9,
                                            fontWeight: FontWeight.w500,
                                            color: Colors.white
                                                .withValues(alpha: 0.90),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 9),
                            Divider(
                              height: 1,
                              color: Colors.white.withValues(alpha: 0.14),
                            ),
                            const SizedBox(height: 9),
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  child: _buildBannerSection(
                                    icon: Icons.directions_car_outlined,
                                    heading: "Vehicle & Loan Type",
                                    primary: displayCar,
                                    badgeText: displayLoanType,
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: _buildBannerSection(
                                    icon: Icons.badge_outlined,
                                    heading: "Assigned Staff & Dealer",
                                    primary: "Staff: $displayStaff",
                                    lines: [
                                      "Dealer: $displayDealer",
                                      "Source: $displaySource",
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),

                      // 2. Payment Breakdown 5 KPI Cards
                      LayoutBuilder(
                        builder: (ctx, constraints) {
                          final cardWidth = (constraints.maxWidth - 10) / 2;
                          return Wrap(
                            spacing: 10,
                            runSpacing: 10,
                            children: [
                              _buildKpiCard(
                                width: cardWidth,
                                title: "TOTAL DISBURSED",
                                value: _formatCurrency(effectiveDisbursed),
                                valueColor: const Color(0xFF059669),
                                subtitle: "Bank Disbursal",
                                subtitleColor: const Color(0xFF059669),
                                icon: Icons.account_balance_wallet_outlined,
                                iconBg: const Color(0xFFECFDF5),
                                iconColor: const Color(0xFF059669),
                              ),
                              _buildKpiCard(
                                width: cardWidth,
                                title: "TOTAL PAID AMOUNT",
                                value: _formatCurrency(totalPaid),
                                valueColor: const Color(0xFF0D9488),
                                subtitle: "Total Distributed",
                                subtitleColor: const Color(0xFF0D9488),
                                icon: Icons.check_circle_outline,
                                iconBg: const Color(0xFFF0FDFA),
                                iconColor: const Color(0xFF0D9488),
                              ),
                              _buildKpiCard(
                                width: cardWidth,
                                title: "TOTAL ON-HOLD",
                                value: _formatCurrency(totalOnHold),
                                valueColor: const Color(0xFFDC2626),
                                subtitle: "Pending Clearances",
                                subtitleColor: const Color(0xFFDC2626),
                                icon: Icons.pause_circle_outline,
                                iconBg: const Color(0xFFFEF2F2),
                                iconColor: const Color(0xFFDC2626),
                              ),
                              _buildKpiCard(
                                width: cardWidth,
                                title: "CHARGES & FEES",
                                value: _formatCurrency(chargesFees),
                                valueColor: const Color(0xFF1E293B),
                                subtitle:
                                    "Service: ${_formatCurrency(serviceFee, decimals: false)} | RTO: ${_formatCurrency(rtoFee, decimals: false)}",
                                subtitleColor: const Color(0xFF64748B),
                                icon: Icons.receipt_long_outlined,
                                iconBg: const Color(0xFFFFF7ED),
                                iconColor: const Color(0xFFD97706),
                              ),
                              _buildKpiCard(
                                width: constraints.maxWidth,
                                title: "REMAINING BALANCE",
                                value: _formatCurrency(remainingBalance),
                                valueColor: const Color(0xFF0284C7),
                                subtitle: "Available for Release",
                                subtitleColor: const Color(0xFF059669),
                                icon: Icons.wallet_outlined,
                                iconBg: const Color(0xFFEFF6FF),
                                iconColor: const Color(0xFF0284C7),
                              ),
                            ],
                          );
                        },
                      ),
                      const SizedBox(height: 14),

                      // 3. Full Lead History & Action Timeline Container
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
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          const Icon(Icons.timeline_rounded,
                                              size: 16,
                                              color: Color(0xFF059669)),
                                          const SizedBox(width: 6),
                                          Expanded(
                                            child: Text(
                                              "Full Lead History & Action Timeline",
                                              style: GoogleFonts.poppins(
                                                fontSize: 13,
                                                fontWeight: FontWeight.bold,
                                                color: context.textPrimary,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        "Complete step-by-step chronological record of all status changes, documents uploaded, remarks, and user actions.",
                                        style: GoogleFonts.poppins(
                                          fontSize: 10.5,
                                          fontWeight: FontWeight.w500,
                                          color: context.textSecondary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 8, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: context.isDark
                                        ? const Color(0xFF065F46)
                                            .withValues(alpha: 0.35)
                                        : const Color(0xFFECFDF5),
                                    borderRadius: BorderRadius.circular(6),
                                    border: Border.all(
                                        color: const Color(0xFFA7F3D0)),
                                  ),
                                  child: Text(
                                    "${_events.length} Events Recorded",
                                    style: GoogleFonts.poppins(
                                      fontSize: 10,
                                      fontWeight: FontWeight.w600,
                                      color: const Color(0xFF059669),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 14),
                            Divider(height: 1, color: context.borderColor),
                            const SizedBox(height: 14),
                            if (_events.isEmpty)
                              Padding(
                                padding:
                                    const EdgeInsets.symmetric(vertical: 24),
                                child: Center(
                                  child: Text(
                                    "No timeline events recorded yet.",
                                    style: GoogleFonts.poppins(
                                      fontSize: 12.5,
                                      color: context.textMuted,
                                    ),
                                  ),
                                ),
                              )
                            else
                              Column(
                                children: List.generate(_events.length, (i) {
                                  return _buildTimelineEventRow(
                                    item: _events[i],
                                    isLast: i == _events.length - 1,
                                  );
                                }),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
    );
  }

  Widget _buildBannerSection({
    required IconData icon,
    required String heading,
    required String primary,
    List<String> lines = const [],
    String? badgeText,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, size: 12, color: const Color(0xFF6EE7B7)),
            const SizedBox(width: 4),
            Expanded(
              child: Text(
                heading,
                style: GoogleFonts.poppins(
                  fontSize: 9.5,
                  fontWeight: FontWeight.w600,
                  color: Colors.white.withValues(alpha: 0.90),
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        const SizedBox(height: 2.5),
        Text(
          primary,
          style: GoogleFonts.poppins(
            fontSize: 12,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
        for (final line in lines)
          Padding(
            padding: const EdgeInsets.only(top: 1),
            child: Text(
              line,
              style: GoogleFonts.poppins(
                fontSize: 10,
                fontWeight: FontWeight.w500,
                color: Colors.white.withValues(alpha: 0.92),
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        if (badgeText != null && badgeText.isNotEmpty) ...[
          const SizedBox(height: 4),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(5),
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.25),
              ),
            ),
            child: Text(
              badgeText,
              style: GoogleFonts.poppins(
                fontSize: 9,
                fontWeight: FontWeight.w600,
                color: Colors.white,
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildKpiCard({
    required double width,
    required String title,
    required String value,
    required Color valueColor,
    required String subtitle,
    required Color subtitleColor,
    required IconData icon,
    required Color iconBg,
    required Color iconColor,
  }) {
    final effectiveValueColor = context.isDark && valueColor == const Color(0xFF1E293B)
        ? Colors.white
        : valueColor;
    return Container(
      width: width,
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
        color: context.cardBg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: context.borderColor),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: GoogleFonts.poppins(
                    fontSize: 9.5,
                    fontWeight: FontWeight.w600,
                    color: context.textMuted,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 3),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    value,
                    style: GoogleFonts.poppins(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: effectiveValueColor,
                    ),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: GoogleFonts.poppins(
                    fontSize: 9.5,
                    fontWeight: FontWeight.w600,
                    color: subtitleColor,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          const SizedBox(width: 6),
          Container(
            padding: const EdgeInsets.all(7),
            decoration: BoxDecoration(
              color: context.isDark
                  ? iconColor.withValues(alpha: 0.18)
                  : iconBg,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, size: 16, color: iconColor),
          ),
        ],
      ),
    );
  }

  Widget _buildTimelineEventRow({
    required Map<String, dynamic> item,
    required bool isLast,
  }) {
    final statusRaw = _pickStr(item, const [
      'status_label',
      'status',
      'title',
      'action',
      'event',
      'type',
    ]);
    final statusText = (statusRaw.isNotEmpty ? statusRaw : 'UPDATE')
        .replaceAll('_', ' ')
        .toUpperCase();
    final pillColor = _statusPillColor(statusText);

    final timestampRaw = _pickStr(item, const [
      'created_at_formatted',
      'created_at',
      'timestamp',
      'updated_at',
      'date',
    ]);
    final timestamp = _formatEventDateTime(timestampRaw);
    final actor = _pickActor(item);
    final statusDateRaw = _pickStr(item, const [
      'status_date',
      'created_at_short',
      'event_date',
    ]);
    final statusDate = statusDateRaw.isNotEmpty
        ? _formatEventDateOnly(statusDateRaw)
        : (statusText != 'NEW LEAD' && timestampRaw.isNotEmpty
            ? _formatEventDateOnly(timestampRaw)
            : '');
    final lastCallRaw = _pickStr(item, const [
      'last_call',
      'last_call_at',
      'call_at',
      'called_at',
      'last_call_date',
    ]);
    final lastCall =
        lastCallRaw.isNotEmpty ? _formatEventDateTime(lastCallRaw) : '';
    final remark = _pickStr(item, const [
      'remark',
      'remarks',
      'description',
      'message',
      'note',
      'details',
    ]);
    final nextCallRaw = _pickStr(item, const [
      'next_call_date',
      'next_followup_date',
      'next_call_at',
      'next_followup',
      'follow_up_date',
    ]);
    final nextCall =
        nextCallRaw.isNotEmpty ? _formatEventDateTime(nextCallRaw) : '';
    final docs = _pickDocuments(
      item,
      isCreationEvent: isLast || statusText == 'NEW LEAD',
    );
    final rtoDetails = _extractRtoDetailsForEvent(item, statusText);
    final bankDetails = _extractBankDetailsForEvent(item, statusText);
    final disbursalDetails =
        _extractDisbursalDetailsForEvent(item, statusText, docs);

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Left Vertical Timeline Rail + Circle Dot
          SizedBox(
            width: 22,
            child: Column(
              children: [
                const SizedBox(height: 14),
                Container(
                  width: 14,
                  height: 14,
                  decoration: BoxDecoration(
                    color: context.cardBg,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: const Color(0xFF4F46E5),
                      width: 2,
                    ),
                  ),
                ),
                if (!isLast)
                  Expanded(
                    child: Container(
                      width: 2,
                      color: context.borderColor,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 8),

          // Right Event Card (matching Image 1 white card + green-bordered remark box)
          Expanded(
            child: Container(
              margin: EdgeInsets.only(bottom: isLast ? 0 : 12),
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
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: pillColor,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          statusText,
                          style: GoogleFonts.poppins(
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                      ),
                      const Spacer(),
                      if (timestamp.isNotEmpty)
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.access_time,
                                size: 11, color: context.textSecondary),
                            const SizedBox(width: 3),
                            Text(
                              timestamp,
                              style: GoogleFonts.poppins(
                                fontSize: 10,
                                fontWeight: FontWeight.w600,
                                color: context.textSecondary,
                              ),
                            ),
                          ],
                        ),
                    ],
                  ),
                  if (actor.isNotEmpty ||
                      statusDate.isNotEmpty ||
                      lastCall.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 10,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        if (actor.isNotEmpty)
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                "Action Taken By: ",
                                style: GoogleFonts.poppins(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w600,
                                  color: context.textSecondary,
                                ),
                              ),
                              const Icon(Icons.account_circle_outlined,
                                  size: 12, color: Color(0xFF10B981)),
                              const SizedBox(width: 3),
                              Text(
                                actor,
                                style: GoogleFonts.poppins(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.bold,
                                  color: context.textPrimary,
                                ),
                              ),
                            ],
                          ),
                        if (statusDate.isNotEmpty)
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.calendar_today_outlined,
                                  size: 11, color: context.accentBlue),
                              const SizedBox(width: 4),
                              Text(
                                "Status Date: ",
                                style: GoogleFonts.poppins(
                                  fontSize: 10,
                                  color: context.textMuted,
                                ),
                              ),
                              Text(
                                statusDate,
                                style: GoogleFonts.poppins(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.bold,
                                  color: context.textPrimary,
                                ),
                              ),
                            ],
                          ),
                        if (lastCall.isNotEmpty)
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.call_outlined,
                                  size: 11, color: context.textMuted),
                              const SizedBox(width: 3),
                              Text(
                                "Last Call: ",
                                style: GoogleFonts.poppins(
                                  fontSize: 10,
                                  color: context.textMuted,
                                ),
                              ),
                              Text(
                                lastCall,
                                style: GoogleFonts.poppins(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.bold,
                                  color: context.textPrimary,
                                ),
                              ),
                            ],
                          ),
                      ],
                    ),
                  ],
                  if (rtoDetails != null) ...[
                    const SizedBox(height: 10),
                    _buildRtoProcessingBox(context, rtoDetails),
                  ],
                  if (bankDetails != null) ...[
                    const SizedBox(height: 10),
                    _buildBankSubmissionBox(context, bankDetails),
                  ],
                  if (disbursalDetails != null) ...[
                    const SizedBox(height: 10),
                    _buildLoanDisbursalBox(context, disbursalDetails),
                  ],
                  if (remark.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: Container(
                        width: double.infinity,
                        decoration: BoxDecoration(
                          color: context.surfaceBg,
                          border: Border(
                            left: const BorderSide(
                              color: Color(0xFF10B981),
                              width: 3,
                            ),
                            top: BorderSide(color: context.borderColor),
                            right: BorderSide(color: context.borderColor),
                            bottom: BorderSide(color: context.borderColor),
                          ),
                        ),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 8),
                        child: RichText(
                          text: TextSpan(
                            children: [
                              TextSpan(
                                text: "Remark: ",
                                style: GoogleFonts.poppins(
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                  color: context.textPrimary,
                                ),
                              ),
                              TextSpan(
                                text: remark,
                                style: GoogleFonts.poppins(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w500,
                                  color: context.textPrimary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                  if (nextCall.isNotEmpty) ...[
                    const SizedBox(height: 7),
                    Row(
                      children: [
                        const Icon(Icons.phone_callback_outlined,
                            size: 12, color: Color(0xFFD97706)),
                        const SizedBox(width: 5),
                        Expanded(
                          child: RichText(
                            text: TextSpan(
                              children: [
                                TextSpan(
                                  text: "Next Call Followup Scheduled: ",
                                  style: GoogleFonts.poppins(
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w600,
                                    color: context.textSecondary,
                                  ),
                                ),
                                TextSpan(
                                  text: nextCall,
                                  style: GoogleFonts.poppins(
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.bold,
                                    color: context.textPrimary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                  if (docs.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Icon(Icons.attach_file_rounded,
                            size: 12.5, color: context.textMuted),
                        const SizedBox(width: 4),
                        Text(
                          "Attached Documents (${docs.length}):",
                          style: GoogleFonts.poppins(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w600,
                            color: context.textSecondary,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: docs.map((doc) {
                        final url = doc['url'] ?? '';
                        final name = doc['name'] ?? 'Document';
                        return InkWell(
                          onTap: url.isNotEmpty
                              ? () => DocumentViewerModal.viewDocument(
                                    context: context,
                                    remoteUrl: url,
                                    label: name,
                                  )
                              : null,
                          borderRadius: BorderRadius.circular(6),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 9, vertical: 5),
                            decoration: BoxDecoration(
                              color: context.surfaceBg,
                              borderRadius: BorderRadius.circular(6),
                              border: Border.all(color: context.borderColor),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(Icons.description_outlined,
                                    size: 12, color: Color(0xFF10B981)),
                                const SizedBox(width: 4),
                                Text(
                                  name,
                                  style: GoogleFonts.poppins(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w600,
                                    color: context.textPrimary,
                                  ),
                                ),
                                if (url.isNotEmpty) ...[
                                  const SizedBox(width: 4),
                                  Icon(Icons.open_in_new,
                                      size: 10, color: context.textMuted),
                                ],
                              ],
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Map<String, String>? _extractRtoDetailsForEvent(
    Map<String, dynamic> item,
    String statusText,
  ) {
    final eventMaps = <Map<String, dynamic>>[item];
    for (final nestedKey in const ['rto', 'meta', 'details', 'data']) {
      final node = item[nestedKey];
      if (node is Map) {
        eventMaps.add(Map<String, dynamic>.from(node));
      }
    }

    String pickFrom(List<Map<String, dynamic>> sources, List<String> keys) {
      for (final src in sources) {
        final v = _pickStr(src, keys);
        if (v.isNotEmpty) return v;
      }
      return '';
    }

    bool hasExplicitCharge(List<Map<String, dynamic>> sources) {
      for (final src in sources) {
        for (final k in const ['rto_charges', 'rto_charge', 'rto_fee']) {
          final v = src[k];
          if (v != null &&
              v is! Map &&
              v is! List &&
              v.toString().trim().isNotEmpty &&
              v.toString().trim().toLowerCase() != 'null') {
            return true;
          }
        }
      }
      return false;
    }

    double pickCharge(List<Map<String, dynamic>> sources) {
      for (final src in sources) {
        for (final k in const ['rto_charges', 'rto_charge', 'rto_fee']) {
          final v = src[k];
          if (v != null && v is! Map && v is! List) {
            return _pickNum(src, [k]);
          }
        }
      }
      return 0;
    }

    final eventHasCharge = hasExplicitCharge(eventMaps);
    var docStatus = pickFrom(eventMaps, const [
      'rto_doc_status',
      'rto_document_status',
      'document_status',
      'doc_status',
    ]);
    var approvalRemarks = pickFrom(eventMaps, const [
      'approval_remarks',
      'doc_override_remarks',
      'rto_remarks',
      'override_remarks',
    ]);
    var chargeVal = eventHasCharge ? pickCharge(eventMaps) : 0.0;

    final isRtoDone = statusText == 'RTO DONE';
    if (isRtoDone) {
      final leadMap = _leadMap();
      final root = _rootMap();
      final payMap = _paymentMap();
      final fallbackSources = <Map<String, dynamic>>[
        if (leadMap['rto'] is Map) Map<String, dynamic>.from(leadMap['rto']),
        if (root['rto'] is Map) Map<String, dynamic>.from(root['rto']),
        leadMap,
        root,
        payMap,
      ];

      if (docStatus.isEmpty) {
        docStatus = pickFrom(fallbackSources, const [
          'rto_doc_status',
          'rto_document_status',
          'document_status',
          'doc_status',
        ]);
        if (docStatus.isEmpty &&
            widget.lead.rtoDocsStatus != null &&
            widget.lead.rtoDocsStatus!.trim().isNotEmpty) {
          docStatus = widget.lead.rtoDocsStatus!.trim();
        }
      }
      if (approvalRemarks.isEmpty) {
        approvalRemarks = pickFrom(fallbackSources, const [
          'approval_remarks',
          'doc_override_remarks',
          'rto_remarks',
          'override_remarks',
        ]);
      }
      if (!eventHasCharge && hasExplicitCharge(fallbackSources)) {
        chargeVal = pickCharge(fallbackSources);
      }
    }

    if (!eventHasCharge && docStatus.isEmpty && approvalRemarks.isEmpty) {
      return null;
    }

    return {
      'rto_charges': _formatCurrency(chargeVal),
      'rto_doc_status': docStatus.isNotEmpty ? docStatus : 'N/A',
      'approval_remarks': approvalRemarks.isNotEmpty ? approvalRemarks : 'N/A',
    };
  }

  Widget _buildRtoProcessingBox(
    BuildContext context,
    Map<String, String> details,
  ) {
    final docStatus = details['rto_doc_status'] ?? 'N/A';
    final statusLower = docStatus.toLowerCase();
    final Color statusColor;
    if (statusLower.contains('receiv') ||
        statusLower.contains('verif') ||
        statusLower.contains('approv') ||
        statusLower.contains('complete')) {
      statusColor = const Color(0xFF10B981);
    } else if (statusLower.contains('pending')) {
      statusColor = const Color(0xFFD97706);
    } else {
      statusColor = context.textPrimary;
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: context.isDark
            ? const Color(0xFF083344).withValues(alpha: 0.35)
            : const Color(0xFFF0FDFA),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: const Color(0xFF06B6D4),
          width: 1.2,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.assignment_outlined,
                size: 13.5,
                color: Color(0xFF0891B2),
              ),
              const SizedBox(width: 6),
              Text(
                "RTO Processing Details",
                style: GoogleFonts.poppins(
                  fontSize: 11.5,
                  fontWeight: FontWeight.bold,
                  color: context.textPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                flex: 2,
                child: _rtoMetricColumn(
                  context,
                  label: "RTO CHARGES",
                  value: details['rto_charges'] ?? '₹0.00',
                  valueColor: context.textPrimary,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                flex: 3,
                child: _rtoMetricColumn(
                  context,
                  label: "RTO DOCUMENT STATUS",
                  value: docStatus,
                  valueColor: statusColor,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                flex: 3,
                child: _rtoMetricColumn(
                  context,
                  label: "APPROVAL REMARKS",
                  value: details['approval_remarks'] ?? 'N/A',
                  valueColor: context.textPrimary,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _rtoMetricColumn(
    BuildContext context, {
    required String label,
    required String value,
    required Color valueColor,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: GoogleFonts.poppins(
            fontSize: 8.5,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.3,
            color: context.textMuted,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: GoogleFonts.poppins(
            fontSize: 10.5,
            fontWeight: FontWeight.bold,
            color: valueColor,
          ),
        ),
      ],
    );
  }

  Map<String, String>? _extractDisbursalDetailsForEvent(
    Map<String, dynamic> item,
    String statusText,
    List<Map<String, String>> docs,
  ) {
    final eventMaps = <Map<String, dynamic>>[item];
    for (final nestedKey in const [
      'disbursal',
      'disbursed',
      'loan_disbursal',
      'financials',
      'meta',
      'details',
      'data',
    ]) {
      final node = item[nestedKey];
      if (node is Map) {
        eventMaps.add(Map<String, dynamic>.from(node));
      }
    }

    String pickStrFrom(List<Map<String, dynamic>> sources, List<String> keys) {
      for (final src in sources) {
        final v = _pickStr(src, keys);
        if (v.isNotEmpty) return v;
      }
      return '';
    }

    double? pickNumFrom(
        List<Map<String, dynamic>> sources, List<String> keys) {
      for (final src in sources) {
        final v = _pickOptionalNum(src, keys);
        if (v != null) return v;
      }
      return null;
    }

    final isDisbursedEvent = statusText == 'DISBURSED';
    final hasInlineDisbursal =
        pickNumFrom(eventMaps, const [
              'net_disbursed_amount',
              'disbursal_loan_amount',
            ]) !=
            null ||
        pickStrFrom(eventMaps, const [
          'disbursal_date',
          'disbursed_date',
        ]).isNotEmpty;

    if (!isDisbursedEvent && !hasInlineDisbursal) {
      return null;
    }

    final leadMap = _leadMap();
    final root = _rootMap();
    final payMap = _paymentMap();
    final sources = <Map<String, dynamic>>[
      ...eventMaps,
      if (isDisbursedEvent) ...[
        if (leadMap['financials'] is Map)
          Map<String, dynamic>.from(leadMap['financials']),
        if (root['financials'] is Map)
          Map<String, dynamic>.from(root['financials']),
        leadMap,
        root,
        payMap,
      ],
    ];

    var totalLoanAmt = pickNumFrom(sources, const [
      'total_loan_amount',
      'disbursal_loan_amount',
      'required_loan_amount',
      'loan_amount',
      'sanctioned_amount',
    ]);
    if (isDisbursedEvent &&
        (totalLoanAmt == null || totalLoanAmt <= 0) &&
        widget.lead.amount != null &&
        widget.lead.amount! > 0) {
      totalLoanAmt = widget.lead.amount;
    }

    var netDisbursedAmt = pickNumFrom(sources, const [
      'net_disbursed_amount',
      'display_disbursed_amount',
      'disbursed_amount',
      'disbursal_amount',
      'total_disbursed',
    ]);
    if (isDisbursedEvent &&
        (netDisbursedAmt == null || netDisbursedAmt <= 0) &&
        widget.lead.disbursedAmount != null &&
        widget.lead.disbursedAmount! > 0) {
      netDisbursedAmt = widget.lead.disbursedAmount;
    }

    final rawTenure = pickStrFrom(sources, const [
      'final_tenure',
      'tenure_months',
      'preferred_tenure_months',
      'tenure',
    ]);
    String tenureText = '';
    if (rawTenure.isNotEmpty) {
      final lower = rawTenure.toLowerCase();
      tenureText = (lower.contains('month') || lower.contains('year') || lower.contains('yr'))
          ? rawTenure
          : '$rawTenure Months';
    }

    var rawDisbDate = pickStrFrom(sources, const [
      'disbursal_date',
      'disbursed_date',
      'disbursed_at',
    ]);
    if (isDisbursedEvent &&
        rawDisbDate.isEmpty &&
        widget.lead.disbursedDate != null &&
        widget.lead.disbursedDate!.trim().isNotEmpty) {
      rawDisbDate = widget.lead.disbursedDate!.trim();
    }
    final disbursalDate =
        rawDisbDate.isNotEmpty ? _formatEventDateOnly(rawDisbDate) : '';

    final processCode = pickStrFrom(sources, const [
      'process_code',
      'login_code',
    ]);

    var doLetterUrl = pickStrFrom(sources, const [
      'do_letter_url',
      'do_letter',
    ]);
    if (doLetterUrl.isEmpty) {
      for (final d in docs) {
        final name = (d['name'] ?? '').toLowerCase();
        final url = d['url'] ?? '';
        if (url.isNotEmpty && (name.contains('do letter') || name == 'do')) {
          doLetterUrl = url;
          break;
        }
      }
    }

    if ((totalLoanAmt == null || totalLoanAmt <= 0) &&
        (netDisbursedAmt == null || netDisbursedAmt <= 0) &&
        tenureText.isEmpty &&
        disbursalDate.isEmpty &&
        processCode.isEmpty &&
        doLetterUrl.isEmpty) {
      return null;
    }

    return {
      'total_loan_amount':
          totalLoanAmt != null ? _formatCurrency(totalLoanAmt) : 'N/A',
      'net_disbursed_amount':
          netDisbursedAmt != null ? _formatCurrency(netDisbursedAmt) : 'N/A',
      'final_tenure': tenureText.isNotEmpty ? tenureText : 'N/A',
      'disbursal_date': disbursalDate.isNotEmpty ? disbursalDate : 'N/A',
      'process_code': processCode.isNotEmpty ? processCode : 'N/A',
      'do_letter_url': doLetterUrl,
    };
  }

  Widget _buildLoanDisbursalBox(
    BuildContext context,
    Map<String, String> details,
  ) {
    final doLetterUrl = details['do_letter_url'] ?? '';
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: context.isDark
            ? const Color(0xFF064E3B).withValues(alpha: 0.22)
            : Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: const Color(0xFF10B981),
          width: 1.2,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.payments_outlined,
                size: 14,
                color: Color(0xFF10B981),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  "Loan Disbursal Details",
                  style: GoogleFonts.poppins(
                    fontSize: 11.5,
                    fontWeight: FontWeight.bold,
                    color: context.textPrimary,
                  ),
                ),
              ),
              if (doLetterUrl.isNotEmpty) ...[
                const SizedBox(width: 6),
                InkWell(
                  onTap: () => DocumentViewerModal.viewDocument(
                    context: context,
                    remoteUrl: doLetterUrl,
                    label: 'DO Letter',
                  ),
                  borderRadius: BorderRadius.circular(6),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: context.isDark
                          ? const Color(0xFF065F46).withValues(alpha: 0.35)
                          : const Color(0xFFECFDF5),
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(color: const Color(0xFF10B981)),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.description_outlined,
                          size: 11.5,
                          color: Color(0xFF059669),
                        ),
                        const SizedBox(width: 4),
                        Text(
                          "View DO Letter",
                          style: GoogleFonts.poppins(
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                            color: const Color(0xFF059669),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 8),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: _disbursalMiniCard(
                  context,
                  label: "TOTAL LOAN AMOUNT",
                  value: details['total_loan_amount'] ?? 'N/A',
                  valueColor: context.textPrimary,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _disbursalMiniCard(
                  context,
                  label: "NET DISBURSED AMOUNT",
                  value: details['net_disbursed_amount'] ?? 'N/A',
                  valueColor: const Color(0xFF10B981),
                  isHighlighted: true,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: _disbursalMiniCard(
                  context,
                  label: "FINAL TENURE",
                  value: details['final_tenure'] ?? 'N/A',
                  valueColor: context.textPrimary,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _disbursalMiniCard(
                  context,
                  label: "DISBURSAL DATE",
                  value: details['disbursal_date'] ?? 'N/A',
                  valueColor: context.textPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          _disbursalMiniCard(
            context,
            label: "PROCESS CODE",
            value: details['process_code'] ?? 'N/A',
            valueColor: const Color(0xFF059669),
          ),
        ],
      ),
    );
  }

  Widget _disbursalMiniCard(
    BuildContext context, {
    required String label,
    required String value,
    required Color valueColor,
    bool isHighlighted = false,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 7),
      decoration: BoxDecoration(
        color: isHighlighted
            ? (context.isDark
                ? const Color(0xFF065F46).withValues(alpha: 0.35)
                : const Color(0xFFECFDF5))
            : context.surfaceBg,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: isHighlighted
              ? const Color(0xFFA7F3D0)
              : context.borderColor,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: GoogleFonts.poppins(
              fontSize: 8.5,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.3,
              color: isHighlighted
                  ? const Color(0xFF059669)
                  : context.textMuted,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            style: GoogleFonts.poppins(
              fontSize: 11,
              fontWeight: FontWeight.bold,
              color: valueColor,
            ),
          ),
        ],
      ),
    );
  }

  Map<String, String>? _extractBankDetailsForEvent(
    Map<String, dynamic> item,
    String statusText,
  ) {
    final eventMaps = <Map<String, dynamic>>[item];
    for (final nestedKey in const [
      'sent_to_bank',
      'bank_details',
      'bank',
      'meta',
      'details',
      'data',
    ]) {
      final node = item[nestedKey];
      if (node is Map) {
        final mapped = Map<String, dynamic>.from(node);
        eventMaps.add(mapped);
        if (mapped['bank'] is Map) {
          eventMaps.add(Map<String, dynamic>.from(mapped['bank']));
        }
      }
    }

    String pickStrFrom(List<Map<String, dynamic>> sources, List<String> keys) {
      for (final src in sources) {
        final v = _pickStr(src, keys);
        if (v.isNotEmpty) return v;
      }
      return '';
    }

    final isBankEvent = statusText == 'SENT TO BANK';
    final hasInlineBank = pickStrFrom(eventMaps, const [
      'bank_name',
      'branch_name',
      'contact_person_name',
      'contact_person_number',
    ]).isNotEmpty;

    if (!isBankEvent && !hasInlineBank) {
      return null;
    }

    final leadMap = _leadMap();
    final root = _rootMap();
    final fallbackSources = <Map<String, dynamic>>[];
    if (isBankEvent) {
      for (final src in [leadMap, root]) {
        for (final k in const ['sent_to_bank', 'bank_details', 'bank']) {
          final node = src[k];
          if (node is Map) {
            final mapped = Map<String, dynamic>.from(node);
            fallbackSources.add(mapped);
            if (mapped['bank'] is Map) {
              fallbackSources.add(Map<String, dynamic>.from(mapped['bank']));
            }
          }
        }
        fallbackSources.add(src);
      }
    }
    final sources = <Map<String, dynamic>>[...eventMaps, ...fallbackSources];

    var bankName = pickStrFrom(sources, const [
      'bank_name',
      'lender_name',
      'bank',
    ]);
    if (bankName.isEmpty) {
      for (final src in [item, if (isBankEvent) leadMap, if (isBankEvent) root]) {
        final bankNode = src['bank'];
        if (bankNode is Map) {
          bankName = _pickStr(
            Map<String, dynamic>.from(bankNode),
            const ['bank_name', 'name'],
          );
          if (bankName.isNotEmpty) break;
        }
      }
    }
    if (isBankEvent &&
        bankName.isEmpty &&
        widget.lead.bankName != null &&
        widget.lead.bankName!.trim().isNotEmpty) {
      bankName = widget.lead.bankName!.trim();
    }

    var branchName = pickStrFrom(sources, const [
      'branch_name',
      'bank_branch',
      'branch',
    ]);
    if (isBankEvent &&
        branchName.isEmpty &&
        widget.lead.bankBranch != null &&
        widget.lead.bankBranch!.trim().isNotEmpty) {
      branchName = widget.lead.bankBranch!.trim();
    }

    final contactPerson = pickStrFrom(sources, const [
      'contact_person_name',
      'executive_name',
      'bank_executive',
      'contact_person',
      'contact_name',
    ]);

    final contactNumber = pickStrFrom(sources, const [
      'contact_person_number',
      'contact_number',
      'executive_phone',
      'phone_number',
      'phone',
      'mobile',
    ]);

    if (bankName.isEmpty &&
        branchName.isEmpty &&
        contactPerson.isEmpty &&
        contactNumber.isEmpty) {
      return null;
    }

    return {
      'bank_name': bankName.isNotEmpty ? bankName : 'N/A',
      'branch_name': branchName.isNotEmpty ? branchName : 'N/A',
      'contact_person': contactPerson.isNotEmpty ? contactPerson : 'N/A',
      'contact_number': contactNumber.isNotEmpty ? contactNumber : 'N/A',
    };
  }

  Widget _buildBankSubmissionBox(
    BuildContext context,
    Map<String, String> details,
  ) {
    final contactNumber = details['contact_number'] ?? 'N/A';
    final hasPhone = contactNumber != 'N/A' && contactNumber.trim().isNotEmpty;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: context.isDark
            ? const Color(0xFF083344).withValues(alpha: 0.35)
            : const Color(0xFFF0FDFA),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: const Color(0xFF06B6D4),
          width: 1.2,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.account_balance_outlined,
                size: 13.5,
                color: Color(0xFF0891B2),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  "Bank Submission & Processing Details",
                  style: GoogleFonts.poppins(
                    fontSize: 11.5,
                    fontWeight: FontWeight.bold,
                    color: context.textPrimary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                flex: 3,
                child: _rtoMetricColumn(
                  context,
                  label: "BANK NAME",
                  value: details['bank_name'] ?? 'N/A',
                  valueColor: const Color(0xFF10B981),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                flex: 2,
                child: _rtoMetricColumn(
                  context,
                  label: "BRANCH NAME",
                  value: details['branch_name'] ?? 'N/A',
                  valueColor: context.textPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                flex: 3,
                child: _rtoMetricColumn(
                  context,
                  label: "BANK EXECUTIVE / CONTACT",
                  value: details['contact_person'] ?? 'N/A',
                  valueColor: context.textPrimary,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                flex: 2,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "CONTACT NUMBER",
                      style: GoogleFonts.poppins(
                        fontSize: 8.5,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 0.3,
                        color: context.textMuted,
                      ),
                    ),
                    const SizedBox(height: 2),
                    InkWell(
                      onTap: hasPhone
                          ? () => context
                              .read<LeadsViewModel>()
                              .makePhoneCall(contactNumber)
                          : null,
                      borderRadius: BorderRadius.circular(4),
                      child: Row(
                        children: [
                          if (hasPhone) ...[
                            const Icon(
                              Icons.call_outlined,
                              size: 11.5,
                              color: Color(0xFF10B981),
                            ),
                            const SizedBox(width: 4),
                          ],
                          Expanded(
                            child: Text(
                              contactNumber,
                              style: GoogleFonts.poppins(
                                fontSize: 10.5,
                                fontWeight: FontWeight.bold,
                                color: hasPhone
                                    ? const Color(0xFF10B981)
                                    : context.textPrimary,
                              ),
                            ),
                          ),
                        ],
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
  }
}
