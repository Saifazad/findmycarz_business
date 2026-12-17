import 'package:flutter/material.dart';
import '../core/constants/api_config.dart';
import '../core/network/dio_client.dart';
import '../models/payout_model.dart';

class PayoutViewModel extends ChangeNotifier {
  final DioClient _dioClient = DioClient();

  bool _isLoading = false;
  bool _optionsLoaded = false;
  String? _errorMessage;
  PayoutSummaryModel _summary = PayoutSummaryModel();

  String _searchQuery = "";
  String _selectedLoanType = "All Loan Types";
  String _selectedBank = "All Banks";

  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  PayoutSummaryModel get summary => _summary;
  String get searchQuery => _searchQuery;
  String get selectedLoanType => _selectedLoanType;
  String get selectedBank => _selectedBank;

  final List<String> loanTypes = [
    "All Loan Types",
    "Used Car Loan",
    "New Car Loan",
    "BT & Top-Up Loan",
    "Car Loan Refinance"
  ];

  final List<String> banks = [
    "All Banks",
    "HDFC Bank",
    "ICICI Bank",
    "SBI",
    "Axis Bank",
    "Kotak Mahindra",
    "IDFC First"
  ];

  final Map<String, String> _loanTypeCodeMap = {};
  final Map<String, int> _bankIdMap = {};
  List<Map<String, dynamic>> _categoryOptions = [];
  List<Map<String, dynamic>> _bankOptions = [];
  List<Map<String, dynamic>> _dealerOptions = [];

  List<Map<String, dynamic>> get categoryOptions => _categoryOptions;
  List<Map<String, dynamic>> get bankOptions => _bankOptions;
  List<Map<String, dynamic>> get dealerOptions => _dealerOptions;

  Future<void> fetchOptions({bool force = false}) async {
    if (_optionsLoaded && !force) return;
    try {
      final response = await _dioClient.get(ApiConfig.payoutOptions);
      if (response.statusCode == 200 && response.data is Map) {
        final root = Map<String, dynamic>.from(response.data as Map);
        final data = root['data'] is Map
            ? Map<String, dynamic>.from(root['data'] as Map)
            : root;

        final rawCategories = data['categories'];
        if (rawCategories is List && rawCategories.isNotEmpty) {
          _categoryOptions = rawCategories
              .whereType<Map>()
              .map((e) => Map<String, dynamic>.from(e))
              .toList();
          final dynamicLoanTypes = <String>["All Loan Types"];
          _loanTypeCodeMap.clear();
          for (final cat in _categoryOptions) {
            final name = (cat['name'] ?? '').toString().trim();
            final code = (cat['code'] ?? cat['id'] ?? '').toString().trim();
            if (name.isNotEmpty) {
              dynamicLoanTypes.add(name);
              if (code.isNotEmpty) _loanTypeCodeMap[name] = code;
            }
          }
          if (dynamicLoanTypes.length > 1) {
            loanTypes
              ..clear()
              ..addAll(dynamicLoanTypes);
            if (!loanTypes.contains(_selectedLoanType)) {
              _selectedLoanType = "All Loan Types";
            }
          }
        }

        final rawBanks = data['banks'];
        if (rawBanks is List && rawBanks.isNotEmpty) {
          _bankOptions = rawBanks
              .whereType<Map>()
              .map((e) => Map<String, dynamic>.from(e))
              .toList();
          final dynamicBanks = <String>["All Banks"];
          _bankIdMap.clear();
          for (final bank in _bankOptions) {
            final name = (bank['name'] ?? '').toString().trim();
            final id = int.tryParse((bank['id'] ?? '').toString());
            if (name.isNotEmpty) {
              dynamicBanks.add(name);
              if (id != null && id > 0) _bankIdMap[name] = id;
            }
          }
          if (dynamicBanks.length > 1) {
            banks
              ..clear()
              ..addAll(dynamicBanks);
            if (!banks.contains(_selectedBank)) {
              _selectedBank = "All Banks";
            }
          }
        }

        final rawDealers = data['dealers'];
        if (rawDealers is List) {
          _dealerOptions = rawDealers
              .whereType<Map>()
              .map((e) => Map<String, dynamic>.from(e))
              .toList();
        }
        _optionsLoaded = true;
        notifyListeners();
      }
    } catch (e) {
      debugPrint("Payout options load error: $e");
    }
  }

  Future<void> fetchPayouts() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    if (!_optionsLoaded) {
      await fetchOptions();
    }

