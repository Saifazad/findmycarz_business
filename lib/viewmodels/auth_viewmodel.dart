import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../core/constants/api_config.dart';
import '../core/network/dio_client.dart';
import '../core/network/api_exceptions.dart';

bool _isModuleMatch(String targetNorm, List<int> targetIds, dynamic key) {
  if (key == null) return false;
  final id = int.tryParse(key.toString());
  if (id != null && targetIds.contains(id)) return true;

  final k =
      key.toString().toLowerCase().replaceAll(' ', '_').replaceAll('-', '_');
  if (k == targetNorm) return true;

  // Domain-specific strict match to avoid false positive substring collisions
  if (targetNorm == 'cars') {
    return k == 'cars' ||
        k == 'car' ||
        k == 'car_inventory' ||
        k == 'vehicle_fleet' ||
        k == 'vehicles';
  }
  if (targetNorm == 'leads') {
    return k == 'leads' ||
        k == 'lead' ||
        k == 'loan_leads' ||
        k == 'car_loan_leads' ||
        k == 'car_loans' ||
        k == 'car_loan' ||
        k == 'used_car_loan' ||
        k == 'new_car_loan' ||
        k == 'new_car_loan_enquiries' ||
        k == 'sale_purchase_enquiries' ||
        k == 'refinance_enquiries' ||
        k == 'bt_topup_enquiries' ||
        k == 'request_callback_enquiries' ||
        k == 'personal_loan_enquiries' ||
        k == 'business_loan_enquiries' ||
        k == 'home_loan_enquiries' ||
        k == 'loan_against_property' ||
        k == 'loan_against_property_enquiries' ||
        k == 'loans' ||
        k == 'loan' ||
        k == 'lap' ||
        k == 'property_loan';
  }
  if (targetNorm == 'car_loans') {
    return k == 'car_loans' ||
        k == 'car_loan' ||
        k == 'used_car_loan' ||
        k == 'new_car_loan' ||
        k == 'new_car_loan_enquiries' ||
        k == 'sale_purchase_enquiries' ||
        k == 'refinance_enquiries' ||
        k == 'bt_topup_enquiries' ||
        k == 'request_callback_enquiries' ||
        k == 'personal_loan_enquiries' ||
        k == 'business_loan_enquiries' ||
        k == 'home_loan_enquiries' ||
        k == 'loan_leads' ||
        k == 'car_loan_leads' ||
        k == 'loans' ||
        k == 'loan';
  }
  if (targetNorm == 'new_car_loan_enquiries') {
    return k == 'new_car_loan_enquiries' ||
        k == 'new_car_loan' ||
        k == 'car_loans';
  }
  if (targetNorm == 'sale_purchase_enquiries') {
    return k == 'sale_purchase_enquiries' ||
        k == 'used_car_loan' ||
        k == 'car_loans';
  }
  if (targetNorm == 'refinance_enquiries') {
    return k == 'refinance_enquiries' || k == 'car_loans';
  }
  if (targetNorm == 'bt_topup_enquiries') {
    return k == 'bt_topup_enquiries' || k == 'car_loans';
  }
  if (targetNorm == 'request_callback_enquiries') {
    return k == 'request_callback_enquiries' || k == 'car_loans';
  }
  if (targetNorm == 'personal_loan_enquiries') {
    return k == 'personal_loan_enquiries' || k == 'car_loans';
  }
  if (targetNorm == 'business_loan_enquiries') {
    return k == 'business_loan_enquiries' || k == 'car_loans';
  }
  if (targetNorm == 'home_loan_enquiries') {
    return k == 'home_loan_enquiries' || k == 'car_loans';
  }
  if (targetNorm == 'loan_against_property' ||
      targetNorm == 'loan_against_property_enquiries') {
    return k == 'loan_against_property' ||
        k == 'loan_against_property_enquiries' ||
        k == 'lap' ||
        k == 'property_loan';
  }
  if (targetNorm == 'owner_listed_cars') {
    return k == 'owner_listed_cars' ||
        k == 'owner_listed_car' ||
        k == 'owner_cars' ||
        k == 'owner_listed';
  }
  if (targetNorm == 'contact') {
    return k == 'contact' ||
        k == 'contacts' ||
        k == 'contact_enquiries' ||
        k == 'customer_contact';
  }
  if (targetNorm == 'insurance') {
    return k == 'insurance' ||
        k == 'insurances' ||
        k == 'insurance_leads' ||
        k == 'insurance_enquiries';
  }
  if (targetNorm == 'blogs') {
    return k == 'blogs' || k == 'blog';
  }
  if (targetNorm == 'car_loans_content') {
    return k == 'car_loans_content' ||
        k == 'car_loan_content' ||
        k == 'car_loan_cms' ||
        k == 'car_loans_ct' ||
        k == 'car_loans' ||
        k == 'car_loan';
  }
  if (targetNorm == 'flash_news') {
    return k == 'flash_news' ||
        k == 'flash_news_marquee' ||
        k == 'marquee' ||
        k == 'announcements';
  }
  if (targetNorm == 'outward_payout') {
    return k == 'outward_payout' ||
        k == 'outward_payouts' ||
        k == 'payout' ||
        k == 'payouts';
  }
  if (targetNorm == 'testimonials') {
    return k == 'testimonials' || k == 'testimonial' || k == 'reviews';
  }
  if (targetNorm == 'users') {
    return k == 'users' || k == 'user' || k == 'customers';
  }
  if (targetNorm == 'dealers') {
    return k == 'dealers' ||
        k == 'dealer' ||
        k == 'dealers_&_limits' ||
        k == 'administrator' ||
        k == 'administrators';
  }
  if (targetNorm == 'administrator') {
    return k == 'administrator' ||
        k == 'administrators' ||
        k == 'admin' ||
        k == 'roles';
  }
  return false;
}

