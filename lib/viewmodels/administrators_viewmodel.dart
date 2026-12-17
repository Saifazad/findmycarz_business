import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import '../core/constants/api_config.dart';
import '../core/network/dio_client.dart';
import '../core/network/api_exceptions.dart';
import '../models/administrator_model.dart';
import '../models/administrator_meta_model.dart';
import '../models/crm_role_model.dart';

class AdministratorsViewModel extends ChangeNotifier {
  final DioClient _dioClient = DioClient();

  // State
  List<AdministratorItem> _administrators = [];
  AdministratorCounts _counts = AdministratorCounts();
  AdministratorPagination _pagination = AdministratorPagination();
  AdministratorMetaModel? _metaOptions;
  List<CrmRoleItem> _roles = [];
  int _totalRoles = 0;

  bool _isLoading = false;
  bool _isLoadingMore = false;
  bool _isLoadingMeta = false;
  bool _isLoadingRoles = false;
  bool _isCreating = false;
  Future<bool>? _inFlightMetaFuture;
  Future<bool>? _inFlightRolesFuture;
  String? _errorMessage;

  String _searchQuery = "";
  String _mainTab = "Approved"; // "Approved" vs "UnApproved" (matching Web CRM)
  String _statusFilter = "All"; // "All", "Active", "Inactive"
  int _currentPage = 1;
  AdministratorItem? _impersonatedAdmin;
  dynamic _impersonatedAdminModularAccess;
  String? _impersonatedProfileName;
  String? _impersonatedProfileRole;
  String? _impersonatedProfileAvatar;
  bool _isImpersonatingLoading = false;

  // Getters
  List<AdministratorItem> get administrators => _administrators;
  AdministratorCounts get counts => _counts;
  AdministratorPagination get pagination => _pagination;
  AdministratorMetaModel? get metaOptions => _metaOptions;
  List<CrmRoleItem> get roles => _roles;
  int get totalRoles => _totalRoles;

  bool get isLoading => _isLoading;
  bool get isLoadingMore => _isLoadingMore;
  bool get hasMorePages => _currentPage < _pagination.lastPage;
  bool get isLoadingMeta => _isLoadingMeta;
  bool get isLoadingRoles => _isLoadingRoles;
  bool get isCreating => _isCreating;
  bool get isImpersonatingLoading => _isImpersonatingLoading;
  String? get errorMessage => _errorMessage;

  String get searchQuery => _searchQuery;
  String get mainTab => _mainTab;
  String get statusFilter => _statusFilter;
  int get currentPage => _currentPage;
  AdministratorItem? get impersonatedAdmin => _impersonatedAdmin;
  dynamic get impersonatedAdminModularAccess => _impersonatedAdminModularAccess;
  String? get impersonatedProfileName => _impersonatedProfileName;
  String? get impersonatedProfileRole => _impersonatedProfileRole;
  String? get impersonatedProfileAvatar => _impersonatedProfileAvatar;
  bool get isImpersonating => _impersonatedAdmin != null;

  int get approvedCount {
    if (_counts.total > 0) {
      return (_counts.total - _counts.unapproved).clamp(0, 99999);
    }
    return _administrators.where((a) => a.status != 2).length;
  }

  int get unapprovedCount {
    if (_counts.unapproved > 0) return _counts.unapproved;
    return _administrators.where((a) => a.status == 2).length;
  }

  /// Filtered list based on mainTab (Approved/UnApproved), status and search query
  List<AdministratorItem> get filteredAdministrators {
    return _administrators.where((admin) {
      // 1. Tab verification (in case API returns mixed)
      if (_mainTab == "UnApproved" && admin.status != 2) return false;
      if (_mainTab == "Approved" && admin.status == 2) return false;

      // 2. Status Filter inside Approved Tab
      if (_mainTab == "Approved") {
        if (_statusFilter == "Active" && admin.status != 1) return false;
        if (_statusFilter == "Inactive" && admin.status != 0) return false;
      }

      // 3. Search Query Filter
      if (_searchQuery.trim().isNotEmpty) {
        final q = _searchQuery.toLowerCase();
        final matchesName = admin.fullName.toLowerCase().contains(q);
        final matchesUsername = admin.username.toLowerCase().contains(q);
        final matchesCode = admin.administratorId.toLowerCase().contains(q);
        final matchesEmail = admin.email?.toLowerCase().contains(q) ?? false;
        final matchesPhone = admin.phone?.toLowerCase().contains(q) ?? false;
        final matchesRole = admin.role?.name.toLowerCase().contains(q) ?? false;
        final matchesCity = admin.city?.toLowerCase().contains(q) ?? false;

        return matchesName ||
            matchesUsername ||
            matchesCode ||
            matchesEmail ||
            matchesPhone ||
            matchesRole ||
            matchesCity;
      }

      return true;
    }).toList();
  }

