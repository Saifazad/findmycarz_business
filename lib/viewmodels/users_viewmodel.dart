import 'package:flutter/material.dart';
import '../core/constants/api_config.dart';
import '../core/network/dio_client.dart';
import '../models/administrator_model.dart';
import '../models/crm_hierarchy_model.dart';
import '../models/registered_user_model.dart';

class UsersViewModel extends ChangeNotifier {
  final DioClient _dioClient = DioClient();

  bool _isLoadingHierarchy = false;
  String? _hierarchyError;
  List<CrmHierarchyNode> _hierarchyNodes = [];
  int _hierarchyRequestId = 0;
  final Map<int, String> _cachedAdminImages = {};
  final Map<int, String> _cachedAdminLocations = {};

  bool get isLoadingHierarchy => _isLoadingHierarchy;
  String? get hierarchyError => _hierarchyError;
  List<CrmHierarchyNode> get hierarchyNodes =>
      List.unmodifiable(_hierarchyNodes);

  /// Fetch CRM Role Hierarchy & Lead Assignments from
  /// GET /api/admin/users/meta/hierarchy?tab=crm
  Future<void> fetchCrmHierarchy() async {
    final requestId = ++_hierarchyRequestId;
    _isLoadingHierarchy = true;
    _hierarchyError = null;
    notifyListeners();

    try {
      final response = await _dioClient.get(
        ApiConfig.usersHierarchy,
        queryParameters: {'tab': 'crm'},
      );

      if (_hierarchyRequestId != requestId) return;

      if (response.statusCode == 200 && response.data != null) {
        var nodes = CrmHierarchyNode.parseListResponse(response.data);
        if (_cachedAdminImages.isNotEmpty || _cachedAdminLocations.isNotEmpty) {
          nodes = CrmHierarchyNode.applyAdminMetadata(
            nodes,
            imageByAdminId: _cachedAdminImages,
            locationByAdminId: _cachedAdminLocations,
          );
        }
        _hierarchyNodes = nodes;
        if (response.data is Map) {
          final map = response.data as Map;
          debugPrint('[CRM_HIERARCHY] top keys=${map.keys.toList()}');
          final rawH = map['hierarchy'] ?? map['data'];
          if (rawH is List && rawH.isNotEmpty && rawH.first is Map) {
            final first = rawH.first as Map;
            debugPrint('[CRM_HIERARCHY] node0 keys=${first.keys.toList()}');
            final admins = first['administrators'];
            if (admins is List && admins.isNotEmpty && admins.first is Map) {
              debugPrint(
                  '[CRM_HIERARCHY] admin0 keys=${(admins.first as Map).keys.toList()}');
            }
            final kids = first['children'];
            if (kids is List && kids.isNotEmpty && kids.first is Map) {
              debugPrint(
                  '[CRM_HIERARCHY] child0 keys=${(kids.first as Map).keys.toList()}');
            }
          }
        }
      } else {
        _hierarchyError = 'Unable to load hierarchy (${response.statusCode})';
      }
    } catch (e) {
      if (_hierarchyRequestId == requestId) {
        _hierarchyError = e.toString().replaceFirst('Exception: ', '');
      }
    } finally {
      if (_hierarchyRequestId == requestId) {
        _isLoadingHierarchy = false;
        notifyListeners();
        if (_hierarchyError == null && _hierarchyNodes.isNotEmpty) {
          _populateAdminImagesFromList(requestId);
        }
      }
    }
  }

  /// Map profile images & locations (city/state) from GET /api/admin/administrators
  /// by admin ID because /users/meta/hierarchy?tab=crm omits those fields.
  Future<void> _populateAdminImagesFromList(int requestId) async {
    final neededIds = CrmHierarchyNode.collectMemberIds(_hierarchyNodes);
    if (neededIds.isEmpty) return;

    final imageMap = <int, String>{};
    final locationMap = <int, String>{};
    final seenIds = <int>{};
    try {
      int page = 1;
      int lastPage = 1;
      const int maxPages = 15;

      do {
        final response = await _dioClient.get(
          ApiConfig.administrators,
          queryParameters: {'page': page, 'per_page': 100},
        );
        if (_hierarchyRequestId != requestId) return;
        if (response.statusCode != 200 || response.data == null) break;

        if (response.data is Map && (response.data as Map)['data'] is List) {
          final rawList = (response.data as Map)['data'] as List;
          if (page == 1 && rawList.isNotEmpty && rawList.first is Map) {
            debugPrint(
                '[ADMIN_LIST] item0 keys=${(rawList.first as Map).keys.toList()}');
          }
          for (final raw in rawList) {
            if (raw is Map &&
                (raw['full_name']?.toString().toLowerCase().contains('nitish') ??
                    false)) {
              final summary = raw.entries
                  .where((e) =>
                      !e.key.toString().contains('access') &&
                      !e.key.toString().contains('modular') &&
                      !e.key.toString().contains('permission'))
                  .map((e) => '${e.key}: ${e.value}')
                  .join(', ');
              debugPrint('[ADMIN_LIST] nitish={$summary}');
            }
          }
        }

        final parsed = AdministratorListResponse.fromJson(response.data);
        for (final item in parsed.data) {
          if (item.id <= 0) continue;
          seenIds.add(item.id);
          final normalizedImg = CrmHierarchyNode.normalizeImage(item.imageUrl);
          if (normalizedImg.isNotEmpty) {
            imageMap[item.id] = normalizedImg;
          }
          final formattedLoc =
              CrmHierarchyNode.formatLocation(item.city, item.state);
          if (formattedLoc.isNotEmpty) {
            locationMap[item.id] = formattedLoc;
          }
        }

        lastPage = parsed.pagination.lastPage;
        if (neededIds.every(seenIds.contains)) break;
        page++;
      } while (page <= lastPage && page <= maxPages);

      if (_hierarchyRequestId == requestId &&
          (imageMap.isNotEmpty || locationMap.isNotEmpty)) {
        if (imageMap.isNotEmpty) {
          _cachedAdminImages
            ..clear()
            ..addAll(imageMap);
        }
        if (locationMap.isNotEmpty) {
          _cachedAdminLocations
            ..clear()
            ..addAll(locationMap);
        }
        _hierarchyNodes = CrmHierarchyNode.applyAdminMetadata(
          _hierarchyNodes,
          imageByAdminId: imageMap,
          locationByAdminId: locationMap,
        );
        notifyListeners();
      }
    } catch (e) {
      debugPrint('[CRM_HIERARCHY] admin metadata lookup skipped: $e');
    }
  }