bool _hasViewPermission(dynamic val) {
  if (val == null) return false;
  if (val is bool) return val;
  if (val is num) return val == 1;
  if (val is String) {
    final s = val.trim().toLowerCase();
    return s == '1' || s == 'true' || s == 'active';
  }
  if (val is Map) {
    final v = val['view'] ?? val['can_view'] ?? val['has_view'];
    if (v != null) {
      if (v is bool) return v;
      if (v is num) return v == 1;
      final s = v.toString().trim().toLowerCase();
      return s == '1' || s == 'true';
    }
    // If no explicit view key, check any active read/manage permission
    for (final entry in val.entries) {
      final k = entry.key.toString().toLowerCase();
      if (k.contains('view') || k == 'status' || k == 'add' || k == 'edit') {
        final ev = entry.value;
        if (ev == 1 || ev == true || ev == '1' || ev == 'true') return true;
      }
    }
    return false;
  }
  return false;
}

bool checkStaffPermission(dynamic rawAccess, String moduleKey) {
  if (rawAccess == null) return false;

  dynamic data = rawAccess;
  if (data is String) {
    final t = data.trim();
    if (t.startsWith('{') || t.startsWith('[')) {
      try {
        data = jsonDecode(t);
      } catch (_) {}
    }
  }

  // Standard Web CRM Module ID mapping
  const Map<String, List<int>> moduleNameToIds = {
    'administrator': [1],
    'blogs': [2],
    'car_loans': [3, 10, 12, 13, 14],
    'leads': [3, 7, 10, 11, 12, 13, 14],
    'cars': [4],
    'contact': [5],
    'owner_listed_cars': [6, 8],
    'loan_against_property': [7, 11],
    'car_loans_content': [9],
  };

  final targetNorm =
      moduleKey.toLowerCase().replaceAll(' ', '_').replaceAll('-', '_');
  final targetIds = moduleNameToIds[targetNorm] ?? [];

  if (data is Map) {
    for (var entry in data.entries) {
      if (_isModuleMatch(targetNorm, targetIds, entry.key)) {
        if (_hasViewPermission(entry.value)) return true;
      }
    }
  } else if (data is List) {
    for (var item in data) {
      if (item is Map) {
        final id = item['module_id'] ?? item['id'];
        final name = item['name'] ?? item['module_name'] ?? item['slug'];
        if ((id != null && _isModuleMatch(targetNorm, targetIds, id)) ||
            (name != null && _isModuleMatch(targetNorm, targetIds, name))) {
          if (_hasViewPermission(item)) return true;
        }
      } else if (item is int || item is String) {
        if (_isModuleMatch(targetNorm, targetIds, item)) {
          return true;
        }
      }
    }
  }

  return false;
}