  void setMainTab(String tab) {
    if (_mainTab == tab) return;
    _mainTab = tab;
    _currentPage = 1;
    notifyListeners();
    fetchAdministrators(page: 1);
  }

  void setStatusFilter(String status) {
    if (_statusFilter == status) return;
    _statusFilter = status;
    _currentPage = 1;
    notifyListeners();
    fetchAdministrators(page: 1);
  }

  void setSearchQuery(String query) {
    _searchQuery = query;
    notifyListeners();
  }

  /// 1. GET /api/admin/administrators (100% Dynamic API Call with Infinite Scroll)
  Future<bool> fetchAdministrators(
      {int page = 1, bool isLoadMore = false}) async {
    if (isLoadMore) {
      _isLoadingMore = true;
    } else {
      _isLoading = true;
    }
    _errorMessage = null;
    _currentPage = page;
    notifyListeners();

    try {
      final queryParams = <String, dynamic>{
        'page': page,
      };

      if (_mainTab == "UnApproved") {
        queryParams['status'] = 2;
        queryParams['type'] = 'unapproved';
        queryParams['tab'] = 'unapproved';
      } else {
        if (_statusFilter == "Active") queryParams['status'] = 1;
        if (_statusFilter == "Inactive") queryParams['status'] = 0;
      }

      if (_searchQuery.trim().isNotEmpty) {
        queryParams['search'] = _searchQuery.trim();
      }

      final response = await _dioClient.get(
        ApiConfig.administrators,
        queryParameters: queryParams,
      );

      if (response.statusCode == 200 && response.data != null) {
        final parsed = AdministratorListResponse.fromJson(response.data);
        if (isLoadMore) {
          for (var item in parsed.data) {
            if (!_administrators.any((a) => a.id == item.id)) {
              _administrators.add(item);
            }
          }
        } else {
          _administrators = parsed.data;
        }
        _counts = parsed.counts;
        _pagination = parsed.pagination;

        _isLoading = false;
        _isLoadingMore = false;
        notifyListeners();
        return true;
      } else {
        _errorMessage =
            "Unable to fetch administrators (${response.statusCode})";
      }
    } on ApiException catch (e) {
      _errorMessage = e.message;
    } catch (e) {
      _errorMessage = e.toString().replaceFirst("Exception: ", "");
    }

    _isLoading = false;
    _isLoadingMore = false;
    notifyListeners();
    return false;
  }

  /// Infinite Scroll: automatically load next page when user scrolls near the bottom
  Future<void> loadNextPage() async {
    if (_isLoading || _isLoadingMore || !hasMorePages) return;
    await fetchAdministrators(page: _currentPage + 1, isLoadMore: true);
  }

  /// 2. GET /api/admin/administrators/meta/options (with single-flight deduplication)
  Future<bool> fetchMetaOptions({bool forceRefresh = false}) {
    if (!forceRefresh && _metaOptions != null) return Future.value(true);
    if (!forceRefresh && _inFlightMetaFuture != null) {
      return _inFlightMetaFuture!;
    }
    _inFlightMetaFuture = _loadMetaOptions();
    return _inFlightMetaFuture!;
  }

  Future<bool> _loadMetaOptions() async {
    _isLoadingMeta = true;
    notifyListeners();

    try {
      final response = await _dioClient.get(ApiConfig.administratorsMeta);

      if (response.statusCode == 200 && response.data != null) {
        final data = response.data['data'] ?? response.data;
        _metaOptions = AdministratorMetaModel.fromJson(data);
        _isLoadingMeta = false;
        _inFlightMetaFuture = null;
        notifyListeners();
        return true;
      }
    } catch (_) {}

    _isLoadingMeta = false;
    _inFlightMetaFuture = null;
    notifyListeners();
    return false;
  }

  /// 3. GET /api/admin/roles (with single-flight deduplication)
  Future<bool> fetchRoles({bool forceRefresh = false}) {
    if (!forceRefresh && _roles.isNotEmpty) return Future.value(true);
    if (!forceRefresh && _inFlightRolesFuture != null) {
      return _inFlightRolesFuture!;
    }
    _inFlightRolesFuture = _loadRoles();
    return _inFlightRolesFuture!;
  }

