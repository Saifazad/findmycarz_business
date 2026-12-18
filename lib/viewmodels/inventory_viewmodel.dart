import 'dart:convert';
import 'dart:io';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import '../core/constants/api_config.dart';
import '../core/network/dio_client.dart';
import '../models/inventory_vehicle_model.dart';

/// ViewModel managing Inventory KPI stats, pagination, and data state.
class InventoryViewModel extends ChangeNotifier {
  final DioClient _dioClient = DioClient();

  CarsStatsModel _stats = const CarsStatsModel();
  bool _isStatsLoading = false;
  String? _statsError;

  final List<InventoryVehicle> _vehicles = [];
  final List<OwnerListedCar> _ownerListedCars = [];
  final Map<String, String> _auditActorCache = {};
  final Map<String, dynamic> _masterCache = {};
  final Map<String, DateTime> _masterCacheTimes = {};
  final Map<String, Future<dynamic>> _inFlightMasterFutures = {};
  static const Duration _masterCacheTtl = Duration(minutes: 3);
  int _ownerListedTotal = 0;

  void invalidateMasterCache() {
    _masterCache.clear();
    _masterCacheTimes.clear();
  }

  Future<T> _cachedMasterCall<T>(
    String cacheKey,
    Future<T> Function() loader, {
    bool forceRefresh = false,
  }) async {
    if (!forceRefresh && _masterCache.containsKey(cacheKey)) {
      final fetchedAt = _masterCacheTimes[cacheKey];
      if (fetchedAt != null &&
          DateTime.now().difference(fetchedAt) < _masterCacheTtl) {
        return _masterCache[cacheKey] as T;
      }
    }
    if (!forceRefresh && _inFlightMasterFutures.containsKey(cacheKey)) {
      return await _inFlightMasterFutures[cacheKey]! as T;
    }

    final future = loader().then((result) {
      if (result != null) {
        _masterCache[cacheKey] = result;
        _masterCacheTimes[cacheKey] = DateTime.now();
      }
      return result;
    }).whenComplete(() {
      _inFlightMasterFutures.remove(cacheKey);
    });

    _inFlightMasterFutures[cacheKey] = future;
    return await future;
  }

  CarsStatsModel get stats => _stats;
  bool get isStatsLoading => _isStatsLoading;
  String? get statsError => _statsError;
  List<InventoryVehicle> get vehicles => List.unmodifiable(_vehicles);
  List<OwnerListedCar> get ownerListedCars =>
      List.unmodifiable(_ownerListedCars);
  int get ownerListedTotal => _ownerListedTotal;

  /// Fetch KPI stats from GET /cars/stats
  Future<void> fetchStats() async {
    _isStatsLoading = true;
    _statsError = null;
    notifyListeners();

    try {
      final response = await _dioClient.get(ApiConfig.carsStats);
      if (response.statusCode == 200 && response.data != null) {
        _stats = CarsStatsModel.fromJson(response.data);
      } else {
        _statsError = "Failed to load stats (${response.statusCode})";
      }
    } catch (e) {
      _statsError = e.toString().replaceFirst("Exception: ", "");
    } finally {
      _isStatsLoading = false;
      notifyListeners();
    }
  }

  /// Paginated fetch from GET /cars or GET /cars/my-inventory
  Future<List<InventoryVehicle>> fetchVehiclesPage({
    required int pageKey,
    required int pageSize,
    String activeTab = "All Cars",
    String searchQuery = "",
    String endpoint = ApiConfig.cars,
  }) async {
    final response = await _dioClient.get(
      endpoint,
      queryParameters: {
        'page': pageKey,
        'per_page': pageSize,
        if (activeTab != "All Cars")
          'condition': activeTab.replaceAll(" Cars", ""),
        if (searchQuery.trim().isNotEmpty) 'search': searchQuery.trim(),
      },
    );

    if (response.statusCode == 200 && response.data != null) {
      final rawList = _extractList(response.data);

      final parsed = rawList
          .whereType<Map>()
          .map((json) =>
              InventoryVehicle.fromJson(Map<String, dynamic>.from(json)))
          .toList();

      final items = parsed.where((v) {
        if (activeTab == "New Cars") {
          return v.condition.toLowerCase() == "new";
        }
        if (activeTab == "Used Cars") {
          return v.condition.toLowerCase() == "used";
        }
        return true;
      }).toList();

      if (pageKey == 1) {
        _vehicles.clear();
      }
      _vehicles.addAll(items);
      notifyListeners();
      return items;
    }

    throw Exception("Failed to load cars (${response.statusCode})");
  }

  /// Paginated fetch from GET /cars/owner-listed
  Future<List<OwnerListedCar>> fetchOwnerListedCarsPage({
    required int pageKey,
    required int pageSize,
    String searchQuery = "",
  }) async {
    final response = await _dioClient.get(
      ApiConfig.carsOwnerListed,
      queryParameters: {
        'page': pageKey,
        'per_page': pageSize,
        if (searchQuery.trim().isNotEmpty) 'search': searchQuery.trim(),
      },
    );

    if (response.statusCode == 200 && response.data != null) {
      final body = response.data;
      final rawList = _extractList(body);

      final items = rawList
          .whereType<Map>()
          .map((json) =>
              OwnerListedCar.fromJson(Map<String, dynamic>.from(json)))
          .toList();

      if (pageKey == 1) {
        _ownerListedCars.clear();
      }
      _ownerListedCars.addAll(items);

      int? total;
      if (body is Map) {
        final rawTotal = body['total'] ??
            (body['pagination'] is Map ? body['pagination']['total'] : null) ??
            (body['meta'] is Map ? body['meta']['total'] : null) ??
            (body['summary'] is Map ? body['summary']['total_cars'] : null) ??
            (body['data'] is Map ? body['data']['total'] : null);
        if (rawTotal != null) {
          total = int.tryParse(rawTotal.toString());
        }
      }
      _ownerListedTotal = total ?? _ownerListedCars.length;
      notifyListeners();
      return items;
    }

    throw Exception(
        "Failed to load owner listed cars (${response.statusCode})");
  }

  List<dynamic> _extractList(dynamic body) {
    if (body is List) return body;
    if (body is Map) {
      final inner = body['data'];
      if (inner is List) return inner;
      if (inner is Map && inner['data'] is List) {
        return inner['data'] as List;
      }
      if (body['cars'] is List) return body['cars'] as List;
    }
    return [];
  }

  void _collectActorEntries(dynamic source, Map<String, String> target) {
    if (source is Map) {
      final directId = source['id'] ?? source['user_id'] ?? source['admin_id'];
      final directName = (source['full_name'] ??
              source['name'] ??
              source['company_name'] ??
              source['business_name'] ??
              source['dealership_name'] ??
              source['display_name'] ??
              source['username'] ??
              '')
          .toString()
          .trim();
      if (directId != null &&
          directName.isNotEmpty &&
          directName.toLowerCase() != 'null' &&
          !RegExp(r'^\d+$').hasMatch(directName)) {
        target[directId.toString().trim()] = directName;
      }
      source.forEach((k, v) {
        final keyStr = k.toString().trim();
        if (RegExp(r'^\d+$').hasMatch(keyStr)) {
          if (v is Map) {
            final name = (v['full_name'] ??
                    v['name'] ??
                    v['company_name'] ??
                    v['business_name'] ??
                    v['display_name'] ??
                    v['username'] ??
                    '')
                .toString()
                .trim();
            if (name.isNotEmpty &&
                name.toLowerCase() != 'null' &&
                !RegExp(r'^\d+$').hasMatch(name)) {
              target[keyStr] = name;
            }
          } else if (v != null) {
            final s = v.toString().trim();
            if (s.isNotEmpty &&
                s.toLowerCase() != 'null' &&
                !RegExp(r'^\d+$').hasMatch(s)) {
              target[keyStr] = s;
            }
          }
        }
      });
    } else if (source is List) {
      for (final item in source) {
        if (item is Map) {
          _collectActorEntries(item, target);
        }
      }
    }
  }