  /// Paginated fetch from GET /users
  Future<List<RegisteredUser>> fetchUsersPage({
    required int pageKey,
    required int pageSize,
    String searchQuery = "",
  }) async {
    final response = await _dioClient.get(
      ApiConfig.users,
      queryParameters: {
        'page': pageKey,
        'per_page': pageSize,
        if (searchQuery.trim().isNotEmpty) 'search': searchQuery.trim(),
      },
    );

    if (response.statusCode == 200 && response.data != null) {
      final body = response.data;
      dynamic rawList;
      if (body is List) {
        rawList = body;
      } else if (body is Map) {
        final usersNode = body['users'];
        final dataNode = body['data'];
        if (usersNode is Map && usersNode['data'] is List) {
          rawList = usersNode['data'];
        } else if (dataNode is Map && dataNode['data'] is List) {
          rawList = dataNode['data'];
        } else if (dataNode is List) {
          rawList = dataNode;
        } else if (usersNode is List) {
          rawList = usersNode;
        }
      }

      if (rawList is List) {
        final parsed = rawList
            .whereType<Map>()
            .map((e) => RegisteredUser.fromJson(Map<String, dynamic>.from(e)))
            .toList();

        if (searchQuery.trim().isNotEmpty) {
          final q = searchQuery.trim().toLowerCase();
          return parsed.where((u) {
            return u.id.toLowerCase().contains(q) ||
                u.name.toLowerCase().contains(q) ||
                u.email.toLowerCase().contains(q) ||
                u.phone.toLowerCase().contains(q) ||
                u.city.toLowerCase().contains(q) ||
                u.status.toLowerCase().contains(q);
          }).toList();
        }
        return parsed;
      }
    }
    return [];
  }

  /// Toggle user active/blocked status via POST /users/{id}/toggle-status
  Future<bool> toggleUserStatus(String id) async {
    final cleanId = id.trim();
    if (cleanId.isEmpty) return false;
    final response =
        await _dioClient.post('${ApiConfig.users}/$cleanId/toggle-status');
    if (response.statusCode == 200 || response.statusCode == 201) {
      if (response.data is Map && response.data['success'] == false) {
        throw Exception(
            response.data['message']?.toString() ?? 'Failed to update status');
      }
      return true;
    }
    return false;
  }

  /// Delete a registered user via DELETE /users/{id}
  Future<bool> deleteUser(String id) async {
    final cleanId = id.trim();
    if (cleanId.isEmpty) return false;
    final response = await _dioClient.delete('${ApiConfig.users}/$cleanId');
    if (response.statusCode == 200 || response.statusCode == 204) {
      if (response.data is Map && response.data['success'] == false) {
        throw Exception(
            response.data['message']?.toString() ?? 'Failed to delete user');
      }
      return true;
    }
    return false;
  }

  /// Fetch full user profile and owner-listed vehicles via GET /users/{id}
  Future<Map<String, dynamic>?> fetchUserDetail(String id) async {
    final cleanId = id.trim();
    if (cleanId.isEmpty) return null;
    try {
      final response = await _dioClient.get('${ApiConfig.users}/$cleanId');
      if (response.statusCode == 200 && response.data is Map) {
        final root = Map<String, dynamic>.from(response.data as Map);
        final data = root['data'] is Map
            ? Map<String, dynamic>.from(root['data'] as Map)
            : root;
        return data;
      }
    } catch (e) {
      debugPrint('Fetch User Detail Error: $e');
    }
    return null;
  }
}