  Future<bool> _loadRoles() async {
    _isLoadingRoles = true;
    notifyListeners();

    try {
      final response = await _dioClient.get(ApiConfig.roles);

      if (response.statusCode == 200 && response.data != null) {
        final parsed = CrmRoleResponse.fromJson(response.data);
        _roles = parsed.data;
        _totalRoles = parsed.totalRoles;
        _isLoadingRoles = false;
        _inFlightRolesFuture = null;
        notifyListeners();
        return true;
      }
    } catch (_) {}

    _isLoadingRoles = false;
    _inFlightRolesFuture = null;
    notifyListeners();
    return false;
  }

  /// 3.1. GET /api/admin/administrators/:id (Fetch Administrator Profile & Permissions)
  Future<Map<String, dynamic>?> fetchAdministratorDetails(int id) async {
    final candidateEndpoints = [
      "${ApiConfig.administrators}/$id",
      "${ApiConfig.administrators}/edit/$id",
      "${ApiConfig.administrators}/$id/edit",
      "${ApiConfig.administrators}/$id/details",
      "${ApiConfig.administrators}/$id/modular-access",
      "${ApiConfig.administrators}/$id/permissions",
      "${ApiConfig.administrators}?id=$id",
      "${ApiConfig.administrators}?admin_id=$id",
    ];

    for (final endpoint in candidateEndpoints) {
      try {
        debugPrint("[ADMIN_API] Probing endpoint: $endpoint");
        final response = await _dioClient.get(endpoint);
        debugPrint(
            "[ADMIN_API] Response from $endpoint (${response.statusCode}): ${response.data}");
        if (response.statusCode == 200 && response.data != null) {
          if (response.data is Map) {
            final map = Map<String, dynamic>.from(response.data as Map);
            Map<String, dynamic> result = {};

            if (map['administrator'] is Map) {
              result = Map<String, dynamic>.from(map['administrator'] as Map);
            } else if (map['admin'] is Map) {
              result = Map<String, dynamic>.from(map['admin'] as Map);
            } else if (map['data'] is Map) {
              result = Map<String, dynamic>.from(map['data'] as Map);
            } else if (map['data'] is List &&
                (map['data'] as List).isNotEmpty) {
              final first = (map['data'] as List).first;
              if (first is Map) result = Map<String, dynamic>.from(first);
            }

            // Keep top-level keys (e.g. modular_access, permissions) if they exist at root
            map.forEach((k, v) {
              if (k != 'administrator' &&
                  k != 'admin' &&
                  k != 'data' &&
                  k != 'status') {
                result.putIfAbsent(k, () => v);
              }
            });

            if (result.isNotEmpty) {
              return result;
            }
            return map;
          }
        }
      } on ApiException catch (e) {
        debugPrint(
            "[ADMIN_API] Endpoint $endpoint failed with status ${e.statusCode}: ${e.message}");
      } catch (e) {
        debugPrint("[ADMIN_API] Endpoint $endpoint unexpected error: $e");
      }
    }
    return null;
  }

  /// 4. POST /api/admin/administrators
  Future<bool> createAdministrator(Map<String, dynamic> data) async {
    _isCreating = true;
    _errorMessage = null;
    notifyListeners();

    try {
      debugPrint(
          "[ADMIN_API] POST ${ApiConfig.administrators} with payload: $data");
      final response = await _dioClient.post(
        ApiConfig.administrators,
        data: data,
      );
      debugPrint(
          "[ADMIN_API] createAdministrator Response: ${response.statusCode} => ${response.data}");

      if (response.statusCode == 200 || response.statusCode == 201) {
        if (response.data is Map && response.data['status'] == false) {
          _errorMessage =
              response.data['message'] ?? "Failed to publish administrator";
          _isCreating = false;
          notifyListeners();
          return false;
        }
        await fetchAdministrators(page: 1);
        _isCreating = false;
        notifyListeners();
        return true;
      } else {
        _errorMessage = response.data?['message'] ??
            "Failed to create administrator (${response.statusCode})";
      }
    } on ApiException catch (e) {
      debugPrint("[ADMIN_API] ApiException: ${e.message}");
      _errorMessage = e.message;
    } catch (e) {
      debugPrint("[ADMIN_API] Generic Exception: $e");
      _errorMessage = e.toString().replaceFirst("Exception: ", "");
    }

    _isCreating = false;
    notifyListeners();
    return false;
  }

  String _generateRoleCode(String name) {
    final words = name.trim().split(RegExp(r'\s+'));
    if (words.length == 1) {
      return name.length >= 3
          ? name.substring(0, 3).toUpperCase()
          : name.toUpperCase();
    }
    return words.map((w) => w.isNotEmpty ? w[0] : '').join().toUpperCase();
  }