  String? _extractAuditActorId(Map<String, dynamic> log) {
    for (final k in const [
      'created_by',
      'updated_by',
      'user_id',
      'admin_id',
      'administrator_id',
      'causer_id',
      'actor_id',
      'performed_by',
      'changed_by',
    ]) {
      final v = log[k];
      if (v != null && v is! Map && v is! List) {
        final s = v.toString().trim();
        if (RegExp(r'^\d+$').hasMatch(s)) return s;
      }
    }
    return null;
  }

  bool _hasNonNumericActorName(Map<String, dynamic> log) {
    for (final nestedKey in const [
      'user',
      'admin',
      'administrator',
      'causer',
      'actor',
      'performed_by',
      'created_by_user',
      'updated_by_user',
      'created_by',
      'updated_by',
      'staff',
    ]) {
      final nested = log[nestedKey];
      if (nested is Map) {
        final name = (nested['full_name'] ??
                nested['name'] ??
                nested['company_name'] ??
                nested['business_name'] ??
                nested['display_name'] ??
                nested['username'] ??
                '')
            .toString()
            .trim();
        if (name.isNotEmpty &&
            name.toLowerCase() != 'null' &&
            !RegExp(r'^\d+$').hasMatch(name)) {
          return true;
        }
      }
    }
    for (final key in const [
      'by',
      'by_name',
      'performed_by_name',
      'changed_by_name',
      'created_by_name',
      'updated_by_name',
      'user_name',
      'user_full_name',
      'actor_name',
      'admin_name',
      'administrator_name',
      'causer_name',
      'staff_name',
      'author',
      'author_name',
      'performed_by',
      'changed_by',
      'actor',
      'created_by',
      'updated_by',
    ]) {
      final v = log[key];
      if (v != null && v is! Map && v is! List) {
        final s = v.toString().trim();
        if (s.isNotEmpty &&
            s.toLowerCase() != 'null' &&
            !RegExp(r'^\d+$').hasMatch(s)) {
          return true;
        }
      }
    }
    return false;
  }

  /// Fetch car audit logs from GET /cars/{id}/audit
  Future<List<Map<String, dynamic>>> fetchCarAuditLogs(String carId) async {
    final cleanId = carId.trim();
    if (cleanId.isEmpty) return const [];
    final response = await _dioClient.get('${ApiConfig.cars}/$cleanId/audit');
    if (response.statusCode == 200 && response.data != null) {
      final body = response.data;
      dynamic rawList;
      final actorLookup = <String, String>{..._auditActorCache};

      if (body is List) {
        rawList = body;
      } else if (body is Map) {
        final map = Map<String, dynamic>.from(body);
        final nested = map['data'];
        for (final k in const [
          'users',
          'actors',
          'admins',
          'administrators',
          'user_map',
          'staff',
        ]) {
          _collectActorEntries(map[k], actorLookup);
          if (nested is Map) {
            _collectActorEntries(nested[k], actorLookup);
          }
        }
        if (nested is List) {
          rawList = nested;
        } else if (nested is Map) {
          rawList = nested['audits'] ??
              nested['audit_logs'] ??
              nested['logs'] ??
              nested['history'] ??
              nested['data'];
        } else {
          rawList = map['audits'] ??
              map['audit_logs'] ??
              map['logs'] ??
              map['history'] ??
              map['results'];
        }
      }
      if (rawList is List) {
        final logs = rawList
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList();

        // If any log has only a numeric actor ID (e.g. created_by: 1),
        // lazily resolve names from /administrators or /users if not cached.
        final needsResolution = logs.any((l) {
          if (_hasNonNumericActorName(l)) return false;
          final id = _extractAuditActorId(l);
          return id != null && !actorLookup.containsKey(id);
        });
        if (needsResolution) {
          for (final endpoint in const [
            ApiConfig.administrators,
            ApiConfig.users,
          ]) {
            try {
              final res = await _dioClient.get(
                endpoint,
                queryParameters: {'per_page': 200},
              );
              if (res.statusCode == 200 && res.data != null) {
                final d = res.data;
                final list = d is List
                    ? d
                    : (d is Map
                        ? (d['data'] is List
                            ? d['data']
                            : (d['data'] is Map && d['data']['data'] is List
                                ? d['data']['data']
                                : (d['administrators'] ?? d['users'])))
                        : null);
                _collectActorEntries(list, actorLookup);
              }
            } catch (_) {}
          }
          _auditActorCache.addAll(actorLookup);
        }

        for (final log in logs) {
          if (!_hasNonNumericActorName(log)) {
            final actorId = _extractAuditActorId(log);
            if (actorId != null && actorLookup.containsKey(actorId)) {
              log['_resolved_actor'] = actorLookup[actorId];
            }
          }
        }
        return logs;
      }
    }
    return const [];
  }

  /// Fetch single car details from GET /cars/{id}
  Future<Map<String, dynamic>?> fetchCarDetail(String carId) async {
    final cleanId = carId.trim();
    if (cleanId.isEmpty) return null;
    final response = await _dioClient.get('${ApiConfig.cars}/$cleanId');
    if (response.statusCode == 200 && response.data != null) {
      final body = response.data;
      if (body is Map) {
        final map = Map<String, dynamic>.from(body);
        final resolved = map['data'] is Map
            ? Map<String, dynamic>.from(map['data'] as Map)
            : (map['car'] is Map
                ? Map<String, dynamic>.from(map['car'] as Map)
                : map);
        debugPrint(
            '[CAR_LOG] DETAIL id=$cleanId keys=${resolved.keys.toList()}');
        final scalarSummary = resolved.entries
            .where((e) => e.value is! List && e.value is! Map)
            .map((e) => '${e.key}: ${e.value}')
            .join(', ');
        debugPrint('[CAR_LOG] DETAIL scalars={$scalarSummary}');
        for (final nestedKey in const [
          'pricing',
          'specifications',
          'technical_specifications',
          'owner',
          'brand',
          'model',
          'body_type',
          'color',
          'assigned_dealer',
          'gallery_images',
        ]) {
          if (resolved[nestedKey] != null) {
            debugPrint('[CAR_LOG] DETAIL $nestedKey=${resolved[nestedKey]}');
          }
        }
        return resolved;
      }
    }
    return null;
  }