    try {
      final selectedBankId = _bankIdMap[_selectedBank];
      final selectedLoanCode =
          _loanTypeCodeMap[_selectedLoanType] ?? _selectedLoanType;
      final response = await _dioClient.get(
        ApiConfig.outwardPayouts,
        queryParameters: {
          if (_searchQuery.trim().isNotEmpty) 'search': _searchQuery.trim(),
          if (_selectedLoanType != "All Loan Types")
            'loan_type': selectedLoanCode,
          if (_selectedBank != "All Banks") ...{
            'bank': _selectedBank,
            if (selectedBankId != null) 'bank_id': selectedBankId,
          },
        },
      );

      if (response.statusCode == 200 && response.data != null) {
        _summary = PayoutSummaryModel.fromJson(response.data);
      }
    } catch (e) {
      _summary = PayoutSummaryModel(
        disbursedLeads: 0,
        disbursedVolume: 0.0,
        totalOutwardPayout: 0.0,
        avgPayoutRate: 0.0,
        items: [],
      );
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<Map<String, dynamic>> fetchPayoutStats() async {
    final res = await _dioClient.get(ApiConfig.payoutStats);
    if (res.statusCode == 200 && res.data is Map) {
      final root = Map<String, dynamic>.from(res.data as Map);
      return root['data'] is Map
          ? Map<String, dynamic>.from(root['data'] as Map)
          : root;
    }
    return {};
  }

  Future<List<Map<String, dynamic>>> fetchPayoutRecords({
    String search = '',
    String status = '',
  }) async {
    final res = await _dioClient.get(
      ApiConfig.payoutRecords,
      queryParameters: {
        'per_page': 50,
        if (search.trim().isNotEmpty) 'search': search.trim(),
        if (status.trim().isNotEmpty && status != 'ALL') 'status': status.trim(),
      },
    );
    if (res.statusCode == 200 && res.data is Map) {
      final root = Map<String, dynamic>.from(res.data as Map);
      final dataNode = root['data'];
      if (dataNode is List) {
        return dataNode
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList();
      }
      if (dataNode is Map && dataNode['data'] is List) {
        return (dataNode['data'] as List)
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList();
      }
    }
    return [];
  }

  Future<bool> updateRecordStatus(int recordId, String status) async {
    final res = await _dioClient.post(
      "${ApiConfig.payoutRecords}/$recordId/status",
      data: {'status': status, 'payout_status': status},
    );
    return res.statusCode == 200 || res.statusCode == 201;
  }

  Future<Map<String, dynamic>?> calculatePayout({
    required dynamic categoryId,
    required double amount,
    required double roi,
    required int tenure,
    int? bankId,
    int? dealerId,
  }) async {
    final res = await _dioClient.post(
      ApiConfig.payoutCalculate,
      data: {
        'category_id': categoryId,
        'amount': amount,
        'roi': roi,
        'tenure': tenure,
        if (bankId != null) 'bank_id': bankId,
        if (dealerId != null) 'dealer_id': dealerId,
      },
    );
    if (res.statusCode == 200 && res.data is Map) {
      final root = Map<String, dynamic>.from(res.data as Map);
      return root['data'] is Map
          ? Map<String, dynamic>.from(root['data'] as Map)
          : root;
    }
    return null;
  }

  Future<List<Map<String, dynamic>>> fetchSlabs({String type = 'OUTWARD'}) async {
    final res = await _dioClient.get(
      ApiConfig.payoutSlabs,
      queryParameters: {'type': type},
    );
    if (res.statusCode == 200 && res.data is Map) {
      final root = Map<String, dynamic>.from(res.data as Map);
      final list = root['data'] is List
          ? root['data']
          : (root['slabs'] is List ? root['slabs'] : null);
      if (list is List) {
        return list
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList();
      }
    }
    return [];
  }

  Future<Map<String, dynamic>> fetchApprovals() async {
    final res = await _dioClient.get(ApiConfig.payoutApprovals);
    if (res.statusCode == 200 && res.data is Map) {
      return Map<String, dynamic>.from(res.data as Map);
    }
    return {};
  }

  Future<bool> processApproval({
    required int requestId,
    required String decision,
    required String approverRole,
    String? remarks,
  }) async {
    final res = await _dioClient.post(
      "${ApiConfig.payoutApprovals}/$requestId",
      data: {
        'decision': decision,
        'approver_role': approverRole,
        if (remarks != null && remarks.trim().isNotEmpty)
          'remarks': remarks.trim(),
      },
    );
    return res.statusCode == 200 || res.statusCode == 201;
  }

  Future<Map<String, dynamic>> fetchPddPending() async {
    final res = await _dioClient.get(ApiConfig.payoutPddPending);
    if (res.statusCode == 200 && res.data is Map) {
      return Map<String, dynamic>.from(res.data as Map);
    }
    return {};
  }

  Future<bool> updatePddStatus(int leadId, String pddStatus) async {
    final res = await _dioClient.post(
      "${ApiConfig.payoutPddPending}/$leadId",
      data: {'pdd_status': pddStatus},
    );
    return res.statusCode == 200 || res.statusCode == 201;
  }

  void setSearchQuery(String query) {
    _searchQuery = query;
    notifyListeners();
  }

  void setSelectedLoanType(String type) {
    _selectedLoanType = type;
    notifyListeners();
  }

  void setSelectedBank(String bank) {
    _selectedBank = bank;
    notifyListeners();
  }

  void resetFilters() {
    _searchQuery = "";
    _selectedLoanType = "All Loan Types";
    _selectedBank = "All Banks";
    fetchPayouts();
  }
}

