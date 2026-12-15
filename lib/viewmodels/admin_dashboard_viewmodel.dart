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
  String? _selectedDealerId;
  String? _selectedZsmId;
  String? _selectedRsmId;
  String? _selectedAsmId;
  String? _selectedAgentRole;
  String? _fromDate;
  String? _toDate;
  String? _selectedMonth;
  String? get selectedMonth => _selectedMonth;
  int? _selectedSmId;
  int? _selectedAgentId;
  bool _cachedHasFilterOptions = false;
  Map<String, String> _cachedLeadStatusOptions = const {};
  Map<String, String> _cachedPddDaysOptions = const {};
  Map<String, String> _cachedDealersOptions = const {};
  Map<String, String> _cachedZsmOptions = const {};
  Map<String, String> _cachedRsmOptions = const {};
  Map<String, String> _cachedAsmOptions = const {};
  Map<String, String> _cachedSmOptions = const {};
  Map<String, String> _cachedAgentsOptions = const {};
  Map<String, String> _cachedAgentRoleOptions = const {};

  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  AdminDashboardModel get data => _data;
  String? get selectedLeadStatus => _selectedLeadStatus;
  String? get selectedPddDays => _selectedPddDays;
  bool get hasFilterOptions =>
      _data.hasFilterOptions || _cachedHasFilterOptions;
  Map<String, String> get leadStatusOptions =>
      _data.hasFilterOptions ? _data.leadStatusOptions : _cachedLeadStatusOptions;
  Map<String, String> get pddDaysOptions =>
      _data.hasFilterOptions ? _data.pddDaysOptions : _cachedPddDaysOptions;
  Map<String, String> get dealersOptions =>
      _data.hasFilterOptions ? _data.dealersOptions : _cachedDealersOptions;
  Map<String, String> get zsmOptions =>
      _data.hasFilterOptions ? _data.zsmOptions : _cachedZsmOptions;
  Map<String, String> get rsmOptions =>
      _data.hasFilterOptions ? _data.rsmOptions : _cachedRsmOptions;
  Map<String, String> get asmOptions =>
      _data.hasFilterOptions ? _data.asmOptions : _cachedAsmOptions;
  Map<String, String> get smOptions =>
      _data.hasFilterOptions ? _data.smOptions : _cachedSmOptions;
  Map<String, String> get agentsOptions =>
      _data.hasFilterOptions ? _data.agentsOptions : _cachedAgentsOptions;
  Map<String, String> get agentRoleOptions =>
      _data.hasFilterOptions ? _data.agentRoleOptions : _cachedAgentRoleOptions;

  void resetForNewSession() {
    _data = AdminDashboardModel();
    _errorMessage = null;
    _selectedLeadStatus = null;
    _selectedPddDays = null;
    _selectedDealerId = null;
    _selectedZsmId = null;
    _selectedRsmId = null;
    _selectedAsmId = null;
    _selectedAgentRole = null;
    _fromDate = null;
    _toDate = null;
    _selectedMonth = null;
    _selectedSmId = null;
    _selectedAgentId = null;
    _cachedHasFilterOptions = false;
    _cachedLeadStatusOptions = const {};
    _cachedPddDaysOptions = const {};
    _cachedDealersOptions = const {};
    _cachedZsmOptions = const {};
    _cachedRsmOptions = const {};
    _cachedAsmOptions = const {};
    _cachedSmOptions = const {};
    _cachedAgentsOptions = const {};
    _cachedAgentRoleOptions = const {};
  }

  String? _selectedDepartment;

  Future<void> fetchDashboardStats({
    String? leadStatus,
    String? pddDays,
    String? fromDate,
    String? toDate,
    int? smId,
    int? agentId,
    String? department,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    if (leadStatus != null) _selectedLeadStatus = leadStatus;
    if (pddDays != null) _selectedPddDays = pddDays;
    if (fromDate != null) _fromDate = fromDate;
    if (toDate != null) _toDate = toDate;
    if (smId != null) _selectedSmId = smId;
    if (agentId != null) _selectedAgentId = agentId;
    if (department != null) {
      _selectedDepartment = department.isEmpty ? null : department;
    }
    notifyListeners();

    try {
      final queryParams = <String, dynamic>{};
      if (_selectedDepartment != null && _selectedDepartment!.isNotEmpty) {
        queryParams['department'] = _selectedDepartment;
      }
      if (_selectedLeadStatus != null && _selectedLeadStatus!.isNotEmpty) {
        queryParams['lead_status'] = _selectedLeadStatus;
      }
      if (_selectedPddDays != null && _selectedPddDays!.isNotEmpty) {
        queryParams['pdd_days'] = _selectedPddDays;
      }
      if (_selectedDealerId != null && _selectedDealerId!.isNotEmpty) {
        queryParams['dealer_id'] = _selectedDealerId;
      }
      if (_selectedZsmId != null && _selectedZsmId!.isNotEmpty) {
        queryParams['zsm_id'] = _selectedZsmId;
      }
      if (_selectedRsmId != null && _selectedRsmId!.isNotEmpty) {
        queryParams['rsm_id'] = _selectedRsmId;
      }
      if (_selectedAsmId != null && _selectedAsmId!.isNotEmpty) {
        queryParams['asm_id'] = _selectedAsmId;
      }
      if (_selectedAgentRole != null && _selectedAgentRole!.isNotEmpty) {
        queryParams['agent_role'] = _selectedAgentRole;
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
        if (_data.hasFilterOptions) {
          _cachedHasFilterOptions = true;
          _cachedLeadStatusOptions = _data.leadStatusOptions;
          _cachedPddDaysOptions = _data.pddDaysOptions;
          _cachedDealersOptions = _data.dealersOptions;
          _cachedZsmOptions = _data.zsmOptions;
          _cachedRsmOptions = _data.rsmOptions;
          _cachedAsmOptions = _data.asmOptions;
          _cachedSmOptions = _data.smOptions;
          _cachedAgentsOptions = _data.agentsOptions;
          _cachedAgentRoleOptions = _data.agentRoleOptions;
        }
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
    String? dealerId,
    String? zsmId,
    String? rsmId,
    String? asmId,
    String? smId,
    String? agentId,
    String? agentRole,
    String? fromDate,
    String? toDate,
  }) async {
    _selectedLeadStatus =
        (leadStatus == null || leadStatus.isEmpty) ? null : leadStatus;
    _selectedPddDays =
        (pddDays == null || pddDays.isEmpty) ? null : pddDays;
    _selectedDealerId =
        (dealerId == null || dealerId.isEmpty) ? null : dealerId;
    _selectedZsmId = (zsmId == null || zsmId.isEmpty) ? null : zsmId;
    _selectedRsmId = (rsmId == null || rsmId.isEmpty) ? null : rsmId;
    _selectedAsmId = (asmId == null || asmId.isEmpty) ? null : asmId;
    _selectedSmId = (smId != null && smId.isNotEmpty) ? int.tryParse(smId) : null;
    _selectedAgentId =
        (agentId != null && agentId.isNotEmpty) ? int.tryParse(agentId) : null;
    _selectedAgentRole =
        (agentRole == null || agentRole.isEmpty) ? null : agentRole;
    _fromDate = (fromDate == null || fromDate.isEmpty) ? null : fromDate;
    _toDate = (toDate == null || toDate.isEmpty) ? null : toDate;
    await fetchDashboardStats();
  }

  Future<void> resetFilters() async {
    _selectedLeadStatus = null;
    _selectedPddDays = null;
    _selectedDealerId = null;
    _selectedZsmId = null;
    _selectedRsmId = null;
    _selectedAsmId = null;
    _selectedSmId = null;
    _selectedAgentId = null;
    _selectedAgentRole = null;
    _fromDate = null;
    _toDate = null;
    await fetchDashboardStats();
  }
}