bool _parseBoolFlag(dynamic v) {
  if (v == null) return false;
  if (v is bool) return v;
  if (v is num) return v == 1;
  final s = v.toString().trim().toLowerCase();
  return s == '1' || s == 'true' || s == 'active';
}

bool _hasActionFlag(dynamic val, String action) {
  if (val == null) return false;
  final act = action.trim().toLowerCase();

  if (val is bool || val is num || val is String) {
    // Flat boolean/string access grants view-only when action flags are absent
    return (act == 'view' || act == 'read') && _parseBoolFlag(val);
  }

  if (val is Map) {
    if (act == 'view' || act == 'read') {
      return _hasViewPermission(val);
    }

    List<String> keysToCheck;
    bool fallbackToEdit = false;
    switch (act) {
      case 'add':
      case 'create':
        keysToCheck = const [
          'can_add',
          'add',
          'has_add',
          'can_create',
          'create',
          'has_create'
        ];
        break;
      case 'edit':
      case 'update':
        keysToCheck = const ['can_edit', 'edit', 'has_edit', 'update', 'can_update'];
        break;
      case 'delete':
      case 'remove':
        keysToCheck = const ['can_delete', 'delete', 'has_delete', 'remove', 'can_remove'];
        break;
      case 'status':
      case 'car_status':
        keysToCheck = const [
          'can_status',
          'status',
          'has_status',
          'can_car_status',
          'car_status',
          'has_car_status'
        ];
        // /api/admin/profile modules_access omits can_status; fall back to can_edit only if explicit status key is absent
        fallbackToEdit = true;
        break;
      case 'assigned_to':
      case 'assign':
        keysToCheck = const [
          'can_assigned_to',
          'assigned_to',
          'has_assigned_to',
          'can_assign',
          'assign'
        ];
        fallbackToEdit = true;
        break;
      default:
        keysToCheck = [act, 'can_$act', 'has_$act'];
    }

    bool foundExplicitKey = false;
    for (final k in keysToCheck) {
      if (val.containsKey(k) && val[k] != null) {
        foundExplicitKey = true;
        if (_parseBoolFlag(val[k])) return true;
      }
    }
    if (foundExplicitKey) return false;

    if (fallbackToEdit) {
      for (final k in const ['can_edit', 'edit', 'has_edit']) {
        if (val.containsKey(k) && val[k] != null) {
          return _parseBoolFlag(val[k]);
        }
      }
    }
  }
  return false;
}

bool checkStaffActionPermission(
    dynamic rawAccess, String moduleKey, String action) {
  if (rawAccess == null) return false;

  dynamic data = rawAccess;
  if (data is String) {
    final t = data.trim();
    if (t.startsWith('{') || t.startsWith('[')) {
      try {
        data = jsonDecode(t);
      } catch (_) {}
    }
  }

  const Map<String, List<int>> moduleNameToIds = {
    'administrator': [1],
    'blogs': [2],
    'car_loans': [3, 10, 12, 13, 14],
    'leads': [3, 7, 10, 11, 12, 13, 14],
    'cars': [4],
    'contact': [5],
    'owner_listed_cars': [6, 8],
    'loan_against_property': [7, 11],
    'car_loans_content': [9],
  };

  final targetNorm =
      moduleKey.toLowerCase().replaceAll(' ', '_').replaceAll('-', '_');
  final targetIds = moduleNameToIds[targetNorm] ?? [];

  if (data is Map) {
    for (final entry in data.entries) {
      if (_isModuleMatch(targetNorm, targetIds, entry.key)) {
        if (_hasActionFlag(entry.value, action)) return true;
      }
    }
  } else if (data is List) {
    for (final item in data) {
      if (item is Map) {
        final id = item['module_id'] ?? item['id'];
        final name = item['name'] ?? item['module_name'] ?? item['slug'];
        if ((id != null && _isModuleMatch(targetNorm, targetIds, id)) ||
            (name != null && _isModuleMatch(targetNorm, targetIds, name))) {
          if (_hasActionFlag(item, action)) return true;
        }
      } else if (item is int || item is String) {
        if (_isModuleMatch(targetNorm, targetIds, item) &&
            (action.toLowerCase() == 'view' || action.toLowerCase() == 'read')) {
          return true;
        }
      }
    }
  }

  return false;
}