  /// Fetch publishing dropdown options from GET /master/publishing-options
  Future<Map<String, dynamic>?> fetchPublishingOptions({
    bool forceRefresh = false,
  }) {
    return _cachedMasterCall<Map<String, dynamic>?>(
      'publishing_options',
      () async {
        final response =
            await _dioClient.get(ApiConfig.masterPublishingOptions);
        if (response.statusCode == 200 && response.data != null) {
          final body = response.data;
          if (body is Map) {
            final map = Map<String, dynamic>.from(body);
            final resolved = map['data'] is Map
                ? Map<String, dynamic>.from(map['data'] as Map)
                : map;
            debugPrint('[CAR_LOG] PUB_OPTIONS keys=${resolved.keys.toList()}');
            return resolved;
          }
        }
        return null;
      },
      forceRefresh: forceRefresh,
    );
  }

  /// Fetch unified cars metadata (fuel_types with transmission_type, technical_specifications, etc.)
  Future<Map<String, dynamic>?> fetchCarsMetaOptions({
    bool forceRefresh = false,
  }) {
    return _cachedMasterCall<Map<String, dynamic>?>(
      'cars_meta_options',
      () async {
        try {
          final results = await Future.wait([
            _dioClient.get(ApiConfig.carsMeta),
            _dioClient.get(ApiConfig.masterFuelTypes).catchError((_) => Response(
                  requestOptions:
                      RequestOptions(path: ApiConfig.masterFuelTypes),
                  statusCode: 500,
                )),
          ]);
          final metaRes = results[0];
          final fuelsRes = results[1];

          Map<String, dynamic>? resolved;
          if (metaRes.statusCode == 200 && metaRes.data is Map) {
            final map = Map<String, dynamic>.from(metaRes.data as Map);
            resolved = map['data'] is Map
                ? Map<String, dynamic>.from(map['data'] as Map)
                : map;
          }
          if (resolved != null &&
              fuelsRes.statusCode == 200 &&
              fuelsRes.data is Map) {
            final fMap = Map<String, dynamic>.from(fuelsRes.data as Map);
            final fullFuels = fMap['data'];
            if (fullFuels is List && fullFuels.isNotEmpty) {
              resolved['fuel_types'] = fullFuels;
            }
          }
          return resolved;
        } catch (e) {
          debugPrint('[CAR_LOG] META_OPTIONS error=$e');
        }
        return null;
      },
      forceRefresh: forceRefresh,
    );
  }

  String _normalizeMasterImageUrl(String rawImg) {
    final trimmed = rawImg.trim();
    if (trimmed.isEmpty || trimmed.toLowerCase() == 'null') return '';
    if (trimmed.startsWith('http://') || trimmed.startsWith('https://')) {
      return trimmed;
    }
    final cleaned = trimmed.startsWith('/') ? trimmed.substring(1) : trimmed;
    return '${ApiConfig.siteUrl}/$cleaned';
  }

  Future<List<Map<String, String>>> _fetchMasterItemsWithImages(
    String endpoint, {
    Map<String, dynamic>? queryParameters,
    required List<String> wrapperKeys,
    required List<String> idKeys,
    required List<String> nameKeys,
  }) {
    final qpKey = queryParameters == null || queryParameters.isEmpty
        ? ''
        : queryParameters.entries
            .map((e) => '${e.key}=${e.value}')
            .join('&');
    return _cachedMasterCall<List<Map<String, String>>>(
      'items:$endpoint?$qpKey',
      () async {
        final response =
            await _dioClient.get(endpoint, queryParameters: queryParameters);
        if (response.statusCode == 200 && response.data != null) {
          final body = response.data;
          dynamic rawList = body is List ? body : const [];
          if (body is Map) {
            for (final key in wrapperKeys) {
              if (body[key] is List) {
                rawList = body[key];
                break;
              }
            }
          }
          if (rawList is List) {
            final items = <Map<String, String>>[];
            final seen = <String>{};
            for (final item in rawList) {
              String id = '';
              String name = '';
              String image = '';
              if (item is String) {
                name = item.trim();
              } else if (item is Map) {
                final map = Map<String, dynamic>.from(item);
                for (final k in idKeys) {
                  final rawId = (map[k] ?? '').toString().trim();
                  if (rawId.isNotEmpty && rawId.toLowerCase() != 'null') {
                    id = rawId;
                    break;
                  }
                }
                for (final k in nameKeys) {
                  final rawName = (map[k] ?? '').toString().trim();
                  if (rawName.isNotEmpty && rawName.toLowerCase() != 'null') {
                    name = rawName;
                    break;
                  }
                }
                for (final key in const [
                  'image_url',
                  'logo_url',
                  'icon_url',
                  'image',
                  'logo',
                  'icon',
                  'thumb',
                ]) {
                  image = _normalizeMasterImageUrl((map[key] ?? '').toString());
                  if (image.isNotEmpty) break;
                }
              }
              if (name.isNotEmpty && seen.add(name.toLowerCase())) {
                items.add({'id': id, 'name': name, 'image': image});
              }
            }
            return items;
          }
        }
        return const [];
      },
    );
  }

  /// Create a master data item via POST /master-data/store
  Future<bool> _createMasterDataItem({
    required String type,
    required String name,
    String? imagePath,
    Map<String, dynamic>? extraFields,
  }) async {
    final cleanName = name.trim();
    if (cleanName.isEmpty) return false;

    final formMap = <String, dynamic>{
      'type': type,
      'name': cleanName,
    };

    if (extraFields != null) {
      extraFields.forEach((key, value) {
        if (value != null && value.toString().trim().isNotEmpty) {
          formMap[key] = value.toString().trim();
        }
      });
    }

    final cleanPath = (imagePath ?? '').trim();
    if (cleanPath.isNotEmpty &&
        !cleanPath.startsWith('http') &&
        cleanPath != 'logo.png' &&
        cleanPath != 'body_type.png' &&
        cleanPath != 'swatch.png') {
      final fileName = cleanPath.split(RegExp(r'[/\\]')).last;
      formMap['image'] =
          await MultipartFile.fromFile(cleanPath, filename: fileName);
    }

    final response = await _dioClient.post(
      ApiConfig.masterDataStore,
      data: FormData.fromMap(formMap),
    );

    final ok = response.statusCode == 200 || response.statusCode == 201;
    if (ok) invalidateMasterCache();
    return ok;
  }

  /// Create a new brand/manufacturer via POST /master/brands
  Future<bool> createMasterBrand({
    required String name,
    String? imagePath,
  }) async {
    final cleanName = name.trim();
    if (cleanName.isEmpty) return false;

    final formMap = <String, dynamic>{'name': cleanName};
    final cleanPath = (imagePath ?? '').trim();
    dynamic payload = formMap;
    if (cleanPath.isNotEmpty &&
        !cleanPath.startsWith('http') &&
        cleanPath != 'logo.png' &&
        cleanPath != 'body_type.png' &&
        cleanPath != 'swatch.png') {
      final fileName = cleanPath.split(RegExp(r'[/\\]')).last;
      formMap['image'] =
          await MultipartFile.fromFile(cleanPath, filename: fileName);
      payload = FormData.fromMap(formMap);
    }

    final response = await _dioClient.post(
      ApiConfig.masterBrands,
      data: payload,
    );
    return _isMasterMutationSuccess(response, 'Failed to add brand');
  }

  /// Create a new car model via POST /master/models
  Future<bool> createMasterModel({
    required String brandId,
    required String name,
  }) async {
    final cleanBrandId = brandId.trim();
    final cleanName = name.trim();
    if (cleanBrandId.isEmpty || cleanName.isEmpty) return false;
    final response = await _dioClient.post(
      ApiConfig.masterModels,
      data: {
        'brand_id': int.tryParse(cleanBrandId) ?? cleanBrandId,
        'name': cleanName,
      },
    );
    return _isMasterMutationSuccess(response, 'Failed to add model');
  }