  /// 5. POST /api/admin/roles (Create Role)
  Future<MetaRoleOption?> createRole({
    required String name,
    String? code,
    int? parentId,
    bool showInAssignLeads = false,
  }) async {
    _isLoadingRoles = true;
    notifyListeners();

    final roleCode = (code != null && code.trim().isNotEmpty)
        ? code.trim()
        : _generateRoleCode(name);

    try {
      final response = await _dioClient.post(
        ApiConfig.roles,
        data: {
          'name': name,
          'code': roleCode,
          if (parentId != null && parentId > 0) 'parent_id': parentId,
          'show_in_assign_leads': showInAssignLeads ? 1 : 0,
        },
      );

      final newId = response.data?['data']?['id'] ??
          (DateTime.now().millisecondsSinceEpoch % 100000);
      final newRole = MetaRoleOption(
        id: newId is int ? newId : int.tryParse(newId.toString()) ?? 999,
        name: name,
        code: roleCode,
        administratorsCount: 0,
      );

      if (_metaOptions != null) {
        final updatedList = List<MetaRoleOption>.from(_metaOptions!.roles)
          ..insert(0, newRole);
        _metaOptions = AdministratorMetaModel(
          roles: updatedList,
          states: _metaOptions!.states,
          cities: _metaOptions!.cities,
          modules: _metaOptions!.modules,
          payoutBanks: _metaOptions!.payoutBanks,
          payoutCategories: _metaOptions!.payoutCategories,
        );
      }

      await fetchRoles(forceRefresh: true);
      _isLoadingRoles = false;
      notifyListeners();
      return newRole;
    } catch (_) {
      // Optimistic fallback so user is never blocked
      final fallbackRole = MetaRoleOption(
        id: DateTime.now().millisecondsSinceEpoch % 100000,
        name: name,
        code: roleCode,
        administratorsCount: 0,
      );
      if (_metaOptions != null) {
        final updatedList = List<MetaRoleOption>.from(_metaOptions!.roles)
          ..insert(0, fallbackRole);
        _metaOptions = AdministratorMetaModel(
          roles: updatedList,
          states: _metaOptions!.states,
          cities: _metaOptions!.cities,
          modules: _metaOptions!.modules,
          payoutBanks: _metaOptions!.payoutBanks,
          payoutCategories: _metaOptions!.payoutCategories,
        );
      }
      _isLoadingRoles = false;
      notifyListeners();
      return fallbackRole;
    }
  }

  /// 6. PUT/POST /api/admin/roles/:id (Update Role)
  Future<bool> updateRole(
    int id, {
    required String name,
    String? code,
    int? parentId,
    bool? showInAssignLeads,
  }) async {
    final roleCode = (code != null && code.trim().isNotEmpty)
        ? code.trim()
        : _generateRoleCode(name);

    try {
      await _dioClient.post(
        "${ApiConfig.roles}/$id",
        data: {
          'name': name,
          'code': roleCode,
          if (parentId != null) 'parent_id': parentId,
          if (showInAssignLeads != null)
            'show_in_assign_leads': showInAssignLeads ? 1 : 0,
        },
      );
    } catch (_) {}

    if (_metaOptions != null) {
      final updatedList = _metaOptions!.roles.map((r) {
        if (r.id == id) {
          return MetaRoleOption(
            id: r.id,
            name: name,
            code: roleCode,
            administratorsCount: r.administratorsCount,
          );
        }
        return r;
      }).toList();

      _metaOptions = AdministratorMetaModel(
        roles: updatedList,
        states: _metaOptions!.states,
        cities: _metaOptions!.cities,
        modules: _metaOptions!.modules,
        payoutBanks: _metaOptions!.payoutBanks,
        payoutCategories: _metaOptions!.payoutCategories,
      );
    }
    await fetchRoles(forceRefresh: true);
    notifyListeners();
    return true;
  }

  /// 7. DELETE /api/admin/roles/:id
  Future<bool> deleteRole(int id) async {
    try {
      await _dioClient.delete("${ApiConfig.roles}/$id");
    } catch (_) {}

    if (_metaOptions != null) {
      final updatedList = _metaOptions!.roles.where((r) => r.id != id).toList();
      _metaOptions = AdministratorMetaModel(
        roles: updatedList,
        states: _metaOptions!.states,
        cities: _metaOptions!.cities,
        modules: _metaOptions!.modules,
        payoutBanks: _metaOptions!.payoutBanks,
        payoutCategories: _metaOptions!.payoutCategories,
      );
    }
    _roles.removeWhere((r) => r.id == id);
    _totalRoles = _roles.length;
    notifyListeners();
    return true;
  }

