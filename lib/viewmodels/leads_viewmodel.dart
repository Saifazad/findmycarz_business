import 'dart:convert';
import 'dart:io';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../core/constants/api_config.dart';
import '../core/network/api_exceptions.dart';
import '../core/network/dio_client.dart';
import '../models/contact_enquiry_model.dart';
import '../models/crm_lead_model.dart';
import '../models/insurance_lead_model.dart';

class FilteredLeadsResponse {
  final List<CrmLeadModel> leads;
  final int totalLeads;
  final int newLeads;
  final int inPipeline;
  final double disbursedAmount;
  final String? disbursedFormatted;
  final int runningCases;
  final int unassignedCases;

  const FilteredLeadsResponse({
    required this.leads,
    this.totalLeads = 0,
    this.newLeads = 0,
    this.inPipeline = 0,
    this.disbursedAmount = 0,
    this.disbursedFormatted,
    this.runningCases = 0,
    this.unassignedCases = 0,
  });
}

class LeadsViewModel extends ChangeNotifier {
  final DioClient _dioClient = DioClient();

  bool _isLoading = false;
  String? _errorMessage;
  List<CrmLeadModel> _leads = [];
  String _activeFilter = "All";
  int _summaryTotalLeads = 0;
  int _summaryNewLeads = 0;
  int _summaryInPipeline = 0;
  double _summaryDisbursedAmount = 0;
  int _summaryRunningCases = 0;
  int _summaryUnassignedRunning = 0;
  int _contactTotal = 0;
  List<Map<String, String>> _ajaxCars = [];
  List<Map<String, String>> _ajaxStates = [];
  List<Map<String, String>> _ajaxCities = [];
  final List<Map<String, String>> _metaCities = [];
  List<Map<String, String>> _metaLoanTypes = [];
  List<Map<String, String>> _metaLeadSources = [];
  List<Map<String, dynamic>> _metaLeadStatuses = [];
  List<Map<String, String>> _metaAdministrators = [];
  List<Map<String, String>> _metaDealers = [];
  List<Map<String, String>> _metaBanks = [];
  Map<String, Map<String, int>> _statsSources = {};
  Map<String, Map<String, int>> _statsCards = {};
  Map<String, int> _statsTypeCounts = {};
  bool _isLoadingCities = false;
  bool _isLoadingMeta = false;
  DateTime? _lastFetched;
  String _lastFetchKey = '';
  String? _lastFetchType;
  String? _lastFetchMonth;
  Future<void>? _inFlightLeadsFuture;
  String _inFlightLeadsKey = '';
  DateTime? _metaOptionsFetchedAt;
  Future<void>? _inFlightMetaOptionsFuture;
  DateTime? _metaStatusesFetchedAt;
  Future<void>? _inFlightMetaStatusesFuture;

  bool get isLoading => _isLoading;
  bool get isLoadingMeta => _isLoadingMeta;
  String? get errorMessage => _errorMessage;
  String get activeFilter => _activeFilter;
  List<CrmLeadModel> get leads => List.unmodifiable(_leads);
  int get summaryTotalLeads =>
      _summaryTotalLeads > 0 ? _summaryTotalLeads : _leads.length;
  int get summaryNewLeads => _summaryNewLeads;
  int get summaryInPipeline => _summaryInPipeline;
  double get summaryDisbursedAmount => _summaryDisbursedAmount;
  int get summaryRunningCases => _summaryRunningCases;
  int get summaryUnassignedRunning => _summaryUnassignedRunning;
  int get contactTotal => _contactTotal;
  List<Map<String, String>> get ajaxCars => List.unmodifiable(_ajaxCars);
  List<Map<String, String>> get ajaxStates => List.unmodifiable(_ajaxStates);
  List<Map<String, String>> get ajaxCities => List.unmodifiable(_ajaxCities);
  List<Map<String, String>> get metaLoanTypes =>
      List.unmodifiable(_metaLoanTypes);
  List<Map<String, String>> get metaLeadSources =>
      List.unmodifiable(_metaLeadSources);
  List<Map<String, dynamic>> get metaLeadStatuses =>
      List.unmodifiable(_metaLeadStatuses);
  List<Map<String, String>> get metaAdministrators =>
      List.unmodifiable(_metaAdministrators);
  List<Map<String, String>> get metaDealers =>
      List.unmodifiable(_metaDealers);
  List<Map<String, String>> get metaBanks => List.unmodifiable(_metaBanks);
  Map<String, Map<String, int>> get statsSources => _statsSources;
  Map<String, Map<String, int>> get statsCards => _statsCards;
  Map<String, int> get statsTypeCounts => _statsTypeCounts;
  bool get isLoadingCities => _isLoadingCities;

  List<CrmLeadModel> get filteredLeads {
    if (_activeFilter == "All") return _leads;
    return _leads.where((l) {
      final f = _activeFilter.toLowerCase();
      final s = l.status.toLowerCase();
      final rs = l.rawStatus.toLowerCase();
      return s == f || rs == f || s.contains(f) || rs.contains(f);
    }).toList();
  }

  Future<void> fetchLeads({
    String? type,
    String? month,
    bool forceRefresh = false,
  }) {
    final key =
        '${type?.trim().toLowerCase() ?? 'all'}|${month?.trim() ?? ''}';
    if (!forceRefresh &&
        _lastFetchKey == key &&
        _lastFetched != null &&
        _leads.isNotEmpty &&
        DateTime.now().difference(_lastFetched!) <
            const Duration(seconds: 30)) {
      return Future.value();
    }
    if (!forceRefresh &&
        _inFlightLeadsFuture != null &&
        _inFlightLeadsKey == key) {
      return _inFlightLeadsFuture!;
    }
    _inFlightLeadsKey = key;
    _lastFetchType = type;
    _lastFetchMonth = month;
    _inFlightLeadsFuture =
        _runFetchLeads(type: type, month: month, cacheKey: key);
    return _inFlightLeadsFuture!;
  }

  Future<void> _refreshCurrentLeadsScope() {
    return fetchLeads(
      type: _lastFetchType,
      month: _lastFetchMonth,
      forceRefresh: true,
    );
  }

  bool _shouldFallbackToRest(Object error) {
    if (error is ApiException) {
      return error.statusCode == 404 ||
          error.statusCode == 405 ||
          error.statusCode == 501;
    }
    return false;
  }