  bool _isMasterMutationSuccess(dynamic response, String fallbackError) {
    if (response.statusCode == 200 || response.statusCode == 201) {
      if (response.data is Map) {
        final map = response.data as Map;
        if (map['status'] == false || map['success'] == false) {
          throw Exception(map['message']?.toString() ?? fallbackError);
        }
      }
      invalidateMasterCache();
      return true;
    }
    return false;
  }

  /// Update an existing brand/manufacturer via POST /fmc@1357admin/api/master-data/store
  Future<bool> updateMasterBrand({
    required String id,
    required String name,
    String? imagePath,
  }) {
    final cleanId = id.trim();
    if (cleanId.isEmpty) return Future.value(false);
    return _createMasterDataItem(
      type: 'brand',
      name: name,
      imagePath: imagePath,
      extraFields: {'id': cleanId},
    );
  }

  /// Create a new body type via POST /fmc@1357admin/api/master-data/store
  Future<bool> createMasterBodyType({
    required String name,
    String? imagePath,
  }) =>
      _createMasterDataItem(
        type: 'body_type',
        name: name,
        imagePath: imagePath,
      );

  /// Update an existing body type via POST /fmc@1357admin/api/master-data/store
  Future<bool> updateMasterBodyType({
    required String id,
    required String name,
    String? imagePath,
  }) {
    final cleanId = id.trim();
    if (cleanId.isEmpty) return Future.value(false);
    return _createMasterDataItem(
      type: 'body_type',
      name: name,
      imagePath: imagePath,
      extraFields: {'id': cleanId},
    );
  }

  /// Create a new exterior color via POST /fmc@1357admin/api/master-data/store
  Future<bool> createMasterColor({
    required String name,
    String? colorCode,
    String? imagePath,
  }) =>
      _createMasterDataItem(
        type: 'color',
        name: name,
        imagePath: imagePath,
        extraFields: {
          if (colorCode != null && colorCode.trim().isNotEmpty)
            'color_code': colorCode.trim(),
        },
      );

  /// Update an existing exterior color via POST /fmc@1357admin/api/master-data/store
  Future<bool> updateMasterColor({
    required String id,
    required String name,
    String? colorCode,
    String? imagePath,
  }) {
    final cleanId = id.trim();
    if (cleanId.isEmpty) return Future.value(false);
    return _createMasterDataItem(
      type: 'color',
      name: name,
      imagePath: imagePath,
      extraFields: {
        'id': cleanId,
        if (colorCode != null && colorCode.trim().isNotEmpty)
          'color_code': colorCode.trim(),
      },
    );
  }

  /// Create a new feature via POST /fmc@1357admin/api/master-data/store
  Future<bool> createMasterFeature({required String name}) =>
      _createMasterDataItem(
        type: 'feature',
        name: name,
      );

  /// Update an existing feature via POST /fmc@1357admin/api/master-data/store
  Future<bool> updateMasterFeature({
    required String id,
    required String name,
  }) {
    final cleanId = id.trim();
    if (cleanId.isEmpty) return Future.value(false);
    return _createMasterDataItem(
      type: 'feature',
      name: name,
      extraFields: {'id': cleanId},
    );
  }

  /// Create a new home section via POST /fmc@1357admin/api/master-data/store
  Future<bool> createMasterHomeSection({
    required String name,
    bool hasPriceTabs = false,
  }) =>
      _createMasterDataItem(
        type: 'home_panel',
        name: name,
        extraFields: {
          'panel_type': hasPriceTabs ? 'price_tabs' : 'default',
          'has_price_tabs': hasPriceTabs ? '1' : '0',
        },
      );

  /// Update an existing home section via POST /fmc@1357admin/api/master-data/store
  Future<bool> updateMasterHomeSection({
    required String id,
    required String name,
    bool hasPriceTabs = false,
  }) {
    final cleanId = id.trim();
    if (cleanId.isEmpty) return Future.value(false);
    return _createMasterDataItem(
      type: 'home_panel',
      name: name,
      extraFields: {
        'id': cleanId,
        'panel_type': hasPriceTabs ? 'price_tabs' : 'default',
        'has_price_tabs': hasPriceTabs ? '1' : '0',
      },
    );
  }

  /// Delete a master data item via POST /master-data/delete
  Future<bool> _deleteMasterDataItem({
    required String type,
    required String id,
  }) async {
    final cleanId = id.trim();
    if (cleanId.isEmpty) return false;

    final response = await _dioClient.post(
      ApiConfig.masterDataDelete,
      data: {
        'type': type,
        'table': type,
        'id': cleanId,
      },
    );

    final ok = response.statusCode == 200 || response.statusCode == 204;
    if (ok) invalidateMasterCache();
    return ok;
  }

  Future<bool> _deleteMasterResource(
    String endpoint,
    String id,
    String fallbackError,
  ) async {
    final cleanId = id.trim();
    if (cleanId.isEmpty) return false;
    final response = await _dioClient.delete('$endpoint/$cleanId');
    if (response.statusCode == 200 || response.statusCode == 204) {
      if (response.data is Map) {
        final map = response.data as Map;
        if (map['status'] == false || map['success'] == false) {
          throw Exception(map['message']?.toString() ?? fallbackError);
        }
      }
      invalidateMasterCache();
      return true;
    }
    return false;
  }

  /// Delete a brand/manufacturer via DELETE /master/brands/{id}
  Future<bool> deleteMasterBrand(String id) => _deleteMasterResource(
        ApiConfig.masterBrands,
        id,
        'Failed to delete brand',
      );

  /// Delete a car model via DELETE /master/models/{id}
  Future<bool> deleteMasterModel(String id) => _deleteMasterResource(
        ApiConfig.masterModels,
        id,
        'Failed to delete model',
      );

  /// Delete a body type via POST /fmc@1357admin/api/master-data/delete
  Future<bool> deleteMasterBodyType(String id) =>
      _deleteMasterDataItem(type: 'body_type', id: id);

  /// Delete an exterior color via POST /fmc@1357admin/api/master-data/delete
  Future<bool> deleteMasterColor(String id) =>
      _deleteMasterDataItem(type: 'color', id: id);

  /// Delete a feature via POST /fmc@1357admin/api/master-data/delete
  Future<bool> deleteMasterFeature(String id) =>
      _deleteMasterDataItem(type: 'feature', id: id);

  /// Delete a home section via POST /fmc@1357admin/api/master-data/delete
  Future<bool> deleteMasterHomeSection(String id) =>
      _deleteMasterDataItem(type: 'car_home_panel', id: id);

  /// Fetch master brands/manufacturers with IDs from GET /master/brands
  Future<List<Map<String, String>>> fetchMasterBrandsWithIds() =>
      _fetchMasterItemsWithImages(
        ApiConfig.masterBrands,
        wrapperKeys: const ['data', 'brands', 'manufacturers'],
        idKeys: const ['id', 'brand_id'],
        nameKeys: const [
          'name',
          'brand_name',
          'manufacturer_name',
          'title',
          'label',
        ],
      );