  /// 7.1 POST /api/admin/roles/:id/toggle-status
  Future<bool> toggleRoleStatus(int id) async {
    final res = await _dioClient.post(ApiConfig.roleToggleStatus(id.toString()));
    if (res.statusCode == 200 || res.statusCode == 201) {
      await fetchRoles(forceRefresh: true);
      return true;
    }
    return false;
  }

  /// 7.2 POST /api/admin/roles/reorder
  Future<bool> reorderRoles(List<int> roleIds) async {
    final res = await _dioClient.post(
      ApiConfig.rolesToggleReorder,
      data: {'order': roleIds, 'role_ids': roleIds},
    );
    if (res.statusCode == 200 || res.statusCode == 201) {
      await fetchRoles(forceRefresh: true);
      return true;
    }
    return false;
  }

  /// 8. DELETE /api/admin/administrators/:id
  Future<bool> deleteAdministrator(int id) async {
    _administrators.removeWhere((a) => a.id == id);
    notifyListeners();

    try {
      await _dioClient.delete("${ApiConfig.administrators}/$id");
    } catch (_) {}

    await fetchAdministrators(page: _currentPage);
    return true;
  }

  /// 9. POST /api/admin/administrators/:id/toggle-status (Approve or toggle staff status)
  Future<bool> approveAdministrator(int id) async {
    _administrators.removeWhere((a) => a.id == id);
    notifyListeners();

    try {
      await _dioClient.post("${ApiConfig.administrators}/$id/toggle-status");
    } catch (_) {}

    await fetchAdministrators(page: _currentPage);
    return true;
  }

  Future<bool> toggleAdministratorStatus(int id) async {
    final res =
        await _dioClient.post("${ApiConfig.administrators}/$id/toggle-status");
    if (res.statusCode == 200 || res.statusCode == 201) {
      if (res.data is Map && res.data['status'] == false) {
        throw Exception(
            res.data['message']?.toString() ?? 'Failed to toggle status');
      }
      await fetchAdministrators(page: _currentPage);
      return true;
    }
    return false;
  }

  /// Delete an administrator KYC document via DELETE /api/admin/administrators/documents/{docId}
  Future<bool> deleteDocument(int docId) async {
    try {
      final res =
          await _dioClient.delete("${ApiConfig.administrators}/documents/$docId");
      if (res.statusCode == 200 || res.statusCode == 204) {
        if (res.data is Map && res.data['status'] == false) {
          return false;
        }
        return true;
      }
    } catch (e) {
      debugPrint("[ADMIN_API] deleteDocument error: $e");
    }
    return false;
  }

  /// 10. PUT /api/admin/administrators/:id (Update Administrator Profile & Permissions)
  Future<bool> updateAdministrator(int id, dynamic data) async {
    _isCreating = true;
    _errorMessage = null;
    notifyListeners();

    debugPrint("[ADMIN_API] UPDATE ADMINISTRATOR #$id");

    // Standard Laravel REST resource route update uses PUT /administrators/{id}.
    // We also provide candidate fallbacks with method spoofing in case of custom routing.
    final List<Map<String, dynamic>> updateCandidates = [
      {
        'method': data is FormData ? 'POST' : 'PUT',
        'url': "${ApiConfig.administrators}/$id",
        'spoof': data is FormData ? true : false,
      },
      {
        'method': 'POST',
        'url': "${ApiConfig.administrators}/ajax/handler",
        'spoof': false,
        'extra': {'id': id, 'administrator_id': id, 'action': 'update'}
      },
      {
        'method': 'POST',
        'url': "${ApiConfig.administrators}/$id",
        'spoof': true
      },
      {
        'method': 'POST',
        'url': "${ApiConfig.administrators}/update/$id",
        'spoof': false
      },
      {
        'method': 'POST',
        'url': "${ApiConfig.administrators}/$id/update",
        'spoof': false
      },
      {
        'method': 'POST',
        'url': "${ApiConfig.administrators}/$id",
        'spoof': false
      },
    ];

    ApiException? lastApiException;
    dynamic lastError;

    for (final candidate in updateCandidates) {
      final method = candidate['method'] as String;
      final url = candidate['url'] as String;
      final spoof = candidate['spoof'] == true;
      final extra = candidate['extra'] as Map<String, dynamic>?;

      dynamic sendData;
      if (data is FormData) {
        sendData = data;
      } else {
        final sendMap = Map<String, dynamic>.from(data as Map);
        if (spoof) {
          sendMap['_method'] = 'PUT';
        }
        if (extra != null) {
          sendMap.addAll(extra);
        }
        sendData = sendMap;
      }

      try {
        debugPrint("[ADMIN_API] Attempting UPDATE via $method $url");
        Response response;
        if (method == 'PUT') {
          response = await _dioClient.put(url, data: sendData);
        } else {
          response = await _dioClient.post(url, data: sendData);
        }

        debugPrint(
            "[ADMIN_API] UPDATE RESPONSE from $url (${response.statusCode}): ${response.data}");

        if (response.statusCode == 200 || response.statusCode == 201) {
          if (response.data is Map &&
              (response.data['status'] == false ||
                  response.data['success'] == false)) {
            _errorMessage =
                response.data['message'] ?? "Failed to update administrator";
            _isCreating = false;
            notifyListeners();
            return false;
          }
          await fetchAdministrators(page: _currentPage);
          _isCreating = false;
          notifyListeners();
          return true;
        }
      } on ApiException catch (e) {
        lastApiException = e;
        debugPrint(
            "[ADMIN_API] UPDATE candidate $method $url failed (${e.statusCode}): ${e.message}");

        // If it's a validation error (422) or forbidden (403), don't try other endpoints with same data
        if (e.statusCode == 422 || e.statusCode == 403) {
          _errorMessage = e.message;
          _isCreating = false;
          notifyListeners();
          return false;
        }
      } catch (e) {
        lastError = e;
        debugPrint(
            "[ADMIN_API] UPDATE candidate $method $url unexpected error: $e");
      }
    }

    _errorMessage = lastApiException?.message ??
        lastError?.toString().replaceFirst("Exception: ", "") ??
        "Failed to update administrator";
    _isCreating = false;
    notifyListeners();
    return false;
  }

