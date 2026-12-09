import 'package:flutter/material.dart';
import '../core/constants/api_config.dart';
import '../core/network/dio_client.dart';
import '../models/admin_dashboard_model.dart';

class AdminDashboardViewModel extends ChangeNotifier {
  final DioClient _dioClient = DioClient();

  bool _isLoading = false;
  String? _errorMessage;
  AdminDashboardModel _data = AdminDashboardModel();

  // Active Filters
  String? _selectedLeadStatus;
  String? _selectedPddDays;
  String? _fromDate;
  String? _toDate;
  String? _selectedMonth;
  int? _selectedSmId;
  int? _selectedAgentId;

  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  AdminDashboardModel get data => _data;
  String? get selectedLeadStatus => _selectedLeadStatus;
  String? get selectedPddDays => _selectedPddDays;

  Future<void> fetchDashboardStats({
    String? leadStatus,
    String? pddDays,
    String? fromDate,
    String? toDate,
    int? smId,
    int? agentId,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    if (leadStatus != null) _selectedLeadStatus = leadStatus;
    if (pddDays != null) _selectedPddDays = pddDays;
    if (fromDate != null) _fromDate = fromDate;
    if (toDate != null) _toDate = toDate;
    if (smId != null) _selectedSmId = smId;
    if (agentId != null) _selectedAgentId = agentId;
    notifyListeners();

    try {
      final queryParams = <String, dynamic>{};
      if (_selectedLeadStatus != null && _selectedLeadStatus!.isNotEmpty) {
        queryParams['lead_status'] = _selectedLeadStatus;
      }
      if (_selectedPddDays != null && _selectedPddDays!.isNotEmpty) {
        queryParams['pdd_days'] = _selectedPddDays;
      }
      if (_fromDate != null && _fromDate!.isNotEmpty) {
        queryParams['from_date'] = _fromDate;
      }
      if (_toDate != null && _toDate!.isNotEmpty) {
        queryParams['to_date'] = _toDate;
      }
      if (_selectedMonth != null && _selectedMonth!.isNotEmpty) {
        queryParams['loan_month'] = _selectedMonth;
      }
      if (_selectedSmId != null) queryParams['sm_id'] = _selectedSmId;
      if (_selectedAgentId != null) queryParams['agent_id'] = _selectedAgentId;

      final response = await _dioClient.get(
        ApiConfig.dashboard,
        queryParameters: queryParams.isNotEmpty ? queryParams : null,
      );

      if (response.statusCode == 200 && response.data != null) {
        _data = AdminDashboardModel.fromJson(response.data);
      }
    } catch (e) {
      _errorMessage = e.toString().replaceFirst("Exception: ", "");
      _data = AdminDashboardModel();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void setLeadStatusFilter(String? status) {
    _selectedLeadStatus = status == "All" ? null : status;
    fetchDashboardStats();
  }

  void setDateRangeFilter(String? fromDate, String? toDate) {
    _fromDate = fromDate;
    _toDate = toDate;
    fetchDashboardStats();
  }

  void setMonthFilter(String? monthKey) {
    final clean = monthKey?.trim();
    _selectedMonth = (clean == null || clean.isEmpty) ? null : clean;
    fetchDashboardStats();
  }

  Future<void> applyFilters({
    String? leadStatus,
    String? pddDays,
    String? fromDate,
    String? toDate,
  }) async {
    _selectedLeadStatus =
        (leadStatus == null || leadStatus.isEmpty) ? null : leadStatus;
    _selectedPddDays =
        (pddDays == null || pddDays.isEmpty) ? null : pddDays;
    _fromDate = (fromDate == null || fromDate.isEmpty) ? null : fromDate;
    _toDate = (toDate == null || toDate.isEmpty) ? null : toDate;
    await fetchDashboardStats();
  }

  Future<void> resetFilters() async {
    _selectedLeadStatus = null;
    _selectedPddDays = null;
    _fromDate = null;
    _toDate = null;
    await fetchDashboardStats();
  }
}