enum UserRole { superAdmin, administrator, unknown }

class AuthViewModel extends ChangeNotifier {
  final DioClient _dioClient = DioClient();

  bool _isLoading = false;
  bool _isLoggedIn = false;
  String? _token;
  String? _userName;
  String? _userEmail;
  String? _userPhone;
  String? _adminCode;
  String? _avatarUrl;
  String? _managerName;
  UserRole _role = UserRole.unknown;
  String? _roleName;
  String? _errorMessage;
  Map<String, dynamic> _capabilities = {};
  Map<String, dynamic> _modularAccess = {};

  bool get isLoading => _isLoading;
  bool get isLoggedIn => _isLoggedIn;
  String? get token => _token;
  String? get userName => _userName;
  String? get userEmail => _userEmail;
  String? get userPhone => _userPhone;
  String? get adminCode => _adminCode;
  String? get avatarUrl => _avatarUrl;
  String? get profileImageUrl => _avatarUrl;
  String? get managerName => _managerName;
  UserRole get role => _role;
  String? get roleName => _roleName;
  String? get errorMessage => _errorMessage;
  Map<String, dynamic> get capabilities => _capabilities;
  Map<String, dynamic> get modularAccess => _modularAccess;

  bool get isSuperAdmin => _role == UserRole.superAdmin;
  bool get isAdministrator => _role == UserRole.administrator;
  bool get canAssignLeads =>
      isSuperAdmin ||
      _capabilities['can_assign_leads'] == true ||
      _capabilities['can_assign_leads'] == 1;
  bool get canViewUnassignedLeads =>
      isSuperAdmin ||
      _capabilities['can_view_unassigned_leads'] == true ||
      _capabilities['can_view_unassigned_leads'] == 1;

  bool hasModuleAccess(String moduleKey) {
    if (isSuperAdmin) return true;
    return checkStaffPermission(_modularAccess, moduleKey);
  }

  bool hasActionAccess(String moduleKey, String action) {
    if (isSuperAdmin) return true;
    if ((action == 'assign' || action == 'assigned_to') && canAssignLeads) {
      if (moduleKey.toLowerCase().contains('lead') ||
          moduleKey.toLowerCase().contains('loan')) {
        return true;
      }
    }
    return checkStaffActionPermission(_modularAccess, moduleKey, action);
  }

  static const String _kToken = "business_auth_token";
  static const String _kRole = "business_user_role";
  static const String _kRoleName = "business_user_role_name";
  static const String _kName = "business_user_name";
  static const String _kEmail = "business_user_email";
  static const String _kPhone = "business_user_phone";
  static const String _kCode = "business_admin_code";
  static const String _kModularAccess = "business_modular_access";

  Future<void>? _initFuture;
  bool _initialized = false;

  Future<void> init() {
    if (_initialized) return Future.value();
    return _initFuture ??= _runInit();
  }