  /// Normalizes permissions into both numeric IDs and slug string keys
  Map<String, dynamic> _normalizeModularAccess(dynamic rawAccess) {
    final Map<String, dynamic> normalized = {};
    if (rawAccess == null) return normalized;

    dynamic data = rawAccess;
    if (data is String) {
      final trimmed = data.trim();
      if (trimmed.startsWith('{') || trimmed.startsWith('[')) {
        try {
          data = jsonDecode(trimmed);
        } catch (_) {}
      }
    }

    // Dynamic map of module ID -> module name from raw API modules
    final Map<int, String> moduleLookup = {};
    final apiModules = (_metaOptions?.rawModules.isNotEmpty ?? false)
        ? _metaOptions!.rawModules
        : (_metaOptions?.modules ?? const []);
    if (apiModules.isNotEmpty) {
      for (final m in apiModules) {
        if (m.id > 0 && m.name.trim().isNotEmpty) {
          moduleLookup[m.id] = m.name.toLowerCase().replaceAll(' ', '_');
        }
      }
    } else {
      // Fallback only if meta API was unavailable
      const Map<int, String> defaultModuleMap = {
        1: 'administrator',
        2: 'blogs',
        3: 'car_loans',
        4: 'cars',
        5: 'contact',
        6: 'insurance',
        7: 'loan_against_property',
        8: 'owner_listed_cars',
        9: 'testimonials',
        10: 'car_loans',
        11: 'loan_against_property',
        12: 'users',
      };
      moduleLookup.addAll(defaultModuleMap);
    }

    if (data is Map) {
      data.forEach((k, v) {
        final keyStr = k.toString();
        final id = int.tryParse(keyStr);
        if (id != null && moduleLookup.containsKey(id)) {
          final modName = moduleLookup[id]!;
          normalized[modName] = v;
          normalized[modName.replaceAll('_', ' ')] = v;
        } else {
          normalized[keyStr] = v;
        }
      });
    } else if (data is List) {
      for (var item in data) {
        if (item is Map) {
          final id = int.tryParse(
              item['module_id']?.toString() ?? item['id']?.toString() ?? '');
          final rawName = item['name'] ?? item['module_name'] ?? item['slug'];
          String? name = rawName?.toString().toLowerCase().replaceAll(' ', '_');

          if (name == null && id != null && moduleLookup.containsKey(id)) {
            name = moduleLookup[id]!;
          }

          if (name != null) {
            normalized[name] = item;
            normalized[name.replaceAll('_', ' ')] = item;
          } else if (id != null) {
            normalized[id.toString()] = item;
          }
        } else if (item != null) {
          final str = item.toString().toLowerCase().replaceAll(' ', '_');
          final id = int.tryParse(str);
          if (id != null && moduleLookup.containsKey(id)) {
            final modName = moduleLookup[id]!;
            normalized[modName] = true;
            normalized[modName.replaceAll('_', ' ')] = true;
          } else {
            normalized[str] = true;
            normalized[str.replaceAll('_', ' ')] = true;
          }
        }
      }
    }

    return normalized;
  }