  /// Fetch master brands/manufacturers from GET /master/brands
  Future<List<String>> fetchMasterBrands() async {
    final items = await fetchMasterBrandsWithIds();
    return items
        .map((e) => e['name'] ?? '')
        .where((e) => e.isNotEmpty)
        .toList();
  }

  /// Fetch master models with IDs from GET /master/models?brand_id={id}
  Future<List<Map<String, String>>> fetchMasterModelsWithIds({
    required String brandId,
  }) =>
      _fetchMasterItemsWithImages(
        ApiConfig.masterModels,
        queryParameters: {'brand_id': brandId.trim()},
        wrapperKeys: const ['data', 'models'],
        idKeys: const ['id', 'model_id'],
        nameKeys: const ['name', 'model_name', 'title', 'label'],
      );

  /// Fetch master models for a brand from GET /master/models?brand_id={id}
  Future<List<String>> fetchMasterModels({required String brandId}) =>
      _fetchMasterNameList(
        ApiConfig.masterModels,
        queryParameters: {'brand_id': brandId.trim()},
        wrapperKeys: const ['data', 'models'],
        nameKeys: const ['name', 'model_name', 'title', 'label'],
      );

  /// Fetch master body types with images from GET /master/body-types
  Future<List<Map<String, String>>> fetchMasterBodyTypesWithImages() =>
      _fetchMasterItemsWithImages(
        ApiConfig.masterBodyTypes,
        wrapperKeys: const ['data', 'body_types', 'bodyTypes'],
        idKeys: const ['id', 'body_type_id'],
        nameKeys: const [
          'name',
          'body_type_name',
          'body_type',
          'title',
          'label'
        ],
      );

  /// Fetch master body types from GET /master/body-types
  Future<List<String>> fetchMasterBodyTypes() => _fetchMasterNameList(
        ApiConfig.masterBodyTypes,
        wrapperKeys: const ['data', 'body_types', 'bodyTypes'],
        nameKeys: const [
          'name',
          'body_type_name',
          'body_type',
          'title',
          'label'
        ],
      );

  /// Fetch master vehicle features with IDs from GET /master/features
  Future<List<Map<String, String>>> fetchMasterFeaturesWithIds() =>
      _fetchMasterItemsWithImages(
        ApiConfig.masterFeatures,
        wrapperKeys: const ['data', 'features'],
        idKeys: const ['id', 'feature_id'],
        nameKeys: const ['name', 'feature_name', 'title', 'label'],
      );

  /// Fetch master vehicle features from GET /master/features
  Future<List<String>> fetchMasterFeatures() => _fetchMasterNameList(
        ApiConfig.masterFeatures,
        wrapperKeys: const ['data', 'features'],
        nameKeys: const ['name', 'feature_name', 'title', 'label'],
      );

  Future<List<String>> _fetchMasterNameList(
    String endpoint, {
    Map<String, dynamic>? queryParameters,
    required List<String> wrapperKeys,
    required List<String> nameKeys,
  }) async {
    final response =
        await _dioClient.get(endpoint, queryParameters: queryParameters);
    if (response.statusCode == 200 && response.data != null) {
      final body = response.data;
      dynamic rawList = body is List ? body : const [];
      if (body is Map) {
        for (final key in wrapperKeys) {
          if (body[key] is List) {
            rawList = body[key];
            break;
          }
        }
      }
      if (rawList is List) {
        final items = <String>[];
        for (final item in rawList) {
          String name = '';
          if (item is String) {
            name = item.trim();
          } else if (item is Map) {
            final map = Map<String, dynamic>.from(item);
            for (final key in nameKeys) {
              final v = map[key]?.toString().trim() ?? '';
              if (v.isNotEmpty) {
                name = v;
                break;
              }
            }
          }
          if (name.isNotEmpty && !items.contains(name)) {
            items.add(name);
          }
        }
        return items;
      }
    }
    return const [];
  }

  /// Fetch master exterior colors from GET /master/colors
  Future<List<Map<String, String>>> fetchMasterColors() {
    return _cachedMasterCall<List<Map<String, String>>>(
      'master_colors',
      () async {
        final response = await _dioClient.get(ApiConfig.masterColors);
        if (response.statusCode == 200 && response.data != null) {
          final body = response.data;
          final rawList = body is List
              ? body
              : (body is Map
                  ? (body['data'] ?? body['colors'] ?? const [])
                  : const []);
          if (rawList is List) {
            final colors = <Map<String, String>>[];
            final seen = <String>{};
            for (final item in rawList) {
              String id = '';
              String name = '';
              String hex = '';
              if (item is String) {
                name = item.trim();
              } else if (item is Map) {
                final map = Map<String, dynamic>.from(item);
                id = (map['id'] ?? map['color_id'] ?? '').toString().trim();
                name = (map['name'] ??
                        map['color_name'] ??
                        map['title'] ??
                        map['label'] ??
                        '')
                    .toString()
                    .trim();
                hex = (map['hex_code'] ??
                        map['hex'] ??
                        map['color_code'] ??
                        map['code'] ??
                        '')
                    .toString()
                    .trim();
              }
              if (name.isNotEmpty && seen.add(name.toLowerCase())) {
                colors.add({'id': id, 'name': name, 'hex': hex});
              }
            }
            return colors;
          }
        }
        return const [];
      },
    );
  }

  /// Fetch master RTO rules and states from GET /master/rto-rules
  Future<Map<String, dynamic>> fetchMasterRtoRulesData() {
    return _cachedMasterCall<Map<String, dynamic>>(
      'master_rto_rules',
      () async {
        final response = await _dioClient.get(ApiConfig.masterRtoRules);
        if (response.statusCode == 200 && response.data != null) {
          final body = response.data;
          final Map<String, dynamic>? rootMap =
              body is Map ? Map<String, dynamic>.from(body) : null;
          final Map<String, dynamic>? dataMap =
              rootMap != null && rootMap['data'] is Map
                  ? Map<String, dynamic>.from(rootMap['data'] as Map)
                  : null;

          dynamic rawRules = body is List ? body : const [];
          if (rootMap != null) {
            if (rootMap['rto_rules'] is List) {
              rawRules = rootMap['rto_rules'];
            } else if (rootMap['rules'] is List) {
              rawRules = rootMap['rules'];
            } else if (rootMap['data'] is List) {
              rawRules = rootMap['data'];
            } else if (dataMap != null) {
              rawRules = dataMap['rto_rules'] ??
                  dataMap['rules'] ??
                  dataMap['items'] ??
                  const [];
            }
          }

          final rules = <Map<String, dynamic>>[];
          if (rawRules is List) {
            for (final item in rawRules) {
              if (item is Map) {
                final map = Map<String, dynamic>.from(item);
                final state = (map['state'] ??
                        map['state_name'] ??
                        map['rto_state'] ??
                        map['name'] ??
                        '')
                    .toString()
                    .trim();
                final maxPrice = (map['max_price'] ??
                        map['maxPrice'] ??
                        map['max_amount'] ??
                        map['price_limit'] ??
                        '0')
                    .toString()
                    .trim();
                final pct = (map['percentage'] ??
                        map['rate'] ??
                        map['tax_percentage'] ??
                        map['rto_percentage'] ??
                        '0')
                    .toString()
                    .trim();
                if (state.isNotEmpty) {
                  rules.add({
                    'state': state,
                    'maxPrice': maxPrice,
                    'percentage': pct,
                  });
                }
              }
            }
          }

          final dynamic rawStates = rootMap?['states'] ??
              rootMap?['state_list'] ??
              dataMap?['states'] ??
              dataMap?['state_list'];
          final states = <String>[];
          if (rawStates is List) {
            for (final item in rawStates) {
              String s = '';
              if (item is String) {
                s = item.trim();
              } else if (item is Map) {
                final map = Map<String, dynamic>.from(item);
                s = (map['name'] ??
                        map['state_name'] ??
                        map['state'] ??
                        map['label'] ??
                        map['title'] ??
                        '')
                    .toString()
                    .trim();
              }
              if (s.isNotEmpty &&
                  !states.any((e) => e.toLowerCase() == s.toLowerCase())) {
                states.add(s);
              }
            }
          }

          return {'rules': rules, 'states': states};
        }
        return const {'rules': <Map<String, dynamic>>[], 'states': <String>[]};
      },
    );
  }