  Future<void> _runInit() async {
    final prefs = await SharedPreferences.getInstance();
    _token = prefs.getString(_kToken);
    final savedRole = prefs.getString(_kRole);
    _roleName = prefs.getString(_kRoleName);
    _userName = prefs.getString(_kName);
    _userEmail = prefs.getString(_kEmail);
    _userPhone = prefs.getString(_kPhone);
    _adminCode = prefs.getString(_kCode);

    final savedAccess = prefs.getString(_kModularAccess);
    if (savedAccess != null && savedAccess.trim().isNotEmpty) {
      try {
        final decoded = jsonDecode(savedAccess);
        if (decoded is Map<String, dynamic>) {
          _modularAccess = decoded;
        }
      } catch (_) {}
    }

    if (_token != null && _token!.isNotEmpty) {
      _isLoggedIn = true;
      _role = _parseRole(savedRole);
      // Validate token and fetch profile FIRST before any metadata lookup
      final valid = await fetchMe();
      final latestToken = prefs.getString(_kToken);
      if (!valid && (latestToken == null || latestToken.isEmpty)) {
        _token = null;
        _isLoggedIn = false;
      }
    }
    _initialized = true;
    _initFuture = null;
    notifyListeners();
  }

  Future<bool> login({
    required String emailOrPhone,
    required String password,
    String? selectedRole,
  }) async {
    DioClient.setImpersonatedToken(null);
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final response = await _dioClient.post(
        ApiConfig.authLogin,
        data: {
          'login': emailOrPhone,
          'password': password,
        },
      );

      if (response.statusCode == 200 && response.data != null) {
        final data = response.data;
        if (data['status'] == true || data['token'] != null) {
          _token = data['token'] ?? data['access_token'];
          final admin =
              data['administrator'] ?? data['user'] ?? data['profile'] ?? {};
          _userName = admin['full_name'] ?? admin['username'];
          _userEmail = admin['email'] ?? emailOrPhone;
          _roleName = admin['role_name'] ??
              (admin['role'] is Map ? admin['role']['name']?.toString() : null);
          _role = _parseRole(_roleName);

          if (admin is Map<String, dynamic>) {
            _extractProfileAndPermissions(admin, topLevelData: data);
          }

          await _saveSession();
          _isLoggedIn = true;

          // Fetch full profile info
          await fetchMe();

          _isLoading = false;
          notifyListeners();
          return true;
        } else {
          _errorMessage = data['message'] ?? "Invalid login credentials.";
        }
      } else {
        _errorMessage =
            "Server error (${response.statusCode}). Please try again.";
      }
    } on ApiException catch (e) {
      _errorMessage = e.message;
    } catch (e) {
      _errorMessage = e.toString().replaceFirst("Exception: ", "");
    }