  Future<void> _runFetchLeads({
    String? type,
    String? month,
    required String cacheKey,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    _summaryTotalLeads = 0;
    _summaryNewLeads = 0;
    _summaryInPipeline = 0;
    _summaryDisbursedAmount = 0;
    _summaryRunningCases = 0;
    _summaryUnassignedRunning = 0;
    notifyListeners();

    try {
      final allLeads = <CrmLeadModel>[];
      int currentPage = 1;
      int lastPage = 1;

      do {
        final response = await _dioClient.get(
          ApiConfig.crmLeads,
          queryParameters: {
            'page': currentPage,
            'per_page': 100,
            if (type != null &&
                type.trim().isNotEmpty &&
                type.toLowerCase() != 'all')
              'type': type.trim(),
            if (month != null && month.trim().isNotEmpty) 'month': month.trim(),
          },
        );

        if (response.statusCode == 200 && response.data != null) {
          final body = response.data;
          if (body is Map) {
            final summary = body['summary'];
            final rtoAgentStats = currentPage == 1
                ? (body['rto_agent_stats'] is Map
                    ? body['rto_agent_stats'] as Map
                    : (summary is Map && summary['rto_agent_stats'] is Map
                        ? summary['rto_agent_stats'] as Map
                        : null))
                : null;
            if (summary is Map && currentPage == 1) {
              _summaryTotalLeads =
                  int.tryParse(summary['total_leads']?.toString() ?? '0') ?? 0;
              _summaryNewLeads =
                  int.tryParse(summary['new_leads']?.toString() ?? '0') ?? 0;
              _summaryInPipeline = int.tryParse((summary['in_process'] ??
                              summary['in_process_leads'] ??
                              summary['in process'] ??
                              summary['inProcess'] ??
                              summary['in_pipeline'] ??
                              summary['pipeline'] ??
                              summary['in_pipeline_leads'])
                          ?.toString() ??
                      '0') ??
                  0;
              _summaryDisbursedAmount = double.tryParse(
                      (summary['disbursed_amount'] ??
                                  summary['total_disbursed_amount'] ??
                                  summary['disbursed'])
                              ?.toString() ??
                          '0') ??
                  0;
              final summaryRto =
                  summary['rto'] is Map ? summary['rto'] as Map : const {};
              _summaryRunningCases = int.tryParse(
                      (rtoAgentStats?['total_running'] ??
                                  summary['running_cases'] ??
                                  summary['all_running_cases'] ??
                                  summary['rto_running'] ??
                                  summary['running_rto'] ??
                                  summary['running'] ??
                                  summaryRto['running'])
                              ?.toString() ??
                          '0') ??
                  0;
              _summaryUnassignedRunning = int.tryParse(
                      (rtoAgentStats?['unassigned'] ??
                                  summary['unassigned_cases'] ??
                                  summary['unassigned_running'] ??
                                  summary['rto_unassigned'] ??
                                  summary['unassigned_leads'] ??
                                  summary['unassigned'] ??
                                  summaryRto['unassigned'])
                              ?.toString() ??
                          '0') ??
                  0;
            } else if (rtoAgentStats != null && currentPage == 1) {
              _summaryRunningCases = int.tryParse(
                      rtoAgentStats['total_running']?.toString() ?? '0') ??
                  _summaryRunningCases;
              _summaryUnassignedRunning = int.tryParse(
                      rtoAgentStats['unassigned']?.toString() ?? '0') ??
                  _summaryUnassignedRunning;
            }
            final pagination = body['pagination'];
            if (pagination is Map) {
              lastPage =
                  int.tryParse(pagination['last_page']?.toString() ?? '1') ?? 1;
            }
          }

          final rawList = body is Map
              ? (body['data'] ?? body['leads'] ?? const [])
              : (body is List ? body : const []);
          if (rawList is List) {
            for (final item in rawList) {
              if (item is Map) {
                allLeads.add(
                    CrmLeadModel.fromJson(Map<String, dynamic>.from(item)));
              }
            }
          }
        }
        currentPage++;
      } while (currentPage <= lastPage);

      _leads = allLeads;
      _lastFetched = DateTime.now();
      _lastFetchKey = cacheKey;
      final hasMonthFilter = month != null && month.trim().isNotEmpty;
      if (!hasMonthFilter) {
        await _fetchLeadsStatsInternal(type: type);
      }
    } catch (e) {
      _errorMessage = e.toString().replaceFirst('Exception: ', '');
    } finally {
      _inFlightLeadsFuture = null;
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<List<CrmLeadModel>> fetchFilteredLeads({
    String? type,
    String? status,
    String? source,
  }) async {
    final res = await fetchFilteredLeadsWithStats(
      type: type,
      status: status,
      source: source,
    );
    return res.leads;
  }

  /// Fetch leads and API summary/RTO stats directly from
  /// GET /leads?status=...&source=...&types=... (and /leads/stats fallback)
  /// without mutating the hub's cached [_leads] list.
  Future<FilteredLeadsResponse> fetchFilteredLeadsWithStats({
    String? type,
    String? status,
    String? source,
  }) async {
    final results = <CrmLeadModel>[];
    int currentPage = 1;
    int lastPage = 1;
    final resolvedTypes =
        (type != null && type.trim().isNotEmpty) ? type.trim() : 'all';

    int totalLeads = 0;
    int newLeads = 0;
    int inPipeline = 0;
    double disbursedAmount = 0;
    String? disbursedFormatted;
    int runningCases = 0;
    int unassignedCases = 0;
    bool hasRtoStatsFromLeads = false;
    bool hasSummaryFromLeads = false;

    int parseInt(dynamic v) => int.tryParse(v?.toString() ?? '') ?? 0;
    double parseDouble(dynamic v) => double.tryParse(v?.toString() ?? '') ?? 0;

    do {
      final queryParams = <String, dynamic>{
        if (status != null && status.trim().isNotEmpty)
          'status': status.trim(),
        if (source != null && source.trim().isNotEmpty)
          'source': source.trim(),
        'types': resolvedTypes,
        if (currentPage > 1) 'page': currentPage,
        'per_page': 100,
      };

      final response = await _dioClient.get(
        ApiConfig.crmLeads,
        queryParameters: queryParams,
      );

      if (response.statusCode == 200 && response.data != null) {
        final body = response.data;
        if (body is Map) {
          if (currentPage == 1) {
            final summary = body['summary'];
            if (summary is Map) {
              hasSummaryFromLeads = true;
              totalLeads = parseInt(summary['total_leads'] ?? summary['total']);
              newLeads = parseInt(summary['new_leads'] ?? summary['new']);
              inPipeline = parseInt(summary['in_process'] ??
                  summary['in_pipeline'] ??
                  summary['in_pipeline_leads'] ??
                  summary['pipeline']);
              disbursedAmount = parseDouble(summary['total_disbursed_amount'] ??
                  summary['disbursed_amount'] ??
                  summary['disbursed']);
              final fmt = summary['total_disbursed_amount_formatted']
                  ?.toString()
                  .trim();
              if (fmt != null &&
                  fmt.isNotEmpty &&
                  fmt.toLowerCase() != 'null') {
                disbursedFormatted = fmt;
              }
            }
            final rtoStats = body['rto_agent_stats'] is Map
                ? body['rto_agent_stats'] as Map
                : (summary is Map && summary['rto_agent_stats'] is Map
                    ? summary['rto_agent_stats'] as Map
                    : null);
            if (rtoStats != null) {
              hasRtoStatsFromLeads = true;
              runningCases = parseInt(rtoStats['total_running'] ??
                  rtoStats['running_cases'] ??
                  rtoStats['running']);
              unassignedCases = parseInt(
                  rtoStats['unassigned'] ?? rtoStats['unassigned_cases']);
            }
          }
          final pagination = body['pagination'];
          if (pagination is Map) {
            lastPage =
                int.tryParse(pagination['last_page']?.toString() ?? '1') ?? 1;
          }
        }
        final rawList = body is Map
            ? (body['data'] ?? body['leads'] ?? const [])
            : (body is List ? body : const []);
        if (rawList is List) {
          for (final item in rawList) {
            if (item is Map) {
              results.add(
                CrmLeadModel.fromJson(Map<String, dynamic>.from(item)),
              );
            }
          }
        }
      }
      currentPage++;
    } while (currentPage <= lastPage);

    // Fetch /leads/stats only if summary or RTO stats were missing from /leads
    if (!hasSummaryFromLeads || !hasRtoStatsFromLeads) {
      try {
        final statsRes = await _dioClient.get(
          ApiConfig.crmLeadsStats,
          queryParameters: resolvedTypes.toLowerCase() != 'all'
              ? {'type': resolvedTypes}
              : null,
        );
        if (statsRes.statusCode == 200 && statsRes.data is Map) {
          final body = Map<String, dynamic>.from(statsRes.data as Map);
          final statsMap = body['data'] is Map
              ? Map<String, dynamic>.from(body['data'] as Map)
              : (body['stats'] is Map
                  ? Map<String, dynamic>.from(body['stats'] as Map)
                  : body);
          if (!hasSummaryFromLeads) {
            totalLeads = parseInt(statsMap['total_leads'] ?? statsMap['total']);
            newLeads = parseInt(statsMap['new_leads'] ?? statsMap['new']);
            inPipeline = parseInt(statsMap['in_process'] ??
                statsMap['in_pipeline'] ??
                statsMap['in_process_leads'] ??
                statsMap['pipeline']);
            disbursedAmount = parseDouble(statsMap['total_disbursed_amount'] ??
                statsMap['disbursed_amount'] ??
                statsMap['disbursed']);
            final fmt =
                statsMap['total_disbursed_amount_formatted']?.toString().trim();
            if (fmt != null && fmt.isNotEmpty && fmt.toLowerCase() != 'null') {
              disbursedFormatted = fmt;
            }
          }
          final rtoStats = statsMap['rto_agent_stats'] is Map
              ? statsMap['rto_agent_stats'] as Map
              : (body['rto_agent_stats'] is Map
                  ? body['rto_agent_stats'] as Map
                  : null);
          if (!hasRtoStatsFromLeads && rtoStats != null) {
            runningCases = parseInt(rtoStats['total_running'] ??
                rtoStats['running_cases'] ??
                rtoStats['running']);
            unassignedCases =
                parseInt(rtoStats['unassigned'] ?? rtoStats['unassigned_cases']);
          }
        }
      } catch (_) {}
    }

    return FilteredLeadsResponse(
      leads: results,
      totalLeads: totalLeads,
      newLeads: newLeads,
      inPipeline: inPipeline,
      disbursedAmount: disbursedAmount,
      disbursedFormatted: disbursedFormatted,
      runningCases: runningCases,
      unassignedCases: unassignedCases,
    );
  }

  /// Mark a loan lead dashboard card as seen via
  /// POST /api/admin/leads/mark-card-seen
  Future<void> markCardSeen({
    required String card,
    String? type,
  }) async {
    final cleanCard = card.trim();
    if (cleanCard.isEmpty) return;
    try {
      await _dioClient.post(
        ApiConfig.leadUpdateCardSeen,
        data: {
          'card': cleanCard,
          'card_key': cleanCard,
          'status': cleanCard,
          if (type != null &&
              type.trim().isNotEmpty &&
              type.toLowerCase() != 'all')
            'type': type.trim(),
        },
      );
    } catch (_) {}
  }

  Future<void> _fetchLeadsStatsInternal({String? type}) async {
    try {
      final response = await _dioClient.get(
        ApiConfig.crmLeadsStats,
        queryParameters: (type != null &&
                type.trim().isNotEmpty &&
                type.toLowerCase() != 'all')
            ? {'type': type.trim()}
            : null,
      );
      if (response.statusCode == 200 && response.data is Map) {
        final body = Map<String, dynamic>.from(response.data as Map);
        final statsMap = (body['data'] is Map)
            ? Map<String, dynamic>.from(body['data'] as Map)
            : (body['stats'] is Map)
                ? Map<String, dynamic>.from(body['stats'] as Map)
                : (body['summary'] is Map)
                    ? Map<String, dynamic>.from(body['summary'] as Map)
                    : body;

        final rawTotal = statsMap['total_leads'] ?? statsMap['total'];
        final total = int.tryParse(rawTotal?.toString() ?? '');
        if (total != null) _summaryTotalLeads = total;

        final rawNew = statsMap['new_leads'] ?? statsMap['new'];
        final newVal = int.tryParse(rawNew?.toString() ?? '');
        if (newVal != null) _summaryNewLeads = newVal;

        final pipelineVal = int.tryParse((statsMap['in_process'] ??
                    statsMap['in_process_leads'] ??
                    statsMap['in process'] ??
                    statsMap['inProcess'] ??
                    statsMap['in_pipeline'] ??
                    statsMap['pipeline'] ??
                    statsMap['in_pipeline_leads'] ??
                    statsMap['pipeline_leads'])
                ?.toString() ??
            '');
        if (pipelineVal != null) {
          _summaryInPipeline = pipelineVal;
        }

        final disbVal = double.tryParse((statsMap['disbursed_amount'] ??
                    statsMap['total_disbursed_amount'] ??
                    statsMap['disbursed'])
                ?.toString() ??
            '');
        if (disbVal != null) {
          _summaryDisbursedAmount = disbVal;
        }

        final rtoMap =
            statsMap['rto'] is Map ? statsMap['rto'] as Map : const {};
        final rtoAgentStats = statsMap['rto_agent_stats'] is Map
            ? statsMap['rto_agent_stats'] as Map
            : const {};
        final runningVal = int.tryParse((rtoAgentStats['total_running'] ??
                    statsMap['running_cases'] ??
                    statsMap['all_running_cases'] ??
                    statsMap['rto_running'] ??
                    statsMap['running_rto'] ??
                    rtoMap['running'])
                ?.toString() ??
            '');
        if (runningVal != null) _summaryRunningCases = runningVal;

        final unassignedVal = int.tryParse((rtoAgentStats['unassigned'] ??
                    statsMap['unassigned_cases'] ??
                    statsMap['unassigned_running'] ??
                    statsMap['rto_unassigned'] ??
                    statsMap['unassigned'] ??
                    rtoMap['unassigned'])
                ?.toString() ??
            '');
        if (unassignedVal != null) _summaryUnassignedRunning = unassignedVal;

        Map<String, Map<String, int>> parseStatBuckets(dynamic raw) {
          final parsed = <String, Map<String, int>>{};
          if (raw is Map) {
            for (final entry in raw.entries) {
              if (entry.value is Map) {
                final inner = entry.value as Map;
                parsed[entry.key.toString()] = {
                  'total': int.tryParse('${inner['total'] ?? 0}') ?? 0,
                  'today': int.tryParse('${inner['today'] ?? 0}') ?? 0,
                  'new': int.tryParse(
                          '${inner['new'] ?? inner['today'] ?? 0}') ??
                      0,
                };
              }
            }
          }
          return parsed;
        }

        final parsedSources = parseStatBuckets(statsMap['sources']);
        if (parsedSources.isNotEmpty) {
          _statsSources = parsedSources;
        }
        final parsedCards = parseStatBuckets(statsMap['cards']);
        if (parsedCards.isNotEmpty) {
          _statsCards = parsedCards;
        }
        final rawTypeCounts = statsMap['type_counts'];
        if (rawTypeCounts is Map) {
          final nextTypeCounts = <String, int>{};
          for (final e in rawTypeCounts.entries) {
            final v = int.tryParse('${e.value ?? 0}');
            if (v != null) nextTypeCounts[e.key.toString()] = v;
          }
          if (nextTypeCounts.isNotEmpty) {
            _statsTypeCounts = nextTypeCounts;
          }
        }
      }
    } catch (_) {}
  }

  Future<void> fetchLeadsStats({String? type}) async {
    await _fetchLeadsStatsInternal(type: type);
    notifyListeners();
  }

  Future<List<InsuranceLead>> fetchInsuranceLeadsPage({
    required int pageKey,
    required int pageSize,
    String searchQuery = "",
  }) async {
    final response = await _dioClient.get(
      ApiConfig.insuranceLeads,
      queryParameters: {
        'page': pageKey,
        'per_page': pageSize,
        if (searchQuery.trim().isNotEmpty) 'search': searchQuery.trim(),
      },
    );

    if (response.statusCode == 200 && response.data != null) {
      final body = response.data;
      final rawList = body is Map
          ? (body['data'] ?? body['leads'] ?? const [])
          : (body is List ? body : const []);

      if (rawList is List) {
        final parsed = rawList
            .whereType<Map>()
            .map((e) => InsuranceLead.fromJson(Map<String, dynamic>.from(e)))
            .toList();

        if (searchQuery.trim().isNotEmpty) {
          final q = searchQuery.trim().toLowerCase();
          return parsed.where((lead) {
            return lead.id.toLowerCase().contains(q) ||
                lead.ownerName.toLowerCase().contains(q) ||
                lead.regNumber.toLowerCase().contains(q) ||
                lead.phone.toLowerCase().contains(q) ||
                lead.email.toLowerCase().contains(q) ||
                lead.city.toLowerCase().contains(q) ||
                lead.status.toLowerCase().contains(q);
          }).toList();
        }
        return parsed;
      }
    }
    return [];
  }

  Future<List<ContactEnquiry>> fetchContactEnquiriesPage({
    required int pageKey,
    required int pageSize,
    String searchQuery = "",
  }) async {
    final response = await _dioClient.get(
      ApiConfig.contactLeads,
      queryParameters: {
        'page': pageKey,
        'per_page': pageSize,
        if (searchQuery.trim().isNotEmpty) 'search': searchQuery.trim(),
      },
    );

    if (response.statusCode == 200 && response.data != null) {
      final body = response.data;
      if (body is Map) {
        final pagination = body['pagination'];
        final summary = body['summary'];
        if (pagination is Map && pagination['total'] != null) {
          _contactTotal =
              int.tryParse(pagination['total'].toString()) ?? _contactTotal;
        } else if (summary is Map &&
            (summary['total_leads'] ?? summary['total']) != null) {
          _contactTotal = int.tryParse(
                  (summary['total_leads'] ?? summary['total']).toString()) ??
              _contactTotal;
        }
      }

      final rawList = body is Map
          ? (body['data'] ?? body['enquiries'] ?? body['leads'] ?? const [])
          : (body is List ? body : const []);

      if (rawList is List) {
        final parsed = rawList
            .whereType<Map>()
            .map((e) => ContactEnquiry.fromJson(Map<String, dynamic>.from(e)))
            .toList();

        if (searchQuery.trim().isNotEmpty) {
          final q = searchQuery.trim().toLowerCase();
          return parsed.where((item) {
            return item.name.toLowerCase().contains(q) ||
                item.phone.toLowerCase().contains(q) ||
                item.email.toLowerCase().contains(q) ||
                item.city.toLowerCase().contains(q) ||
                item.message.toLowerCase().contains(q);
          }).toList();
        }
        return parsed;
      }
    }
    return [];
  }

  /// Delete a single insurance lead via DELETE /leads/insurance/{id}
  Future<void> deleteInsuranceLead(String id) async {
    final cleanId = id.trim();
    if (cleanId.isEmpty) {
      throw Exception('Invalid lead ID');
    }
    final response =
        await _dioClient.delete('${ApiConfig.insuranceLeads}/$cleanId');
    _validateDeleteContactResponse(response, 'Failed to delete insurance lead');
  }

  /// Delete multiple insurance leads via POST /leads/insurance/delete-multiple
  Future<void> deleteMultipleInsuranceLeads(List<String> ids) async {
    final cleanIds = _normalizeDeleteIds(ids, 'No leads selected');
    final response = await _dioClient.post(
      '${ApiConfig.insuranceLeads}/delete-multiple',
      data: {'ids': cleanIds},
    );
    _validateDeleteContactResponse(
        response, 'Failed to delete selected insurance leads');
  }

  /// Delete a contact enquiry via DELETE /leads/contact/{id}
  Future<void> deleteContactEnquiry(String id) async {
    final cleanId = id.trim();
    if (cleanId.isEmpty) {
      throw Exception('Invalid enquiry ID');
    }
    final response =
        await _dioClient.delete('${ApiConfig.contactLeads}/$cleanId');
    _validateDeleteContactResponse(response, 'Failed to delete enquiry');
    if (_contactTotal > 0) {
      _contactTotal--;
      notifyListeners();
    }
  }

  /// Delete multiple contact enquiries via POST /leads/contact/delete-multiple
  Future<void> deleteMultipleContactEnquiries(List<String> ids) async {
    final cleanIds = _normalizeDeleteIds(ids, 'No enquiries selected');
    final response = await _dioClient.post(
      '${ApiConfig.contactLeads}/delete-multiple',
      data: {'ids': cleanIds},
    );
    _validateDeleteContactResponse(
        response, 'Failed to delete selected enquiries');
    if (_contactTotal > 0) {
      _contactTotal = (_contactTotal - cleanIds.length).clamp(0, _contactTotal);
      notifyListeners();
    }
  }

  List<dynamic> _normalizeDeleteIds(List<String> ids, String emptyError) {
    final cleanIds = ids
        .map((id) => id.trim())
        .where((id) => id.isNotEmpty)
        .map((id) => int.tryParse(id) ?? id)
        .toList();
    if (cleanIds.isEmpty) {
      throw Exception(emptyError);
    }
    return cleanIds;
  }

  void _validateDeleteContactResponse(dynamic response, String fallbackError) {
    if (response.statusCode != 200 && response.statusCode != 204) {
      throw Exception(fallbackError);
    }
    if (response.data is Map) {
      final body = response.data as Map;
      if (body['status'] == false || body['success'] == false) {
        throw Exception(body['message']?.toString() ?? fallbackError);
      }
    }
  }

  void setFilter(String filter) {
    _activeFilter = filter;
    notifyListeners();
  }

  /// Fetch cars list for Create Lead from GET /api/admin/leads/meta/cars
  Future<List<Map<String, String>>> fetchLeadAjaxCars() async {
    try {
      final response = await _dioClient.get(ApiConfig.leadAjaxCars);
      if (response.statusCode == 200 && response.data != null) {
        final body = response.data;
        final rawList = body is List
            ? body
            : (body is Map
                ? (body['data'] ?? body['cars'] ?? body['results'] ?? const [])
                : const []);
        if (rawList is List) {
          final parsed = <Map<String, String>>[];
          for (final item in rawList) {
            if (item is Map) {
              final map = Map<String, dynamic>.from(item);
              final id = (map['id'] ?? map['car_id'] ?? '').toString().trim();
              final name = (map['name'] ??
                      map['car_name'] ??
                      map['title'] ??
                      map['text'] ??
                      map['label'] ??
                      '')
                  .toString()
                  .trim();
              if (name.isNotEmpty || id.isNotEmpty) {
                parsed.add({'id': id, 'name': name});
              }
            } else if (item is String && item.trim().isNotEmpty) {
              parsed.add({'id': '', 'name': item.trim()});
            }
          }
          _ajaxCars = parsed;
          notifyListeners();
          return _ajaxCars;
        }
      }
    } catch (_) {}
    return _ajaxCars;
  }

  /// Fetch dropdown metadata from GET /api/admin/leads/meta/options (with 3-min TTL)
  Future<void> fetchLeadMetaOptions({bool forceRefresh = false}) async {
    final now = DateTime.now();
    if (!forceRefresh &&
        _metaOptionsFetchedAt != null &&
        now.difference(_metaOptionsFetchedAt!).inMinutes < 3 &&
        _metaLoanTypes.isNotEmpty) {
      return;
    }
    if (_inFlightMetaOptionsFuture != null) {
      return _inFlightMetaOptionsFuture!;
    }
    final future = _runFetchLeadMetaOptions();
    _inFlightMetaOptionsFuture = future;
    try {
      await future;
    } finally {
      if (identical(_inFlightMetaOptionsFuture, future)) {
        _inFlightMetaOptionsFuture = null;
      }
    }
  }

  Future<void> _runFetchLeadMetaOptions() async {
    _isLoadingMeta = true;
    notifyListeners();
    try {
      final response = await _dioClient.get(ApiConfig.leadsMetaOptions);
      if (response.statusCode == 200 && response.data != null) {
        final body = _decodeIfJsonString(response.data);
        final data = body is Map
            ? (body['data'] is Map ? Map<String, dynamic>.from(body['data']) : Map<String, dynamic>.from(body))
            : <String, dynamic>{};

        List<Map<String, String>> parseKeyLabels(dynamic raw) {
          final out = <Map<String, String>>[];
          if (raw is List) {
            for (final item in raw) {
              if (item is Map) {
                final key = (item['key'] ?? item['code'] ?? item['value'] ?? '')
                    .toString()
                    .trim();
                final label =
                    (item['label'] ?? item['name'] ?? item['title'] ?? key)
                        .toString()
                        .trim();
                if (key.isNotEmpty || label.isNotEmpty) {
                  out.add({
                    'key': key.isNotEmpty ? key : label,
                    'label': label.isNotEmpty ? label : key,
                  });
                }
              }
            }
          } else if (raw is Map) {
            for (final entry in raw.entries) {
              out.add({
                'key': entry.key.toString().trim(),
                'label': entry.value.toString().trim(),
              });
            }
          }
          return out;
        }

        final parsedLoanTypes = parseKeyLabels(data['loan_types']);
        if (parsedLoanTypes.isNotEmpty) _metaLoanTypes = parsedLoanTypes;

        final parsedSources = parseKeyLabels(data['lead_sources']);
        if (parsedSources.isNotEmpty) _metaLeadSources = parsedSources;

        final rawStatuses = data['lead_statuses'];
        if (rawStatuses is List) {
          final out = <Map<String, dynamic>>[];
          for (final item in rawStatuses) {
            if (item is Map) {
              final key = (item['key'] ?? '').toString().trim();
              final label = (item['label'] ?? key).toString().trim();
              if (key.isNotEmpty || label.isNotEmpty) {
                out.add({
                  'key': key.isNotEmpty ? key : label,
                  'label': label.isNotEmpty ? label : key,
                  if (item['can_move_to'] is List)
                    'can_move_to': (item['can_move_to'] as List)
                        .map((e) => e.toString())
                        .toList(),
                });
              }
            }
          }
          if (out.isNotEmpty) _metaLeadStatuses = out;
        }

        List<Map<String, String>> parseStaffList(dynamic raw) {
          final out = <Map<String, String>>[];
          if (raw is List) {
            for (final item in raw) {
              if (item is Map) {
                final id = (item['id'] ?? '').toString().trim();
                final name = (item['full_name'] ??
                        item['name'] ??
                        item['username'] ??
                        '')
                    .toString()
                    .trim();
                final code =
                    (item['administrator_id'] ?? item['code'] ?? '')
                        .toString()
                        .trim();
                final roleName =
                    (item['role_name'] ?? '').toString().trim();
                if (id.isNotEmpty && name.isNotEmpty) {
                  out.add({
                    'id': id,
                    'name': name,
                    'code': code,
                    'role_name': roleName,
                    'label': code.isNotEmpty ? '$name ($code)' : name,
                  });
                }
              }
            }
          }
          return out;
        }

        final parsedAdmins = parseStaffList(data['administrators']);
        if (parsedAdmins.isNotEmpty) _metaAdministrators = parsedAdmins;

        final parsedDealers = parseStaffList(data['dealers'] ?? data['agents']);
        if (parsedDealers.isNotEmpty) _metaDealers = parsedDealers;

        final rawBanks = data['banks'];
        if (rawBanks is List) {
          _metaBanks = _parseIdNameList(
            rawBanks,
            nameKeys: const ['name', 'bank_name', 'title'],
            idKeys: const ['id'],
          );
        }

        final rawStates = data['states'];
        if (rawStates is List) {
          final parsedStates = _parseIdNameList(
            rawStates,
            nameKeys: const ['state_name', 'name', 'title', 'label'],
            idKeys: const ['id', 'state_id'],
          );
          if (parsedStates.isNotEmpty) _ajaxStates = parsedStates;
        }

        final rawCities = data['cities'];
        if (rawCities is List) {
          _metaCities
            ..clear()
            ..addAll(_extractCityList(rawCities));
        }

        _metaOptionsFetchedAt = DateTime.now();
      }
    } catch (_) {
      // Non-fatal; callers handle empty fallback safely
    } finally {
      _isLoadingMeta = false;
      notifyListeners();
    }
  }

  /// Fetch all lead lifecycle statuses from GET /api/admin/leads/meta/statuses
  Future<List<Map<String, dynamic>>> fetchLeadMetaStatuses({
    bool forceRefresh = false,
  }) async {
    final now = DateTime.now();
    if (!forceRefresh &&
        _metaStatusesFetchedAt != null &&
        now.difference(_metaStatusesFetchedAt!).inMinutes < 3 &&
        _metaLeadStatuses.isNotEmpty) {
      return _metaLeadStatuses;
    }
    if (_inFlightMetaStatusesFuture != null) {
      await _inFlightMetaStatusesFuture;
      return _metaLeadStatuses;
    }
    final future = () async {
      try {
        final response = await _dioClient.get(ApiConfig.leadsMetaStatuses);
        if (response.statusCode == 200 && response.data != null) {
          final body = _decodeIfJsonString(response.data);
          final data = body is Map
              ? (body['data'] is Map
                  ? Map<String, dynamic>.from(body['data'])
                  : Map<String, dynamic>.from(body))
              : <String, dynamic>{};
          final rawStatuses = data['statuses'];
          if (rawStatuses is List) {
            final out = <Map<String, dynamic>>[];
            for (final item in rawStatuses) {
              if (item is Map) {
                final key = (item['key'] ?? '').toString().trim();
                final label = (item['label'] ?? key).toString().trim();
                if (key.isNotEmpty || label.isNotEmpty) {
                  out.add({
                    'key': key.isNotEmpty ? key : label,
                    'label': label.isNotEmpty ? label : key,
                    if (item['can_move_to'] is List)
                      'can_move_to': (item['can_move_to'] as List)
                          .map((e) => e.toString())
                          .toList(),
                  });
                }
              }
            }
            if (out.isNotEmpty) {
              _metaLeadStatuses = out;
              _metaStatusesFetchedAt = DateTime.now();
              notifyListeners();
            }
          }
        }
      } catch (_) {}
    }();
    _inFlightMetaStatusesFuture = future;
    try {
      await future;
    } finally {
      if (identical(_inFlightMetaStatusesFuture, future)) {
        _inFlightMetaStatusesFuture = null;
      }
    }
    return _metaLeadStatuses;
  }

  /// Fetch states list for Create Lead from lightweight GET /administrators/meta/states
  Future<List<Map<String, String>>> fetchLeadStates() async {
    if (_ajaxStates.isNotEmpty) return _ajaxStates;
    try {
      final response =
          await _dioClient.get(ApiConfig.administratorsMetaStates);
      if (response.statusCode == 200 && response.data != null) {
        final body = _decodeIfJsonString(response.data);
        final rawList = body is List
            ? body
            : (body is Map
                ? (body['data'] is List
                    ? body['data']
                    : (body['states'] ??
                        (body['data'] is Map ? body['data']['states'] : null) ??
                        const []))
                : const []);
        if (rawList is List) {
          _ajaxStates = _parseIdNameList(
            rawList,
            nameKeys: const ['state_name', 'name', 'title', 'label'],
            idKeys: const ['id', 'state_id'],
          );
        }
        notifyListeners();
        return _ajaxStates;
      }
    } catch (_) {}
    return _ajaxStates;
  }

  /// Fetch cities list for selected state from GET /api/admin/leads/meta/cities?state_id=...
  Future<List<Map<String, String>>> fetchLeadAjaxCities(String stateId) async {
    final cleanId = stateId.trim();
    if (cleanId.isEmpty) {
      clearAjaxCities();
      return _ajaxCities;
    }
    _isLoadingCities = true;
    _ajaxCities = [];
    notifyListeners();
    try {
      // 1. Try primary endpoint: GET /api/admin/leads/meta/cities?state_id=...
      try {
        final response = await _dioClient.get(
          ApiConfig.leadAjaxCities,
          queryParameters: {'state_id': cleanId},
        );
        if (response.statusCode == 200 && response.data != null) {
          _ajaxCities = _extractCityList(response.data);
        }
      } catch (_) {}

      // 2. Fallback to /api/admin/administrators/meta/cities?state_id=... if primary returned empty
      if (_ajaxCities.isEmpty) {
        try {
          final response = await _dioClient.get(
            ApiConfig.masterCities,
            queryParameters: {'state_id': cleanId},
          );
          if (response.statusCode == 200 && response.data != null) {
            _ajaxCities = _extractCityList(response.data);
          }
        } catch (_) {}
      }

      // 3. Fallback to cached meta cities filtered by state_id if available
      if (_ajaxCities.isEmpty && _metaCities.isNotEmpty) {
        _ajaxCities =
            _metaCities.where((c) => (c['state_id'] ?? '') == cleanId).toList();
      }
    } finally {
      _isLoadingCities = false;
      notifyListeners();
    }
    return _ajaxCities;
  }

  dynamic _decodeIfJsonString(dynamic raw) {
    if (raw is String) {
      final trimmed = raw.trim();
      if (trimmed.startsWith('{') || trimmed.startsWith('[')) {
        try {
          return jsonDecode(trimmed);
        } catch (_) {}
      }
    }
    return raw;
  }

  List<Map<String, String>> _extractCityList(dynamic rawData) {
    final body = _decodeIfJsonString(rawData);
    final rawList = body is List
        ? body
        : (body is Map
            ? (body['data'] ??
                body['cities'] ??
                body['results'] ??
                body['items'] ??
                const [])
            : const []);
    if (rawList is List) {
      return _parseIdNameList(
        rawList,
        nameKeys: const ['city_name', 'name', 'title', 'text', 'label'],
        idKeys: const ['id', 'city_id'],
        extraKey: 'state_id',
      );
    }
    return [];
  }

  void clearAjaxCities() {
    if (_ajaxCities.isEmpty && !_isLoadingCities) return;
    _ajaxCities = [];
    _isLoadingCities = false;
    notifyListeners();
  }

  List<Map<String, String>> _parseIdNameList(
    List rawList, {
    required List<String> nameKeys,
    required List<String> idKeys,
    String? extraKey,
  }) {
    final parsed = <Map<String, String>>[];
    for (final item in rawList) {
      if (item is Map) {
        final map = Map<String, dynamic>.from(item);
        String id = '';
        for (final k in idKeys) {
          final v = map[k]?.toString().trim() ?? '';
          if (v.isNotEmpty) {
            id = v;
            break;
          }
        }
        String name = '';
        for (final k in nameKeys) {
          final v = map[k]?.toString().trim() ?? '';
          if (v.isNotEmpty) {
            name = v;
            break;
          }
        }
        if (name.isNotEmpty || id.isNotEmpty) {
          final entry = <String, String>{'id': id, 'name': name};
          if (extraKey != null) {
            entry[extraKey] = map[extraKey]?.toString().trim() ?? '';
          }
          parsed.add(entry);
        }
      } else if (item is String && item.trim().isNotEmpty) {
        parsed.add({'id': '', 'name': item.trim()});
      }
    }
    return parsed;
  }

  /// Fetch full timeline payload + events list from GET /leads/{id}/timeline
  Future<Map<String, dynamic>> fetchLeadTimelineRaw(String leadId) async {
    final cleanId = leadId.trim();
    if (cleanId.isEmpty) {
      return const {
        'raw': <String, dynamic>{},
        'events': <Map<String, dynamic>>[]
      };
    }
    final response =
        await _dioClient.get('${ApiConfig.crmLeads}/$cleanId/timeline');
    if (response.statusCode == 200 && response.data != null) {
      final body = response.data;
      dynamic rawList;
      Map<String, dynamic> rawMap = {};
      if (body is List) {
        rawList = body;
      } else if (body is Map) {
        rawMap = Map<String, dynamic>.from(body);
        final nested = rawMap['data'];
        if (nested is List) {
          rawList = nested;
        } else if (nested is Map) {
          final nestedMap = Map<String, dynamic>.from(nested);
          rawList = nestedMap['timeline'] ??
              nestedMap['logs'] ??
              nestedMap['history'] ??
              nestedMap['events'] ??
              nestedMap['activities'] ??
              nestedMap['data'];
        } else {
          rawList = rawMap['timeline'] ??
              rawMap['logs'] ??
              rawMap['history'] ??
              rawMap['events'] ??
              rawMap['activities'] ??
              rawMap['results'];
        }
      }
      final events = rawList is List
          ? rawList
              .whereType<Map>()
              .map((e) => Map<String, dynamic>.from(e))
              .toList()
          : <Map<String, dynamic>>[];
      return {'raw': rawMap, 'events': events};
    }
    return const {
      'raw': <String, dynamic>{},
      'events': <Map<String, dynamic>>[]
    };
  }

  /// Fetch lead timeline from GET /leads/{id}/timeline
  Future<List<Map<String, dynamic>>> fetchLeadTimeline(String leadId) async {
    final res = await fetchLeadTimelineRaw(leadId);
    final events = res['events'];
    if (events is List<Map<String, dynamic>>) {
      return events;
    }
    return const [];
  }

  /// Fetch lead documents from GET /api/admin/leads/{id}/documents
  Future<Map<String, dynamic>> fetchLeadDocuments(String leadId) async {
    final cleanId = leadId.trim().replaceFirst('#', '');
    if (cleanId.isEmpty) {
      return const {
        'lead': <String, dynamic>{},
        'documents': <Map<String, String>>[],
      };
    }

    final response = await _dioClient.get(ApiConfig.leadDocuments(cleanId));
    if (response.statusCode != 200 || response.data == null) {
      throw Exception('Failed to load lead documents (${response.statusCode})');
    }

    final decoded = _decodeIfJsonString(response.data);
    final docs = <Map<String, String>>[];
    Map<String, dynamic> leadMeta = {};

    String normalizeUrl(String raw) {
      final t = raw.trim();
      if (t.isEmpty || t.toLowerCase() == 'null') return '';
      if (t.startsWith('http://') || t.startsWith('https://')) return t;
      if (t.startsWith('/')) return 'https://awsdemo.co.in$t';
      return '${ApiConfig.siteUrl}/$t';
    }

    String beautifyDocKey(String rawKey) {
      return rawKey
          .replaceAll('_', ' ')
          .replaceAll('-', ' ')
          .split(' ')
          .where((p) => p.isNotEmpty)
          .map((p) =>
              '${p[0].toUpperCase()}${p.length > 1 ? p.substring(1) : ''}')
          .join(' ');
    }

    void addDocItem({
      String id = '',
      required String title,
      required String url,
      String date = '',
      String downloadUrl = '',
      String type = '',
    }) {
      final cleanUrl = normalizeUrl(url);
      final cleanDownload =
          downloadUrl.trim().isNotEmpty ? normalizeUrl(downloadUrl) : cleanUrl;
      if (cleanUrl.isEmpty && cleanDownload.isEmpty) return;
      final resolvedUrl = cleanUrl.isNotEmpty ? cleanUrl : cleanDownload;
      final cleanTitle = title.trim().isNotEmpty
          ? title.trim()
          : Uri.decodeComponent(resolvedUrl.split('/').last.split('?').first);
      docs.add({
        'id': id.trim(),
        'title': cleanTitle,
        'url': resolvedUrl,
        'download_url': cleanDownload.isNotEmpty ? cleanDownload : resolvedUrl,
        'created_at': date.trim(),
        'type': type.trim(),
      });
    }

    void parseDocEntry(dynamic entry, {String? fallbackTitle}) {
      if (entry is String) {
        addDocItem(title: fallbackTitle ?? '', url: entry);
        return;
      }
      if (entry is! Map) return;
      final map = Map<String, dynamic>.from(entry);
      final url = (map['url'] ??
              map['file_url'] ??
              map['document_url'] ??
              map['doc_url'] ??
              map['path'] ??
              map['file_path'] ??
              map['image_url'] ??
              map['src'] ??
              map['link'] ??
              '')
          .toString();
      final downloadUrl =
          (map['download_url'] ?? map['download'] ?? '').toString();
      final title = (map['title'] ??
              map['label'] ??
              map['document_name'] ??
              map['doc_name'] ??
              map['name'] ??
              map['doc_type'] ??
              map['type'] ??
              fallbackTitle ??
              '')
          .toString();
      final date = (map['created_at_formatted'] ??
              map['uploaded_at_formatted'] ??
              map['uploaded_at'] ??
              map['created_at'] ??
              map['updated_at'] ??
              map['date'] ??
              '')
          .toString();
      final type =
          (map['file_type'] ?? map['mime_type'] ?? map['ext'] ?? '').toString();
      final docId = (map['id'] ?? map['document_id'] ?? '').toString();
      addDocItem(
        id: docId,
        title: title,
        url: url,
        date: date,
        downloadUrl: downloadUrl,
        type: type,
      );
    }

    if (decoded is List) {
      for (final item in decoded) {
        parseDocEntry(item);
      }
    } else if (decoded is Map) {
      final root = Map<String, dynamic>.from(decoded);
      final dataNode = root['data'];
      final dataMap =
          dataNode is Map ? Map<String, dynamic>.from(dataNode) : null;

      final leadCandidate = root['lead'] ?? dataMap?['lead'];
      if (leadCandidate is Map) {
        leadMeta = Map<String, dynamic>.from(leadCandidate);
      } else if (dataMap != null &&
          (dataMap['lead_id'] != null ||
              dataMap['lead_uid'] != null ||
              dataMap['applicant_name'] != null ||
              dataMap['full_name'] != null)) {
        leadMeta = dataMap;
      } else {
        leadMeta = root;
      }

      final dynamic rawDocs = dataNode is List
          ? dataNode
          : (root['documents'] ??
              root['docs'] ??
              root['files'] ??
              root['attachments'] ??
              dataMap?['documents'] ??
              dataMap?['docs'] ??
              dataMap?['files'] ??
              dataMap?['attachments']);

      if (rawDocs is List) {
        for (final item in rawDocs) {
          parseDocEntry(item);
        }
      } else if (rawDocs is Map) {
        final docMap = Map<String, dynamic>.from(rawDocs);
        docMap.forEach((k, v) {
          parseDocEntry(v, fallbackTitle: beautifyDocKey(k));
        });
      }
    } else if (decoded is String && decoded.contains('<')) {
      // Fallback if web route returns rendered HTML modal markup
      final linkMatches = RegExp(
        r'''(?:href|src)=["']([^"']+(?:storage|uploads|loan_docs|documents|\.pdf|\.jpg|\.jpeg|\.png|\.webp)[^"']*)["']''',
        caseSensitive: false,
      ).allMatches(decoded);
      final seenUrls = <String>{};
      for (final m in linkMatches) {
        final rawUrl = (m.group(1) ?? '').trim();
        final fullUrl = normalizeUrl(rawUrl);
        if (fullUrl.isEmpty || seenUrls.contains(fullUrl)) continue;
        seenUrls.add(fullUrl);
        addDocItem(title: '', url: fullUrl);
      }
    }

    return {
      'lead': leadMeta,
      'documents': docs,
    };
  }

  /// Export RTO leads CSV via GET /api/admin/leads/export-rto
  Future<String?> exportRtoLeads({String? status}) async {
    final cleanStatus = status?.trim();
    final response = await _dioClient.get(
      ApiConfig.leadsExportRto,
      queryParameters: (cleanStatus != null && cleanStatus.isNotEmpty)
          ? {'status': cleanStatus}
          : null,
      options: Options(responseType: ResponseType.bytes),
    );

    if (response.statusCode != 200 || response.data == null) {
      throw Exception('Export failed (${response.statusCode})');
    }

    final bytes =
        response.data is List<int> ? response.data as List<int> : <int>[];
    final contentType =
        (response.headers.value('content-type') ?? '').toLowerCase();

    if (contentType.contains('json') ||
        (bytes.isNotEmpty && (bytes.first == 123 || bytes.first == 91))) {
      final text = utf8.decode(bytes, allowMalformed: true);
      final decoded = jsonDecode(text);
      if (decoded is Map) {
        final map = Map<String, dynamic>.from(decoded);
        final dataMap = map['data'] is Map
            ? Map<String, dynamic>.from(map['data'] as Map)
            : null;
        final rawUrl = (map['download_url'] ??
                map['export_url'] ??
                map['file_url'] ??
                map['url'] ??
                dataMap?['download_url'] ??
                dataMap?['export_url'] ??
                dataMap?['file_url'] ??
                dataMap?['url'] ??
                '')
            .toString()
            .trim();
        if (rawUrl.isNotEmpty) {
          if (rawUrl.startsWith('http://') || rawUrl.startsWith('https://')) {
            return rawUrl;
          }
          if (rawUrl.startsWith('/')) {
            return 'https://awsdemo.co.in$rawUrl';
          }
          return '${ApiConfig.siteUrl}/$rawUrl';
        }
        final msg = (map['message'] ?? 'Export failed').toString();
        throw Exception(msg);
      }
    }

    final ext = contentType.contains('csv') ? 'csv' : 'xlsx';
    final fileName =
        'leads_rto_export_${DateTime.now().millisecondsSinceEpoch}.$ext';
    final downloadsDir = Directory('/storage/emulated/0/Download');
    File outFile;
    try {
      if (await downloadsDir.exists()) {
        outFile = File('${downloadsDir.path}/$fileName');
        await outFile.writeAsBytes(bytes, flush: true);
        return 'file://${outFile.path}';
      }
    } catch (_) {}
    outFile = File('${Directory.systemTemp.path}/$fileName');
    await outFile.writeAsBytes(bytes, flush: true);
    return 'file://${outFile.path}';
  }

  Future<bool> assignLead({
    required String leadId,
    required String adminId,
    String? remark,
  }) async {
    final cleanLeadId = leadId.trim().replaceFirst('#', '');
    final cleanAdminId = adminId.trim();
    if (cleanLeadId.isEmpty || cleanAdminId.isEmpty) return false;

    final int? numericAdminId = int.tryParse(cleanAdminId);
    final dynamic adminPayloadVal = numericAdminId ?? cleanAdminId;

    // 1. Primary: POST /api/admin/leads/workflow/assign (supports role-aware routing)
    try {
      final res = await _dioClient.post(
        ApiConfig.leadWorkflowAssign,
        data: {
          'lead_id': int.tryParse(cleanLeadId) ?? cleanLeadId,
          'admin_id': adminPayloadVal,
          if (remark != null && remark.trim().isNotEmpty)
            'remark': remark.trim(),
        },
      );
      if (res.statusCode == 200 || res.statusCode == 201) {
        final body = res.data;
        if (body is Map && body['success'] == false) {
          throw Exception(
              body['message']?.toString() ?? 'Failed to assign lead');
        }
        await _refreshCurrentLeadsScope();
        return true;
      }
    } catch (e) {
      if (!_shouldFallbackToRest(e)) rethrow;
    }

    // 2. Fallback: POST /api/admin/leads/{id}/assign
    final res = await _dioClient.post(
      ApiConfig.leadAssign(cleanLeadId),
      data: {
        'assigned_id': adminPayloadVal,
        if (remark != null && remark.trim().isNotEmpty)
          'remark': remark.trim(),
      },
    );
    if (res.statusCode == 200 || res.statusCode == 201) {
      if (res.data is Map && res.data['success'] == false) {
        throw Exception(
            res.data['message']?.toString() ?? 'Failed to assign lead');
      }
      await _refreshCurrentLeadsScope();
      return true;
    }
    return false;
  }

  String _normalizeLeadStatusCode(String raw) {
    final upper = raw.trim().toUpperCase().replaceAll(' ', '_');
    switch (upper) {
      case 'NEW':
      case 'NEW_LEAD':
        return 'NEW_LEAD';
      case 'CONTACT_EST.':
      case 'CONTACT_EST':
      case 'CONTACT_ESTABLISHED':
        return 'CONTACT_ESTABLISHED';
      case 'FOLLOW_UP':
        return 'FOLLOW_UP';
      case 'PICK_UP':
      case 'PICKUP':
        return 'PICK_UP';
      case 'DOC_PENDING':
      case 'DOCUMENTS_PENDING':
        return 'DOC_PENDING';
      case 'DOC_RECEIVED':
      case 'DOCUMENTS_RECEIVED':
        return 'DOC_RECEIVED';
      case 'SENT_TO_BANK':
        return 'SENT_TO_BANK';
      case 'IN_BANK_LOGIN':
      case 'LOGIN':
      case 'UNDER_PROCESS':
        return 'UNDER_PROCESS';
      case 'APPROVED':
      case 'APPROVED_/_SANCTIONED':
      case 'APPROVED_SANCTIONED':
        return 'APPROVED';
      case 'REJECTED':
        return 'REJECTED';
      case 'DISBURSED':
        return 'DISBURSED';
      case 'RTO_PROCESS':
      case 'RTO_PROCESS_(RTO_PERSON)':
        return 'RTO_PROCESS';
      case 'RTO_DONE':
        return 'RTO_DONE';
      case 'PAYMENT_REQUESTED':
      case 'PAYMENT_CONFIRMATION':
        return 'PAYMENT_CONFIRMATION';
      case 'PAYMENT_IN_PROCESS':
        return 'PAYMENT_IN_PROCESS';
      case 'PAYMENT_DONE':
      case 'PAYMENT_DONE_(ACCOUNTS)':
        return 'PAYMENT_DONE';
      case 'VEHICLE_HANDOVER':
        return 'VEHICLE_HANDOVER';
      case 'PDD_PENDING':
        return 'PDD_PENDING';
      case 'PDD_SUBMITTED':
        return 'PDD_SUBMITTED';
      case 'CASE_COMPLETED':
      case 'COMPLETED':
        return 'COMPLETED';
      case 'CASE_CANCELLATION':
      case 'CASE_CANCELLED':
      case 'CANCELLED':
      case 'CANCEL':
        return 'CANCEL';
      default:
        return upper;
    }
  }

  /// Lookup Bank & Branch details from IFSC via Razorpay IFSC API (matching website)
  Future<Map<String, String>?> lookupIfsc(String ifsc) async {
    final cleanIfsc = ifsc.trim().toUpperCase();
    if (!RegExp(r'^[A-Z]{4}0[A-Z0-9]{6}$').hasMatch(cleanIfsc)) {
      return null;
    }

    Map<String, String>? parseIfscMap(dynamic raw) {
      final decoded = _decodeIfJsonString(raw);
      if (decoded is! Map) return null;
      final map = Map<String, dynamic>.from(decoded);
      final inner = map['data'] is Map
          ? Map<String, dynamic>.from(map['data'] as Map)
          : map;
      final bank = (inner['BANK'] ?? inner['bank'] ?? inner['bank_name'] ?? '')
          .toString()
          .trim();
      final branch =
          (inner['BRANCH'] ?? inner['branch'] ?? inner['branch_name'] ?? '')
              .toString()
              .trim();
      if (bank.isEmpty && branch.isEmpty) return null;
      return {
        'bank': bank,
        'branch': branch,
      };
    }

    try {
      final externalDio = Dio(
        BaseOptions(
          connectTimeout: const Duration(seconds: 8),
          receiveTimeout: const Duration(seconds: 8),
        ),
      );
      final res =
          await externalDio.get('https://ifsc.razorpay.com/$cleanIfsc');
      if (res.statusCode == 200 && res.data != null) {
        final parsed = parseIfscMap(res.data);
        if (parsed != null) return parsed;
      }
    } catch (_) {}

    // Fallback: website proxy endpoint (if Razorpay blocked/unreachable)
    try {
      final proxyRes = await _dioClient.post(
        '${ApiConfig.siteUrl}/forms/submit',
        data: {
          'action': 'fetch_ifsc',
          'ifsc': cleanIfsc,
        },
      );
      if (proxyRes.statusCode == 200 && proxyRes.data != null) {
        final body = _decodeIfJsonString(proxyRes.data);
        if (body is Map && body['success'] == true) {
          return parseIfscMap(body);
        }
      }
    } catch (_) {}

    return null;
  }

  /// Create a new loan lead via POST /api/admin/leads
  Future<CrmLeadModel?> createLead(
    Map<String, dynamic> fields, {
    List<Map<String, String>> documents = const [],
  }) async {
    dynamic payload = Map<String, dynamic>.from(fields);

    final validDocs = documents
        .where((d) =>
            (d['path'] ?? '').trim().isNotEmpty &&
            File(d['path']!.trim()).existsSync())
        .toList();

    if (validDocs.isNotEmpty) {
      final formMap = Map<String, dynamic>.from(fields);
      final files = <MultipartFile>[];
      final names = <String>[];
      for (final d in validDocs) {
        final path = d['path']!.trim();
        final name = (d['name'] ?? 'Document').trim();
        final fileName = path.split(Platform.pathSeparator).last;
        files.add(await MultipartFile.fromFile(path, filename: fileName));
        names.add(name.isNotEmpty ? name : 'Document');
      }
      formMap['doc_file[]'] = files;
      formMap['doc_name[]'] = names;
      payload = FormData.fromMap(formMap);
    }

    final res = await _dioClient.post(ApiConfig.crmLeads, data: payload);
    if (res.statusCode == 200 || res.statusCode == 201) {
      final body = res.data;
      if (body is Map && body['success'] == false) {
        throw Exception(
            body['message']?.toString() ?? 'Failed to create loan lead');
      }
      CrmLeadModel? created;
      if (body is Map && body['data'] is Map) {
        created = CrmLeadModel.fromJson(
            Map<String, dynamic>.from(body['data'] as Map));
      }
      await _refreshCurrentLeadsScope();
      return created;
    }
    throw Exception('Failed to create loan lead (${res.statusCode})');
  }

  /// Update an existing loan lead via PUT/POST /api/admin/leads/{id}
  Future<bool> updateLead(
    String id,
    Map<String, dynamic> fields, {
    List<Map<String, String>> documents = const [],
  }) async {
    final cleanId = id.trim().replaceFirst('#', '');
    if (cleanId.isEmpty) return false;

    final validDocs = documents
        .where((d) =>
            (d['path'] ?? '').trim().isNotEmpty &&
            File(d['path']!.trim()).existsSync())
        .toList();

    dynamic payload = Map<String, dynamic>.from(fields);
    Response res;
    if (validDocs.isNotEmpty) {
      final formMap = Map<String, dynamic>.from(fields);
      formMap['_method'] = 'PUT';
      final files = <MultipartFile>[];
      final names = <String>[];
      for (final d in validDocs) {
        final path = d['path']!.trim();
        final name = (d['name'] ?? 'Document').trim();
        final fileName = path.split(Platform.pathSeparator).last;
        files.add(await MultipartFile.fromFile(path, filename: fileName));
        names.add(name.isNotEmpty ? name : 'Document');
      }
      formMap['doc_file[]'] = files;
      formMap['doc_name[]'] = names;
      payload = FormData.fromMap(formMap);
      res = await _dioClient.post('${ApiConfig.crmLeads}/$cleanId',
          data: payload);
    } else {
      res = await _dioClient.put('${ApiConfig.crmLeads}/$cleanId',
          data: payload);
    }

    if (res.statusCode == 200 || res.statusCode == 201) {
      if (res.data is Map && res.data['success'] == false) {
        throw Exception(
            res.data['message']?.toString() ?? 'Failed to update lead');
      }
      await _refreshCurrentLeadsScope();
      return true;
    }
    return false;
  }

  /// Delete a loan lead via DELETE /api/admin/leads/{id}
  Future<bool> deleteLead(String id) async {
    final cleanId = id.trim().replaceFirst('#', '');
    if (cleanId.isEmpty) return false;
    final res = await _dioClient.delete('${ApiConfig.crmLeads}/$cleanId');
    if (res.statusCode == 200 || res.statusCode == 204) {
      if (res.data is Map && res.data['success'] == false) {
        throw Exception(
            res.data['message']?.toString() ?? 'Failed to delete lead');
      }
      _leads.removeWhere((l) => l.id == cleanId);
      _lastFetched = null;
      _lastFetchKey = '';
      notifyListeners();
      await fetchLeadsStats(type: _lastFetchType);
      return true;
    }
    return false;
  }

  /// Upload a single document to a lead via POST /api/admin/leads/{id}/documents
  Future<bool> uploadLeadDocument({
    required String leadId,
    required String documentName,
    required String filePath,
  }) async {
    final cleanId = leadId.trim().replaceFirst('#', '');
    final cleanPath = filePath.trim();
    if (cleanId.isEmpty || cleanPath.isEmpty || !File(cleanPath).existsSync()) {
      return false;
    }
    final fileName = cleanPath.split(Platform.pathSeparator).last;
    final formData = FormData.fromMap({
      'document_name':
          documentName.trim().isNotEmpty ? documentName.trim() : 'Document',
      'file': await MultipartFile.fromFile(cleanPath, filename: fileName),
    });
    final res = await _dioClient.post(
      ApiConfig.leadDocuments(cleanId),
      data: formData,
    );
    return res.statusCode == 200 || res.statusCode == 201;
  }

  /// Delete a lead document via DELETE /api/admin/leads/documents/{docId}
  Future<bool> deleteLeadDocument(String docId) async {
    final cleanDocId = docId.trim();
    if (cleanDocId.isEmpty) return false;
    final res = await _dioClient.delete(ApiConfig.leadDocumentDelete(cleanDocId));
    return res.statusCode == 200 || res.statusCode == 204;
  }

  /// Update contact enquiry status via POST /api/admin/leads/contact/{id}/status
  Future<bool> updateContactStatus(
    String id,
    String status, {
    String? remarks,
  }) async {
    final cleanId = id.trim();
    if (cleanId.isEmpty) return false;
    final res = await _dioClient.post(
      ApiConfig.leadContactStatus(cleanId),
      data: {
        'status': status.trim(),
        if (remarks != null && remarks.trim().isNotEmpty)
          'remarks': remarks.trim(),
      },
    );
    if (res.statusCode == 200 || res.statusCode == 201) {
      if (res.data is Map && res.data['success'] == false) {
        throw Exception(
            res.data['message']?.toString() ?? 'Failed to update status');
      }
      return true;
    }
    return false;
  }

  Future<bool> updateLeadStatus(
    String leadId,
    String newStatus,
    String remarks, {
    String? nextCallDate,
    String? bankName,
    String? branchName,
    String? disbursalAmount,
    String? utrNumber,
  }) async {
    final cleanId = leadId.trim().replaceFirst('#', '');
    final statusCode = _normalizeLeadStatusCode(newStatus);
    final remarkText =
        remarks.trim().isNotEmpty ? remarks.trim() : 'Status updated';

    final payload = <String, dynamic>{
      'lead_id': int.tryParse(cleanId) ?? cleanId,
      'status': statusCode,
      'remark': remarkText,
      if (nextCallDate != null && nextCallDate.trim().isNotEmpty)
        'next_call_date': nextCallDate.trim(),
      if (bankName != null && bankName.trim().isNotEmpty)
        'bank_name': bankName.trim(),
      if (branchName != null && branchName.trim().isNotEmpty)
        'branch_name': branchName.trim(),
      if (disbursalAmount != null && disbursalAmount.trim().isNotEmpty)
        'disbursal_loan_amount': disbursalAmount.trim(),
      if (utrNumber != null && utrNumber.trim().isNotEmpty)
        'utr_number': utrNumber.trim(),
    };

    try {
      final res = await _dioClient.post(
        ApiConfig.leadWorkflowSaveFollowup,
        data: payload,
      );
      if (res.statusCode == 200 || res.statusCode == 201) {
        if (res.data is Map && res.data['success'] == false) {
          throw Exception(
              res.data['message']?.toString() ?? 'Failed to update status');
        }
      } else {
        throw Exception('Failed to update status (${res.statusCode})');
      }
    } catch (e) {
      if (!_shouldFallbackToRest(e)) rethrow;
      final res = await _dioClient.post(
        ApiConfig.leadFollowup(cleanId),
        data: payload,
      );
      if (res.statusCode != 200 && res.statusCode != 201) {
        throw Exception('Failed to update status (${res.statusCode})');
      }
      if (res.data is Map && res.data['success'] == false) {
        throw Exception(
            res.data['message']?.toString() ?? 'Failed to update status');
      }
    }

    final index = _leads.indexWhere((l) => l.id == cleanId);
    if (index != -1) {
      _leads[index] = _leads[index].copyWith(
        status: newStatus,
        remarks: remarkText,
      );
      notifyListeners();
    }
    await _refreshCurrentLeadsScope();
    return true;
  }

  /// Fetch single lead details via GET /leads/{id}
  Future<Map<String, dynamic>?> fetchLeadDetail(String id) async {
    final cleanId = id.trim();
    if (cleanId.isEmpty) return null;
    try {
      final response = await _dioClient.get('${ApiConfig.crmLeads}/$cleanId');
      if (response.statusCode == 200 && response.data is Map) {
        final body = Map<String, dynamic>.from(response.data as Map);
        if (body['lead'] is Map) {
          return Map<String, dynamic>.from(body['lead'] as Map);
        }
        if (body['data'] is Map) {
          return Map<String, dynamic>.from(body['data'] as Map);
        }
        return body;
      }
    } catch (_) {}
    return null;
  }

  Future<void> makePhoneCall(String phoneNumber) async {
    final cleanPhone = phoneNumber.replaceAll(RegExp(r'[^0-9+]'), '');
    final uri = Uri.parse('tel:$cleanPhone');
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri);
    }
  }

  Future<void> openWhatsApp(String phoneNumber, String customerName) async {
    final cleanPhone = phoneNumber.replaceAll(RegExp(r'[^0-9]'), '');
    final text = Uri.encodeComponent(
        "Hello $customerName, I'm contacting you from Find My Carz regarding your loan application.");
    final uri = Uri.parse("https://wa.me/$cleanPhone?text=$text");
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }
}