  /// Fetch master RTO rules from GET /master/rto-rules
  Future<List<Map<String, dynamic>>> fetchMasterRtoRules() async {
    final data = await fetchMasterRtoRulesData();
    return List<Map<String, dynamic>>.from(data['rules'] as List? ?? const []);
  }

  /// Fetch master TCS rules from GET /master/tcs-rules
  Future<List<Map<String, dynamic>>> fetchMasterTcsRules() {
    return _cachedMasterCall<List<Map<String, dynamic>>>(
      'master_tcs_rules',
      () async {
        final response = await _dioClient.get(ApiConfig.masterTcsRules);
        if (response.statusCode == 200 && response.data != null) {
          final body = response.data;
          final rawList = body is List
              ? body
              : (body is Map
                  ? (body['data'] ??
                      body['tcs_rules'] ??
                      body['rules'] ??
                      const [])
                  : const []);
          if (rawList is List) {
            final rules = <Map<String, dynamic>>[];
            for (final item in rawList) {
              if (item is Map) {
                final map = Map<String, dynamic>.from(item);
                final abovePrice = (map['above_price'] ??
                        map['abovePrice'] ??
                        map['min_price'] ??
                        map['threshold'] ??
                        map['price'] ??
                        '')
                    .toString()
                    .trim();
                final pct = (map['percentage'] ??
                        map['rate'] ??
                        map['tax_percentage'] ??
                        map['tcs_percentage'] ??
                        '0')
                    .toString()
                    .trim();
                if (abovePrice.isNotEmpty) {
                  rules.add({
                    'abovePrice': abovePrice,
                    'percentage': pct,
                  });
                }
              }
            }
            return rules;
          }
        }
        return const [];
      },
    );
  }

  /// Fetch master home sections from GET /master/home-sections
  Future<List<Map<String, dynamic>>> fetchMasterHomeSections() async {
    final response = await _dioClient.get(ApiConfig.masterHomeSections);
    if (response.statusCode == 200 && response.data != null) {
      final body = response.data;
      final rawList = body is List
          ? body
          : (body is Map
              ? (body['data'] ??
                  body['home_sections'] ??
                  body['sections'] ??
                  const [])
              : const []);
      if (rawList is List) {
        final sections = <Map<String, dynamic>>[];
        final seen = <String>{};
        for (final item in rawList) {
          String id = '';
          String name = '';
          bool hasPriceTabs = false;
          if (item is String) {
            name = item.trim();
          } else if (item is Map) {
            final map = Map<String, dynamic>.from(item);
            id = (map['id'] ?? map['section_id'] ?? '').toString().trim();
            name = (map['name'] ??
                    map['section_name'] ??
                    map['title'] ??
                    map['label'] ??
                    '')
                .toString()
                .trim();
            final rawTabs = map['has_price_tabs'] ??
                map['hasPriceTabs'] ??
                map['price_tabs'];
            hasPriceTabs = rawTabs == true ||
                rawTabs == 1 ||
                rawTabs?.toString().toLowerCase() == 'true';
          }
          if (name.isNotEmpty && seen.add(name.toLowerCase())) {
            sections
                .add({'id': id, 'name': name, 'hasPriceTabs': hasPriceTabs});
          }
        }
        return sections;
      }
    }
    return const [];
  }

  /// Add a newly created vehicle to the inventory store
  void addVehicle(InventoryVehicle vehicle) {
    _vehicles.insert(0, vehicle);
    notifyListeners();
  }

  /// Delete a vehicle from the inventory store
  void deleteVehicle(String id) {
    _vehicles.removeWhere((v) => v.id == id);
    notifyListeners();
  }

  /// Delete a vehicle via DELETE /api/admin/cars/{id}
  Future<bool> deleteVehicleById(String carId, {String? localId}) async {
    final cleanId = carId.trim();
    if (cleanId.isEmpty) return false;

    final response = await _dioClient.delete('${ApiConfig.cars}/$cleanId');
    if (response.statusCode == 200 || response.statusCode == 204) {
      _vehicles.removeWhere(
        (v) =>
            v.apiId == cleanId ||
            v.id == cleanId ||
            (localId != null && v.id == localId),
      );
      notifyListeners();
      return true;
    }
    return false;
  }

  /// Toggle a car field ('status', 'visibility', or 'car_status') via
  /// POST /api/admin/cars/{id}/toggle-field.
  Future<String?> toggleVehicleField({
    required String carId,
    String field = 'status',
    String? currentValue,
    String? targetValue,
  }) async {
    final cleanId = carId.trim();
    if (cleanId.isEmpty) return null;

    final payload = <String, dynamic>{'field': field};
    if (targetValue != null && targetValue.trim().isNotEmpty) {
      payload['value'] = targetValue.trim().toLowerCase();
    }

    final response = await _dioClient.post(
      ApiConfig.carToggleField(cleanId),
      data: payload,
    );

    if (response.statusCode == 200 || response.statusCode == 201) {
      final fieldLower = field.toLowerCase();
      final isVisibility = fieldLower == 'visibility';
      final isCarStatus =
          fieldLower == 'car_status' || fieldLower == 'availability';
      String? resolvedValue;
      final body = response.data;
      if (body is Map) {
        final map = Map<String, dynamic>.from(body);
        final nested = map['data'] is Map
            ? Map<String, dynamic>.from(map['data'] as Map)
            : (map['car'] is Map
                ? Map<String, dynamic>.from(map['car'] as Map)
                : map);

        if (isVisibility) {
          final rawVis = nested['visibility'] ??
              nested['value'] ??
              map['visibility'] ??
              map['value'] ??
              nested['is_public'];
          if (rawVis != null) {
            final s = rawVis.toString().trim().toLowerCase();
            if (s == '0' || s == 'false' || s == 'private') {
              resolvedValue = 'Private';
            } else if (s == '1' || s == 'true' || s == 'public') {
              resolvedValue = 'Public';
            }
          }
        } else if (isCarStatus) {
          final rawAvail = nested['car_status'] ??
              nested['availability'] ??
              nested['value'] ??
              map['car_status'] ??
              map['availability'] ??
              map['value'];
          if (rawAvail != null) {
            final s = rawAvail.toString().trim().toLowerCase();
            if (s.isNotEmpty && s != 'null') {
              resolvedValue = s[0].toUpperCase() + s.substring(1);
            }
          }
        } else {
          final label = (nested['status_label'] ?? map['status_label'])
              ?.toString()
              .trim();
          if (label != null &&
              label.isNotEmpty &&
              label.toLowerCase() != 'null') {
            resolvedValue =
                label[0].toUpperCase() + label.substring(1).toLowerCase();
          } else {
            final rawVal = nested['status'] ??
                nested['value'] ??
                map['status'] ??
                map['value'] ??
                nested['is_active'];
            if (rawVal != null) {
              final s = rawVal.toString().trim().toLowerCase();
              if (s == '0' || s == 'false' || s == 'inactive') {
                resolvedValue = 'Inactive';
              } else if (s == '1' ||
                  s == 'true' ||
                  s == 'active' ||
                  s == 'published') {
                resolvedValue = 'Published';
              }
            }
          }
        }
      }

      if (isVisibility) {
        resolvedValue ??= (currentValue ?? '').toLowerCase() == 'private'
            ? 'Public'
            : 'Private';
      } else if (isCarStatus) {
        if (resolvedValue == null) {
          final curr = (currentValue ?? '').trim().toLowerCase();
          if (curr == 'available') {
            resolvedValue = 'Sold';
          } else if (curr == 'sold') {
            resolvedValue = 'Upcoming';
          } else {
            resolvedValue = 'Available';
          }
        }
      } else {
        resolvedValue ??= (currentValue ?? '').toLowerCase() == 'inactive'
            ? 'Published'
            : 'Inactive';
      }

      final idx = _vehicles.indexWhere(
        (v) => v.apiId == cleanId || v.id == cleanId,
      );
      if (idx != -1) {
        _vehicles[idx] = isVisibility
            ? _vehicles[idx].copyWith(visibility: resolvedValue)
            : (isCarStatus
                ? _vehicles[idx].copyWith(availability: resolvedValue)
                : _vehicles[idx].copyWith(status: resolvedValue));
        notifyListeners();
      }
      return resolvedValue;
    }

    throw Exception("Failed to update vehicle field (${response.statusCode})");
  }