    _isLoading = false;
    notifyListeners();
    return false;
  }

  static final Map<int, String> _moduleLookup = {};
  static Future<void>? _moduleLookupFuture;

  Future<void> _ensureModuleLookup() {
    if (_moduleLookup.isNotEmpty) return Future.value();
    return _moduleLookupFuture ??= () async {
      try {
        final metaRes =
            await _dioClient.get(ApiConfig.administratorsMetaModularAccess);
        if (metaRes.statusCode == 200 && metaRes.data != null) {
          final rawData = metaRes.data['data'] ?? metaRes.data;
          final rawMods = rawData is List
              ? rawData
              : (rawData is Map
                  ? [
                      if (rawData['modules'] is List)
                        ...(rawData['modules'] as List),
                      if (rawData['modules_access'] is List)
                        ...(rawData['modules_access'] as List),
                      if (rawData['lead_modules'] is List)
                        ...(rawData['lead_modules'] as List),
                    ]
                  : const []);
          for (var m in rawMods) {
            if (m is Map) {
              final id =
                  int.tryParse((m['id'] ?? m['module_id'])?.toString() ?? '');
              final name =
                  (m['name'] ?? m['module_name'] ?? m['title'] ?? m['label'])
                      ?.toString();
              if (id != null && name != null && name.trim().isNotEmpty) {
                _moduleLookup[id] = name.trim().toLowerCase();
              }
            }
          }
        }
      } catch (_) {
      } finally {
        _moduleLookupFuture = null;
      }
    }();
  }

  Future<bool> fetchMe() async {
    bool success = false;
    final previousAvatar = _avatarUrl;

    // 1. Primary: GET /api/admin/profile (Verify valid token BEFORE fetching any metadata)
    try {
      final profRes = await _dioClient.get(ApiConfig.profile);
      if (profRes.statusCode == 200 && profRes.data != null) {
        final data = profRes.data;
        final prof = data['profile'] ??
            data['data'] ??
            data['administrator'] ??
            data['user'];
        if (prof is Map<String, dynamic>) {
          _extractProfileAndPermissions(prof, topLevelData: data);
          success = true;
        }
      }
    } catch (_) {}

    // 2. Secondary: GET /api/admin/auth/me (Needed for staff reporting manager/code/capabilities, or as fallback if /profile failed)
    if (!success || !isSuperAdmin) {
      try {
        final meRes = await _dioClient.get(ApiConfig.authMe);
        if (meRes.statusCode == 200 && meRes.data != null) {
          final data = meRes.data;
          final admin = data['administrator'] ??
              data['user'] ??
              data['profile'] ??
              data['data'];
          if (admin is Map<String, dynamic>) {
            _extractProfileAndPermissions(admin, topLevelData: data);
            success = true;
          }
        }
      } catch (_) {}
    }

    if (success) {
      // Populate lightweight module ID -> name lookup ONLY for non-superadmin staff if numeric IDs remain
      final hasUnresolvedNumericModuleKeys =
          _modularAccess.keys.any((k) => int.tryParse(k) != null);
      if (!isSuperAdmin && hasUnresolvedNumericModuleKeys) {
        await _ensureModuleLookup();
      }
      _evictAvatarCache(previousAvatar);
      if (_avatarUrl != previousAvatar) {
        _evictAvatarCache(_avatarUrl);
      }
      await _saveSession();
      notifyListeners();
      return true;
    }
    return false;
  }

  void _extractProfileAndPermissions(Map<String, dynamic> source,
      {Map<String, dynamic>? topLevelData}) {
    _userName = source['full_name'] ??
        source['name'] ??
        source['username'] ??
        _userName;
    _userPhone = source['phone'] ?? _userPhone;
    _userEmail = source['email'] ?? _userEmail;
    _adminCode = source['administrator_id'] ?? _adminCode;
    final rawImg = source['image_url'] ??
        source['image'] ??
        source['profile_image_url'] ??
        source['profile_image'];
    if (rawImg != null && rawImg.toString().trim().isNotEmpty) {
      _avatarUrl = rawImg.toString().trim();
    } else if (source.containsKey('image_url') ||
        source.containsKey('image') ||
        source.containsKey('profile_image_url') ||
        source.containsKey('profile_image')) {
      _avatarUrl = null;
    }

    if (source['role_name'] != null) {
      _roleName = source['role_name'];
      _role = _parseRole(_roleName);
    } else if (source['role'] is Map && source['role']['name'] != null) {
      _roleName = source['role']['name'];
      _role = _parseRole(_roleName);
    }

    if (source['is_super_admin'] == true || source['is_super_admin'] == 1) {
      _role = UserRole.superAdmin;
    }

    if (source['parent'] is Map) {
      _managerName = source['parent']['full_name'] ??
          source['parent']['username'] ??
          source['parent']['name'];
    }

    if (source['capabilities'] is Map) {
      _capabilities = Map<String, dynamic>.from(source['capabilities']);
    }

    dynamic rawAccess = source['modules_access'] ??
        source['modular_access'] ??
        source['modules'] ??
        source['permissions'] ??
        source['role']?['modules_access'] ??
        source['role']?['modular_access'] ??
        source['role']?['permissions'] ??
        source['role_modular_access'] ??
        topLevelData?['modules_access'] ??
        topLevelData?['modular_access'] ??
        topLevelData?['permissions'];

    if (rawAccess is String) {
      final t = rawAccess.trim();
      if (t.startsWith('{') || t.startsWith('[')) {
        try {
          rawAccess = jsonDecode(t);
        } catch (_) {}
      }
    }

    if (rawAccess is Map) {
      _modularAccess.clear();
      rawAccess.forEach((k, v) {
        final keyStr = k.toString();
        final id = int.tryParse(keyStr);
        if (id != null && _moduleLookup.containsKey(id)) {
          final modName = _moduleLookup[id]!;
          _modularAccess[modName] = v;
          _modularAccess[modName.replaceAll(' ', '_')] = v;
        } else {
          _modularAccess[keyStr] = v;
        }
      });
    } else if (rawAccess is List) {
      _modularAccess.clear();
      for (var item in rawAccess) {
        if (item is Map) {
          final id = int.tryParse(
              item['module_id']?.toString() ?? item['id']?.toString() ?? '');
          final rawName = item['name'] ?? item['module_name'] ?? item['slug'];
          String? name = rawName?.toString().toLowerCase().replaceAll(' ', '_');

          if (name == null && id != null && _moduleLookup.containsKey(id)) {
            name = _moduleLookup[id]!.replaceAll(' ', '_');
          }

          if (name != null) {
            _modularAccess[name] = item;
          } else if (id != null) {
            _modularAccess[id.toString()] = item;
          }
        } else if (item != null) {
          final str = item.toString().toLowerCase().replaceAll(' ', '_');
          final id = int.tryParse(str);
          if (id != null && _moduleLookup.containsKey(id)) {
            _modularAccess[_moduleLookup[id]!.replaceAll(' ', '_')] = true;
          } else {
            _modularAccess[str] = true;
          }
        }
      }
    }
  }

  void _evictAvatarCache(String? url) {
    final trimmed = url?.trim();
    if (trimmed != null && trimmed.isNotEmpty && trimmed.startsWith('http')) {
      NetworkImage(trimmed).evict();
    }
  }

  Future<void> updateLocalProfile(
      {String? name, String? phone, String? avatarUrl}) async {
    if (name != null) _userName = name;
    if (phone != null) _userPhone = phone;
    if (avatarUrl != null && avatarUrl.trim().isNotEmpty) {
      _evictAvatarCache(_avatarUrl);
      _avatarUrl = avatarUrl.trim();
      _evictAvatarCache(_avatarUrl);
    }
    await _saveSession();
    notifyListeners();
  }

  Future<void> logout() async {
    DioClient.setImpersonatedToken(null);
    try {
      await _dioClient.post(ApiConfig.authLogout);
    } catch (_) {}

    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_kToken);
    await prefs.remove(_kRole);
    await prefs.remove(_kRoleName);
    await prefs.remove(_kName);
    await prefs.remove(_kEmail);
    await prefs.remove(_kPhone);
    await prefs.remove(_kCode);
    await prefs.remove(_kModularAccess);

    _evictAvatarCache(_avatarUrl);
    _isLoggedIn = false;
    _token = null;
    _userName = null;
    _userEmail = null;
    _userPhone = null;
    _adminCode = null;
    _avatarUrl = null;
    _roleName = null;
    _managerName = null;
    _capabilities = {};
    _modularAccess = {};
    _role = UserRole.unknown;
    _initialized = false;
    _initFuture = null;
    notifyListeners();
  }

  Future<void> _saveSession() async {
    final prefs = await SharedPreferences.getInstance();
    if (_token != null) await prefs.setString(_kToken, _token!);
    await prefs.setString(_kRole, _role.name);
    if (_roleName != null) await prefs.setString(_kRoleName, _roleName!);
    if (_userName != null) await prefs.setString(_kName, _userName!);
    if (_userEmail != null) await prefs.setString(_kEmail, _userEmail!);
    if (_userPhone != null) await prefs.setString(_kPhone, _userPhone!);
    if (_adminCode != null) await prefs.setString(_kCode, _adminCode!);
    if (_modularAccess.isNotEmpty) {
      await prefs.setString(_kModularAccess, jsonEncode(_modularAccess));
    }
  }

  UserRole _parseRole(String? roleStr) {
    if (roleStr == null) return UserRole.administrator;
    final r = roleStr.toLowerCase().trim();
    if (r == 'super admin' ||
        r == 'super_admin' ||
        r == 'sa' ||
        r == 'superadmin') {
      return UserRole.superAdmin;
    }
    return UserRole.administrator;
  }
}