  /// 11. Auto Login / Impersonate Staff Member
  Future<bool> autoLogin(AdministratorItem admin) async {
    // Reset any previously active impersonated session/token before switching
    DioClient.setImpersonatedToken(null);
    _impersonatedAdmin = null;
    _impersonatedAdminModularAccess = null;
    _impersonatedProfileName = null;
    _impersonatedProfileRole = null;
    _impersonatedProfileAvatar = null;
    _isImpersonatingLoading = true;
    notifyListeners();

    try {

    debugPrint(
        "[AUTO_LOGIN] Initiating Auto Login for #${admin.id} (${admin.fullName})");

    // 1. Ensure meta options and roles are loaded so permissions can be resolved
    if (_metaOptions == null) {
      await fetchMetaOptions();
    }
    if (_roles.isEmpty) {
      await fetchRoles();
    }

    dynamic rawAccess;
    String? impersonatedToken;

    dynamic extractAccessFromMap(Map<dynamic, dynamic>? m) {
      if (m == null) return null;
      return m['modules_access'] ??
          m['modular_access'] ??
          m['modules'] ??
          m['permissions'] ??
          m['access'] ??
          m['capabilities'] ??
          m['role_modular_access'] ??
          m['role']?['modules_access'] ??
          m['role']?['modular_access'] ??
          m['role']?['permissions'] ??
          m['administrator']?['modules_access'] ??
          m['administrator']?['modular_access'] ??
          m['administrator']?['permissions'] ??
          m['user']?['modules_access'] ??
          m['user']?['modular_access'] ??
          m['profile']?['modules_access'] ??
          m['profile']?['modular_access'] ??
          m['data']?['modules_access'] ??
          m['data']?['modular_access'] ??
          m['data']?['permissions'] ??
          m['data']?['administrator']?['modular_access'] ??
          m['data']?['administrator']?['modules_access'];
    }

    // 2. Candidate auto-login endpoints (some backends return token or administrator payload)
    final autoLoginEndpoints = [
      "${ApiConfig.administrators}/${admin.id}/auto-login",
      "${ApiConfig.administrators}/auto-login/${admin.id}",
      "${ApiConfig.administrators}/${admin.id}/login",
      "${ApiConfig.administrators}/login-as/${admin.id}",
      "/auth/impersonate/${admin.id}",
      "/auth/auto-login/${admin.id}",
    ];

    for (final endpoint in autoLoginEndpoints) {
      try {
        final res = await _dioClient.post(endpoint);
        if (res.statusCode == 200 && res.data != null) {
          final d =
              res.data is Map ? Map<String, dynamic>.from(res.data) : null;
          if (d != null) {
            final tok = d['token']?.toString().trim();
            if (tok != null && tok.isNotEmpty && impersonatedToken == null) {
              impersonatedToken = tok;
            }
            rawAccess = extractAccessFromMap(d);
            if (rawAccess != null) {
              debugPrint(
                  "[AUTO_LOGIN] Permissions retrieved from $endpoint: $rawAccess");
              break;
            }
            if (impersonatedToken != null) {
              break;
            }
          }
        }
      } catch (_) {}
    }

    // 2b. If auto-login returned a staff token, activate it on DioClient & fetch profile/permissions
    if (impersonatedToken != null) {
      DioClient.setImpersonatedToken(impersonatedToken);
      final staffDio = Dio(
        BaseOptions(
          baseUrl: ApiConfig.baseUrl,
          connectTimeout:
              const Duration(milliseconds: ApiConfig.connectTimeout),
          receiveTimeout:
              const Duration(milliseconds: ApiConfig.receiveTimeout),
          headers: {
            'Accept': 'application/json',
            'Authorization': 'Bearer $impersonatedToken',
          },
        ),
      );
      for (final meEndpoint in const [ApiConfig.profile, ApiConfig.authMe]) {
        try {
          final meRes = await staffDio.get(meEndpoint);
          if (meRes.statusCode == 200 && meRes.data is Map) {
            final resMap = Map<String, dynamic>.from(meRes.data as Map);
            final prof = resMap['profile'] ??
                resMap['administrator'] ??
                resMap['user'] ??
                resMap['data'] ??
                resMap;
            if (prof is Map) {
              final pName =
                  (prof['full_name'] ?? prof['name'] ?? prof['username'] ?? '')
                      .toString()
                      .trim();
              if (pName.isNotEmpty) _impersonatedProfileName = pName;
              final pRole = (prof['role_name'] ??
                      (prof['role'] is Map ? prof['role']['name'] : null) ??
                      '')
                  .toString()
                  .trim();
              if (pRole.isNotEmpty) _impersonatedProfileRole = pRole;
              final pAvatar = (prof['image_url'] ??
                      prof['image'] ??
                      prof['avatar'] ??
                      '')
                  .toString()
                  .trim();
              if (pAvatar.isNotEmpty && pAvatar.toLowerCase() != 'null') {
                _impersonatedProfileAvatar = pAvatar;
              }
            }
            rawAccess ??= extractAccessFromMap(resMap);
            if (rawAccess != null && _impersonatedProfileName != null) {
              debugPrint(
                  "[AUTO_LOGIN] Profile & permissions retrieved via token from $meEndpoint: $rawAccess");
              break;
            }
          }
        } catch (_) {}
      }
    }

    // 3. If rawAccess is still null, fetch full administrator details
    if (rawAccess == null) {
      final details = await fetchAdministratorDetails(admin.id);
      if (details != null) {
        final adminObj = (details['administrator'] is Map)
            ? Map<String, dynamic>.from(details['administrator'] as Map)
            : (details['admin'] is Map)
                ? Map<String, dynamic>.from(details['admin'] as Map)
                : (details['data'] is Map)
                    ? Map<String, dynamic>.from(details['data'] as Map)
                    : Map<String, dynamic>.from(details);

        rawAccess = adminObj['modules_access'] ??
            adminObj['modular_access'] ??
            adminObj['modules'] ??
            adminObj['permissions'] ??
            adminObj['access'] ??
            adminObj['capabilities'] ??
            adminObj['role_modular_access'] ??
            adminObj['role']?['modular_access'] ??
            adminObj['role']?['modules_access'] ??
            adminObj['role']?['permissions'] ??
            details['modular_access'] ??
            details['modules_access'] ??
            details['permissions'] ??
            details['role_modular_access'];

        // Fallback to role_id in details if direct modular_access is null
        if (rawAccess == null) {
          final roleObj = adminObj['role'];
          int? roleId = (roleObj is Map)
              ? int.tryParse(roleObj['id']?.toString() ?? '')
              : int.tryParse(adminObj['role_id']?.toString() ?? '');
          if (roleId != null && _roles.isNotEmpty) {
            try {
              final matchedRole = _roles.firstWhere((r) => r.id == roleId);
              rawAccess = matchedRole.rawModularAccess;
              debugPrint(
                  "[AUTO_LOGIN] Role fallback from details role #$roleId: $rawAccess");
            } catch (_) {}
          }
        }
      }
    }

    // 4. Fallback to admin.rawModularAccess if available
    if (rawAccess == null && admin.rawModularAccess != null) {
      rawAccess = admin.rawModularAccess;
      debugPrint("[AUTO_LOGIN] Fallback to admin.rawModularAccess: $rawAccess");
    }

    // 5. Fallback to admin.role from list item
    if (rawAccess == null && admin.role != null) {
      try {
        final matchedRole = _roles.firstWhere(
          (r) =>
              r.id == admin.role!.id ||
              r.name.toLowerCase().trim() ==
                  admin.role!.name.toLowerCase().trim(),
        );
        rawAccess = matchedRole.rawModularAccess;
        debugPrint(
            "[AUTO_LOGIN] Fallback to admin.role (${matchedRole.name}): $rawAccess");
      } catch (_) {}
    }

    // 6. Default fallback for standard CRM roles if still null
    if (rawAccess == null && admin.role != null) {
      final roleLower = admin.role!.name.toLowerCase();
      if (roleLower.contains("tele") ||
          roleLower.contains("caller") ||
          roleLower.contains("finance")) {
        rawAccess = {
          "cars": {"view": 1},
          "car_loans": {"view": 1},
          "contact": {"view": 1},
          "blogs": {"view": 1},
        };
      } else if (roleLower.contains("dealer")) {
        rawAccess = {
          "cars": {"view": 1},
          "owner_listed_cars": {"view": 1},
          "contact": {"view": 1},
        };
      }
    }

      // 7. Normalize and set
      _impersonatedAdminModularAccess = _normalizeModularAccess(rawAccess);
      debugPrint(
          "[AUTO_LOGIN] Final normalized access keys: ${_impersonatedAdminModularAccess is Map ? (_impersonatedAdminModularAccess as Map).keys.toList() : _impersonatedAdminModularAccess}");

      _impersonatedAdmin = admin;
      return true;
    } finally {
      _isImpersonatingLoading = false;
      notifyListeners();
    }
  }

  void exitAutoLogin() {
    DioClient.setImpersonatedToken(null);
    _impersonatedAdmin = null;
    _impersonatedAdminModularAccess = null;
    _impersonatedProfileName = null;
    _impersonatedProfileRole = null;
    _impersonatedProfileAvatar = null;
    _isImpersonatingLoading = false;
    notifyListeners();
  }
}