  /// Assign a vehicle to a dealer/staff member via POST /api/admin/cars/{id}/assign
  Future<bool> assignCar({
    required String carId,
    int? assignedTo,
  }) async {
    final cleanId = carId.trim();
    if (cleanId.isEmpty) return false;
    final res = await _dioClient.post(
      ApiConfig.carAssign(cleanId),
      data: {'assigned_to': assignedTo},
    );
    if (res.statusCode == 200 || res.statusCode == 201) {
      if (res.data is Map && res.data['success'] == false) {
        throw Exception(
            res.data['message']?.toString() ?? 'Failed to assign vehicle');
      }
      return true;
    }
    return false;
  }

  /// Verify RC and fetch vehicle details via POST /api/admin/cars/verify-rc (with public fallback)
  Future<Map<String, dynamic>?> verifyRcDetails(String rcNumber) async {
    final cleanRc = rcNumber.trim().toUpperCase();
    if (cleanRc.isEmpty) return null;

    final payload = {
      'rc_number': cleanRc,
      'registration_number': cleanRc,
    };

    Response response;
    try {
      response = await _dioClient.post(ApiConfig.carsVerifyRc, data: payload);
    } catch (_) {
      response = await _dioClient.post(
        '${ApiConfig.siteUrl}/api/vehicle/verify-rc',
        data: payload,
      );
    }

    if (response.statusCode == 200 && response.data != null) {
      final body = response.data;
      if (body is Map) {
        final inner =
            body['data'] ?? body['vehicle'] ?? body['rc_data'] ?? body;
        if (inner is Map) {
          return Map<String, dynamic>.from(inner);
        }
      }
    }
    return null;
  }

  /// Extract newly created car ID from POST /api/admin/cars response body.
  String? _extractCarIdFromResponse(dynamic body) {
    if (body is! Map) return null;
    final dataMap = body['data'] is Map ? body['data'] as Map : null;
    final candidates = <Map>[
      body,
      if (dataMap != null) dataMap,
      if (dataMap?['car'] is Map) dataMap!['car'] as Map,
      if (dataMap?['vehicle'] is Map) dataMap!['vehicle'] as Map,
      if (body['car'] is Map) body['car'] as Map,
      if (body['vehicle'] is Map) body['vehicle'] as Map,
      if (body['item'] is Map) body['item'] as Map,
    ];
    for (final m in candidates) {
      for (final key in const ['id', 'car_id', 'vehicle_id']) {
        final val = m[key]?.toString().trim() ?? '';
        if (val.isNotEmpty && val.toLowerCase() != 'null' && val != '0') {
          return val;
        }
      }
    }
    return null;
  }

  Future<void> _attachThumbnailFromPaths(
    Map<String, dynamic> fields,
    List<String> imagePaths,
  ) async {
    if (fields.containsKey('thumb_image')) return;
    for (final path in imagePaths) {
      final cleanPath = path.trim();
      if (cleanPath.isEmpty ||
          cleanPath.startsWith('http') ||
          cleanPath.startsWith('assets/')) {
        continue;
      }
      final fileName = cleanPath.split(RegExp(r'[/\\]')).last;
      fields['thumb_image'] =
          await MultipartFile.fromFile(cleanPath, filename: fileName);
      break;
    }
  }

  Future<List<MultipartFile>> _buildLocalImageFiles(
    List<String> imagePaths,
  ) async {
    final files = <MultipartFile>[];
    for (final path in imagePaths) {
      final cleanPath = path.trim();
      if (cleanPath.isEmpty ||
          cleanPath.startsWith('http') ||
          cleanPath.startsWith('assets/')) {
        continue;
      }
      final fileName = cleanPath.split(RegExp(r'[/\\]')).last;
      files.add(await MultipartFile.fromFile(cleanPath, filename: fileName));
    }
    return files;
  }

  /// Delete a single car gallery photo via DELETE /api/admin/cars/gallery/{id}
  Future<bool> deleteCarGalleryImage(String imageId) async {
    final cleanId = imageId.trim();
    if (cleanId.isEmpty) return false;
    try {
      final response = await _dioClient.delete(
        ApiConfig.carGalleryImageDelete(cleanId),
      );
      debugPrint(
          '[CAR_LOG] GALLERY_DELETE id=$cleanId status=${response.statusCode} data=${response.data}');
      return response.statusCode == 200 ||
          response.statusCode == 201 ||
          response.statusCode == 204;
    } catch (e) {
      debugPrint('[CAR_LOG] GALLERY_DELETE_ERR id=$cleanId error=$e');
      final msg = e.toString().toLowerCase();
      if (msg.contains('404') || msg.contains('not found')) {
        return true;
      }
      rethrow;
    }
  }

  /// Upload gallery photos via POST /api/admin/cars/{id}/gallery
  Future<bool> uploadCarGallery({
    required String carId,
    required List<String> imagePaths,
  }) async {
    final cleanId = carId.trim();
    if (cleanId.isEmpty) return false;

    final files = await _buildLocalImageFiles(imagePaths);
    debugPrint('[CAR_LOG] GALLERY id=$cleanId localFiles=${files.length}');
    if (files.isEmpty) return true;

    for (final file in files) {
      try {
        final response = await _dioClient.post(
          ApiConfig.carGallery(cleanId),
          data: FormData.fromMap({'image': file}),
        );
        debugPrint(
            '[CAR_LOG] GALLERY status=${response.statusCode} data=${response.data}');
        if (response.statusCode != 200 &&
            response.statusCode != 201 &&
            response.statusCode != 302) {
          return false;
        }
      } catch (e) {
        debugPrint('[CAR_LOG] GALLERY_ERR id=$cleanId error=$e');
        rethrow;
      }
    }

    return true;
  }

  /// Export selected (single/multiple) or all vehicles via POST /api/admin/cars/export.
  /// Returns a downloadable URL (or `file://` path if raw bytes are returned).
  Future<String?> exportCars({
    List<String>? ids,
    String? vehicleType,
    String? search,
  }) async {
    final selected = ids ??
        vehicles
            .where((v) => v.isSelected)
            .map((v) => v.id.trim())
            .where((id) => id.isNotEmpty)
            .toList();

    final payload = <String, dynamic>{
      if (selected.isNotEmpty) ...{
        'ids': selected,
        'car_ids': selected,
      },
      if (vehicleType != null && vehicleType.trim().isNotEmpty)
        'vehicle_type': vehicleType.trim(),
      if (search != null && search.trim().isNotEmpty) 'search': search.trim(),
    };

    final response = await _dioClient.post(
      ApiConfig.carsExport,
      data: payload.isNotEmpty ? payload : null,
      options: Options(responseType: ResponseType.bytes),
    );

    if (response.statusCode != 200 || response.data == null) {
      throw Exception('Export failed (${response.statusCode})');
    }

    final bytes = response.data is List<int>
        ? response.data as List<int>
        : <int>[];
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
        'cars_export_${DateTime.now().millisecondsSinceEpoch}.$ext';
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

  /// Create a new vehicle via POST /api/admin/cars, then upload gallery photos
  /// via POST /api/admin/cars/{id}/gallery when an ID is returned.
  Future<bool> createVehicle({
    required Map<String, dynamic> fields,
    List<String> imagePaths = const [],
  }) async {
    final payloadFields = Map<String, dynamic>.from(fields);
    await _attachThumbnailFromPaths(payloadFields, imagePaths);

    final res = await _submitVehicle(
      endpoint: ApiConfig.cars,
      fields: payloadFields,
    );
    if (!res.ok) return false;

    final createdId = res.carId;
    if (createdId != null && imagePaths.isNotEmpty) {
      return await uploadCarGallery(
        carId: createdId,
        imagePaths: imagePaths,
      );
    }
    return true;
  }

  /// Update an existing vehicle via POST /fmc@1357admin/cars/{id} (with safe
  /// fallback to /api/admin/cars/{id}), then upload newly picked gallery photos
  /// via POST /api/admin/cars/{id}/gallery.
  Future<bool> updateVehicle({
    required String carId,
    required Map<String, dynamic> fields,
    List<String> imagePaths = const [],
    List<String> deletedGalleryImageIds = const [],
    bool replaceThumbnail = true,
  }) async {
    final cleanId = carId.trim();
    if (cleanId.isEmpty) return false;

    for (final imgId in deletedGalleryImageIds) {
      final ok = await deleteCarGalleryImage(imgId);
      if (!ok) return false;
    }

    Future<bool> submitEndpoint(
      String endpoint, {
      bool putOverride = false,
    }) async {
      final payloadFields = Map<String, dynamic>.from(fields);
      if (putOverride) payloadFields['_method'] = 'PUT';
      if (replaceThumbnail) {
        await _attachThumbnailFromPaths(payloadFields, imagePaths);
      }
      return (await _submitVehicle(
        endpoint: endpoint,
        fields: payloadFields,
      ))
          .ok;
    }

    Future<bool> submitWithPutFallback(String endpoint) async {
      try {
        return await submitEndpoint(endpoint);
      } catch (e) {
        final msg = e.toString().toLowerCase();
        if (msg.contains('405') || msg.contains('method not allowed')) {
          return await submitEndpoint(endpoint, putOverride: true);
        }
        rethrow;
      }
    }

    final updated = await submitWithPutFallback('${ApiConfig.cars}/$cleanId');

    if (!updated) return false;
    return await uploadCarGallery(carId: cleanId, imagePaths: imagePaths);
  }

  Future<({bool ok, String? carId})> _submitVehicle({
    required String endpoint,
    required Map<String, dynamic> fields,
  }) async {
    final formMap = <String, dynamic>{};
    fields.forEach((key, value) {
      if (value is MultipartFile) {
        formMap[key] = value;
      } else if (value is List) {
        if (value.every((e) => e is MultipartFile)) {
          if (value.isNotEmpty) formMap[key] = value;
        } else {
          final cleaned = value
              .map((e) => e?.toString().trim() ?? '')
              .where((e) => e.isNotEmpty)
              .toList();
          if (cleaned.isNotEmpty) {
            formMap[key] = cleaned;
          }
        }
      } else if (value != null && value.toString().trim().isNotEmpty) {
        formMap[key] = value.toString().trim();
      }
    });

    debugPrint(
        '[CAR_LOG] SUBMIT endpoint=$endpoint keys=${formMap.keys.toList()} location=${formMap['location']} location_id=${formMap['location_id']} assigned_dealer_id=${formMap['assigned_dealer_id']}');
    try {
      final response = await _dioClient.post(
        endpoint,
        data: FormData.fromMap(formMap),
      );
      debugPrint(
          '[CAR_LOG] SUBMIT endpoint=$endpoint status=${response.statusCode} data=${response.data}');

      final dataStr = response.data is String ? response.data as String : '';
      final lowerBody = dataStr.toLowerCase();
      final realUriStr = response.realUri.toString().toLowerCase();
      final isHtmlResponse =
          lowerBody.contains('<!doctype') || lowerBody.contains('<html');
      final isLoginRedirect = realUriStr.contains('/login');

      final ok = !isHtmlResponse &&
          !isLoginRedirect &&
          (response.statusCode == 200 ||
              response.statusCode == 201 ||
              response.statusCode == 302);
      return (
        ok: ok,
        carId: ok ? _extractCarIdFromResponse(response.data) : null,
      );
    } catch (e) {
      debugPrint('[CAR_LOG] SUBMIT_ERR endpoint=$endpoint error=$e');
      rethrow;
    }
  }

  /// Delete an owner-listed car via DELETE /api/admin/cars/{id}
  Future<bool> deleteOwnerListedCar(String id) async {
    final cleanId = id.replaceAll('#', '').trim();
    if (cleanId.isEmpty) return false;
    final ok = await _deleteMasterResource(
      ApiConfig.cars,
      cleanId,
      'Failed to delete car',
    );
    if (ok) {
      _ownerListedCars.removeWhere((v) => v.id == id || v.id == cleanId);
      if (_ownerListedTotal > 0) _ownerListedTotal--;
      notifyListeners();
    }
    return ok;
  }

  /// Toggle selection state
  void toggleVehicleSelection(InventoryVehicle vehicle, bool isSelected) {
    vehicle.isSelected = isSelected;
    notifyListeners();
  }

  /// Clear all selections
  void clearSelection() {
    for (final v in _vehicles) {
      v.isSelected = false;
    }
    notifyListeners();
  }

  /// Count of selected vehicles
  int get selectedCount => _vehicles.where((v) => v.isSelected).length;
}
