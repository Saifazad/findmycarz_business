import '../core/constants/api_config.dart';

class CrmHierarchyLead {
  final String id;
  final String leadCode;
  final String applicantName;
  final String phone;
  final String loanType;
  final String status;
  final String amountFormatted;
  final String carName;
  final String nextCallDate;
  final String remark;

  const CrmHierarchyLead({
    required this.id,
    required this.leadCode,
    required this.applicantName,
    this.phone = '',
    this.loanType = '',
    this.status = '',
    this.amountFormatted = '',
    this.carName = '',
    this.nextCallDate = '',
    this.remark = '',
  });

  static String _str(dynamic val) {
    if (val == null || val is Map || val is List) return '';
    final s = val.toString().trim();
    return (s.isEmpty || s.toLowerCase() == 'null') ? '' : s;
  }

  factory CrmHierarchyLead.fromJson(Map<String, dynamic> json) {
    final customer = json['customer'] is Map
        ? Map<String, dynamic>.from(json['customer'] as Map)
        : null;
    final vehicle = json['vehicle'] is Map
        ? Map<String, dynamic>.from(json['vehicle'] as Map)
        : (json['car'] is Map
            ? Map<String, dynamic>.from(json['car'] as Map)
            : null);
    final followup = json['latest_followup'] is Map
        ? Map<String, dynamic>.from(json['latest_followup'] as Map)
        : null;

    final rawId = _str(json['id']);
    final rawCode = _str(json['lead_id'] ?? json['lead_code'] ?? rawId);
    final code = rawCode.isNotEmpty && !rawCode.startsWith('#')
        ? '#$rawCode'
        : rawCode;

    final amountFmt = _str(
      json['disbursal_loan_amount_formatted'] ??
          json['required_loan_amount_formatted'] ??
          json['loan_amount_formatted'],
    );
    final rawAmt = _str(
      json['disbursal_loan_amount'] ??
          json['required_loan_amount'] ??
          json['amount'] ??
          json['loan_amount'],
    );

    return CrmHierarchyLead(
      id: rawId.isNotEmpty ? rawId : rawCode,
      leadCode: code,
      applicantName: _str(
        customer?['full_name'] ??
            json['applicant_name'] ??
            json['customer_name'] ??
            json['name'],
      ),
      phone: _str(
        customer?['phone_number'] ??
            json['phone_number'] ??
            json['phone'] ??
            json['mobile'],
      ),
      loanType: _str(
        json['loan_type_label'] ?? json['loan_type'] ?? json['type'],
      ),
      status: _str(
        json['status_label'] ?? json['lead_status'] ?? json['status'],
      ),
      amountFormatted: amountFmt.isNotEmpty
          ? amountFmt
          : (rawAmt.isNotEmpty && rawAmt != '0' ? '₹$rawAmt' : ''),
      carName: _str(vehicle?['car_name'] ?? json['car_name']),
      nextCallDate: _str(
        followup?['next_call_date'] ??
            followup?['next_followup_date'] ??
            json['next_call_date'],
      ),
      remark: _str(followup?['remark'] ?? json['remark'] ?? json['remarks']),
    );
  }
}

class CrmHierarchyMember {
  final int id;
  final int? parentId;
  final String fullName;
  final String username;
  final String email;
  final String phone;
  final String location;
  final String imageUrl;
  final String roleName;
  final String roleCode;
  final String managerName;
  final String managerRoleName;
  final bool isActive;
  final String statusLabel;
  final int subordinatesCount;
  final int assignedLeadsCount;
  final List<CrmHierarchyNode> subordinates;
  final List<CrmHierarchyMember> directReports;
  final List<CrmHierarchyLead> assignedLeads;

  const CrmHierarchyMember({
    required this.id,
    this.parentId,
    required this.fullName,
    this.username = '',
    this.email = '',
    this.phone = '',
    this.location = '',
    this.imageUrl = '',
    this.roleName = '',
    this.roleCode = '',
    this.managerName = '',
    this.managerRoleName = '',
    this.isActive = true,
    this.statusLabel = 'Active',
    this.subordinatesCount = 0,
    this.assignedLeadsCount = 0,
    this.subordinates = const [],
    this.directReports = const [],
    this.assignedLeads = const [],
  });

  String get shortRoleBadge {
    if (roleCode.isNotEmpty) return roleCode;
    if (roleName.isNotEmpty) return roleName;
    return '';
  }

  CrmHierarchyMember copyWith({
    String? location,
    String? imageUrl,
    String? roleName,
    String? roleCode,
    String? managerName,
    String? managerRoleName,
    List<CrmHierarchyMember>? directReports,
    List<CrmHierarchyNode>? subordinates,
    int? subordinatesCount,
  }) {
    final nextReports = directReports ?? this.directReports;
    return CrmHierarchyMember(
      id: id,
      parentId: parentId,
      fullName: fullName,
      username: username,
      email: email,
      phone: phone,
      location: location ?? this.location,
      imageUrl: imageUrl ?? this.imageUrl,
      roleName: roleName ?? this.roleName,
      roleCode: roleCode ?? this.roleCode,
      managerName: managerName ?? this.managerName,
      managerRoleName: managerRoleName ?? this.managerRoleName,
      isActive: isActive,
      statusLabel: statusLabel,
      subordinatesCount: subordinatesCount ??
          (nextReports.length > this.subordinatesCount
              ? nextReports.length
              : this.subordinatesCount),
      assignedLeadsCount: assignedLeadsCount,
      subordinates: subordinates ?? this.subordinates,
      directReports: nextReports,
      assignedLeads: assignedLeads,
    );
  }

  factory CrmHierarchyMember.fromJson(
    Map<String, dynamic> json, {
    String fallbackRoleName = '',
    String fallbackRoleCode = '',
  }) {
    final userObj = (json['user'] is Map)
        ? Map<String, dynamic>.from(json['user'] as Map)
        : (json['profile'] is Map
            ? Map<String, dynamic>.from(json['profile'] as Map)
            : null);
    final roleObj = (json['role'] is Map)
        ? Map<String, dynamic>.from(json['role'] as Map)
        : (userObj?['role'] is Map
            ? Map<String, dynamic>.from(userObj!['role'] as Map)
            : null);
    final maps = [json, userObj];

    final id = CrmHierarchyNode._parseIntNullable(
          json['id'] ?? json['user_id'] ?? json['admin_id'] ?? userObj?['id'],
        ) ??
        0;
    final parentId = CrmHierarchyNode._parseIntNullable(
      json['parent_id'] ??
          json['reporting_to'] ??
          json['reports_to'] ??
          json['manager_id'] ??
          userObj?['parent_id'],
    );

    final fullName = CrmHierarchyNode._pickFirstStr(maps, const [
      'full_name',
      'admin_name',
      'staff_name',
      'user_name',
      'member_name',
      'display_name',
      'name',
      'username',
    ]);
    final username = CrmHierarchyNode._pickFirstStr(maps, const [
      'username',
      'user_name',
      'administrator_id',
    ]);
    final email = CrmHierarchyNode._pickFirstStr(maps, const [
      'email',
      'email_id',
      'admin_email',
      'staff_email',
      'user_email',
    ]);
    final phone = CrmHierarchyNode._pickFirstStr(maps, const [
      'phone',
      'phone_number',
      'mobile',
      'mobile_no',
      'mobile_number',
      'contact_number',
      'contact_no',
      'admin_phone',
      'staff_phone',
    ]);
    final location = CrmHierarchyNode.formatLocation(
      CrmHierarchyNode._pickFirstRaw(maps, const ['city']),
      CrmHierarchyNode._pickFirstRaw(maps, const ['state']),
      CrmHierarchyNode._pickFirstRaw(maps, const ['location', 'address']),
    );
    final imageUrl = CrmHierarchyNode._normalizeImage(
      CrmHierarchyNode._pickFirstRaw(maps, const [
        'image_url',
        'avatar_url',
        'profile_image_url',
        'profile_photo_url',
        'profile_image',
        'image',
        'avatar',
        'avatar_path',
        'photo',
        'logo',
      ]),
    );

    final roleName = CrmHierarchyNode._str(
      roleObj?['name'] ??
          roleObj?['title'] ??
          json['role_name'] ??
          (json['role'] is String ? json['role'] : null) ??
          userObj?['role_name'],
    );
    final roleCode = CrmHierarchyNode._str(
      roleObj?['code'] ?? json['role_code'] ?? userObj?['role_code'],
    );
    final parentObj = (json['parent'] is Map)
        ? Map<String, dynamic>.from(json['parent'] as Map)
        : (userObj?['parent'] is Map
            ? Map<String, dynamic>.from(userObj!['parent'] as Map)
            : null);
    final parentRoleObj = (parentObj?['role'] is Map)
        ? Map<String, dynamic>.from(parentObj!['role'] as Map)
        : null;
    final inlineManagerName = CrmHierarchyNode._str(
      parentObj?['full_name'] ??
          parentObj?['name'] ??
          json['manager_name'] ??
          json['parent_name'],
    );
    final inlineManagerRole = CrmHierarchyNode._str(
      parentRoleObj?['name'] ??
          parentObj?['role_name'] ??
          json['manager_role_name'] ??
          json['parent_role_name'],
    );

    final rawStatus = CrmHierarchyNode._pickFirstRaw(maps, const [
      'status',
      'is_active',
      'active',
    ]);
    final statusStr = CrmHierarchyNode._pickFirstStr(maps, const [
      'status_label',
      'status_text',
    ]);
    bool active = true;
    if (rawStatus is bool) {
      active = rawStatus;
    } else if (rawStatus != null) {
      final s = rawStatus.toString().trim().toLowerCase();
      if (s == '0' || s == 'false' || s == 'inactive' || s == 'disabled') {
        active = false;
      }
    }
    final resolvedStatusLabel = statusStr.isNotEmpty &&
            statusStr != '1' &&
            statusStr != '0' &&
            statusStr != 'true' &&
            statusStr != 'false'
        ? statusStr
        : (active ? 'Active' : 'Inactive');

    final rawSubNodes = json['subordinates'] ??
        json['children'] ??
        json['team_members'] ??
        json['members'] ??
        json['team'];
    final subNodes = CrmHierarchyNode._extractMapList(rawSubNodes).map((m) {
      if (m.containsKey('role_name') ||
          m.containsKey('administrators') ||
          m.containsKey('children')) {
        return CrmHierarchyNode.fromJson(m);
      }
      final member = CrmHierarchyMember.fromJson(m);
      return CrmHierarchyNode(
        id: member.id,
        fullName: member.fullName,
        username: member.username,
        email: member.email,
        phone: member.phone,
        imageUrl: member.imageUrl,
        roleName: member.roleName,
        roleCode: member.roleCode,
        isActive: member.isActive,
        statusLabel: member.statusLabel,
        subordinatesCount: member.subordinatesCount,
        assignedLeadsCount: member.assignedLeadsCount,
        subordinates: member.subordinates,
        assignedLeads: member.assignedLeads,
        administrators: [member],
      );
    }).toList();

    final rawLeads = CrmHierarchyNode._pickFirstRaw(maps, const [
      'leads',
      'assigned_leads',
      'lead_assignments',
      'crm_leads',
      'loan_leads',
      'assigned_cases',
      'cases',
      'followups',
    ]);
    final leads = CrmHierarchyNode._extractMapList(rawLeads)
        .map(CrmHierarchyLead.fromJson)
        .toList();

    final subCount = CrmHierarchyNode._parseIntNullable(
          json['subordinates_count'] ??
              json['children_count'] ??
              json['team_count'] ??
              json['members_count'],
        ) ??
        subNodes.length;
    final leadsCount = CrmHierarchyNode._parseIntNullable(
          json['leads_count'] ??
              json['assigned_leads_count'] ??
              json['total_leads'],
        ) ??
        leads.length;

    return CrmHierarchyMember(
      id: id,
      parentId: parentId,
      fullName: fullName.isNotEmpty
          ? fullName
          : (username.isNotEmpty ? username : 'Staff Member'),
      username: username,
      email: email,
      phone: phone,
      location: location,
      imageUrl: imageUrl,
      roleName: roleName.isNotEmpty ? roleName : fallbackRoleName,
      roleCode: roleCode.isNotEmpty ? roleCode : fallbackRoleCode,
      managerName: inlineManagerName,
      managerRoleName: inlineManagerRole,
      isActive: active,
      statusLabel: resolvedStatusLabel,
      subordinatesCount: subCount,
      assignedLeadsCount: leadsCount,
      subordinates: subNodes,
      assignedLeads: leads,
    );
  }
}

class CrmHierarchyNode {
  final int id;
  final int? parentId;
  final String fullName;
  final String username;
  final String email;
  final String phone;
  final String location;
  final String imageUrl;
  final String roleName;
  final String roleCode;
  final String managerName;
  final String managerRoleName;
  final bool isActive;
  final String statusLabel;
  final int subordinatesCount;
  final int assignedLeadsCount;
  final List<CrmHierarchyNode> subordinates;
  final List<CrmHierarchyLead> assignedLeads;
  final List<CrmHierarchyMember> administrators;

  const CrmHierarchyNode({
    required this.id,
    this.parentId,
    required this.fullName,
    this.username = '',
    this.email = '',
    this.phone = '',
    this.location = '',
    this.imageUrl = '',
    this.roleName = '',
    this.roleCode = '',
    this.managerName = '',
    this.managerRoleName = '',
    this.isActive = true,
    this.statusLabel = 'Active',
    this.subordinatesCount = 0,
    this.assignedLeadsCount = 0,
    this.subordinates = const [],
    this.assignedLeads = const [],
    this.administrators = const [],
  });

  String get roleBadgeLabel {
    if (roleName.isNotEmpty && roleCode.isNotEmpty) {
      return '$roleName ($roleCode)';
    }
    if (roleName.isNotEmpty) return roleName;
    if (roleCode.isNotEmpty) return roleCode;
    return 'Staff';
  }

  static String _str(dynamic val) {
    if (val == null || val is Map || val is List) return '';
    final s = val.toString().trim();
    return (s.isEmpty || s.toLowerCase() == 'null') ? '' : s;
  }

  static int? _parseIntNullable(dynamic val) {
    if (val == null) return null;
    if (val is int) return val;
    return int.tryParse(val.toString().trim());
  }

  static String formatLocation(
    dynamic cityRaw,
    dynamic stateRaw, [
    dynamic locationRaw,
  ]) {
    final direct = _str(locationRaw);
    if (direct.isNotEmpty) return direct;
    final city = _str(cityRaw);
    final state = _str(stateRaw);
    if (city.isNotEmpty &&
        state.isNotEmpty &&
        city.toLowerCase() != state.toLowerCase()) {
      return '$city, $state';
    }
    return city.isNotEmpty ? city : state;
  }

  static String normalizeImage(dynamic raw) {
    var path = _str(raw);
    if (path.isEmpty || path.toLowerCase().contains('dummy-profile')) return '';
    if (path.startsWith('http://') || path.startsWith('https://')) {
      return path;
    }
    if (path.startsWith('/')) path = path.substring(1);
    return '${ApiConfig.siteUrl}/$path';
  }

  static String _normalizeImage(dynamic raw) => normalizeImage(raw);

  static List<Map<String, dynamic>> _extractMapList(dynamic raw) {
    if (raw is List) {
      return raw
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
    }
    if (raw is Map) {
      for (final key in const [
        'data',
        'items',
        'list',
        'nodes',
        'users',
        'members',
        'administrators',
      ]) {
        if (raw[key] is List) {
          return (raw[key] as List)
              .whereType<Map>()
              .map((e) => Map<String, dynamic>.from(e))
              .toList();
        }
      }
    }
    return const [];
  }

  static String _pickFirstStr(
    List<Map<String, dynamic>?> maps,
    List<String> keys,
  ) {
    for (final map in maps) {
      if (map == null) continue;
      for (final key in keys) {
        final s = _str(map[key]);
        if (s.isNotEmpty) return s;
      }
    }
    return '';
  }

  static dynamic _pickFirstRaw(
    List<Map<String, dynamic>?> maps,
    List<String> keys,
  ) {
    for (final map in maps) {
      if (map == null) continue;
      for (final key in keys) {
        if (map[key] != null) return map[key];
      }
    }
    return null;
  }

  factory CrmHierarchyNode.fromJson(Map<String, dynamic> json) {
    final roleObj = json['role'] is Map
        ? Map<String, dynamic>.from(json['role'] as Map)
        : null;

    final roleName = _str(
      roleObj?['name'] ??
          roleObj?['title'] ??
          json['role_name'] ??
          (json['role'] is String ? json['role'] : null),
    );
    final roleCode = _str(roleObj?['code'] ?? json['role_code']);

    final id = _parseIntNullable(
          json['role_id'] ?? json['id'] ?? json['user_id'] ?? roleObj?['id'],
        ) ??
        0;
    final parentId = _parseIntNullable(
      json['parent_id'] ??
          json['reporting_to'] ??
          json['reports_to'] ??
          json['manager_id'],
    );

    // Parse all staff members attached under this role node
    final rawAdmins = json['administrators'] ??
        json['users'] ??
        json['admins'] ??
        json['staffs'] ??
        json['staff_members'] ??
        json['members'];
    final adminMaps = _extractMapList(rawAdmins);
    final administrators = adminMaps
        .map((m) => CrmHierarchyMember.fromJson(
              m,
              fallbackRoleName: roleName,
              fallbackRoleCode: roleCode,
            ))
        .toList();

    // Fallback if node itself is a single staff/admin object
    if (administrators.isEmpty) {
      for (final key in const [
        'administrator',
        'admin',
        'user',
        'staff',
        'assigned_user',
        'owner',
      ]) {
        if (json[key] is Map && (json[key] as Map).isNotEmpty) {
          administrators.add(
            CrmHierarchyMember.fromJson(
              Map<String, dynamic>.from(json[key] as Map),
              fallbackRoleName: roleName,
              fallbackRoleCode: roleCode,
            ),
          );
          break;
        }
      }
    }
    if (administrators.isEmpty &&
        _pickFirstStr([json], const [
          'full_name',
          'admin_name',
          'staff_name',
          'user_name',
          'name',
          'email',
        ]).isNotEmpty) {
      administrators.add(
        CrmHierarchyMember.fromJson(
          json,
          fallbackRoleName: roleName,
          fallbackRoleCode: roleCode,
        ),
      );
    }

    final primary = administrators.isNotEmpty ? administrators.first : null;

    final rawChildren = json['children'] ??
        json['subordinates'] ??
        json['team_members'] ??
        json['child_nodes'] ??
        json['reports'] ??
        json['downline'];
    final children =
        _extractMapList(rawChildren).map(CrmHierarchyNode.fromJson).toList();

    final rawLeads = _pickFirstRaw([json], const [
      'leads',
      'assigned_leads',
      'lead_assignments',
      'crm_leads',
      'loan_leads',
      'assigned_cases',
      'cases',
      'followups',
    ]);
    final nodeLeads =
        _extractMapList(rawLeads).map(CrmHierarchyLead.fromJson).toList();
    final effectiveLeads =
        primary != null && primary.assignedLeads.isNotEmpty
            ? primary.assignedLeads
            : nodeLeads;

    final subCount = _parseIntNullable(
          json['subordinates_count'] ??
              json['children_count'] ??
              json['team_count'] ??
              json['members_count'],
        ) ??
        children.length;
    final leadsCount = _parseIntNullable(
          json['leads_count'] ??
              json['assigned_leads_count'] ??
              json['total_leads'],
        ) ??
        effectiveLeads.length;

    return CrmHierarchyNode(
      id: id,
      parentId: parentId,
      fullName: primary?.fullName ?? (roleName.isNotEmpty ? roleName : 'Unassigned'),
      username: primary?.username ?? '',
      email: primary?.email ?? '',
      phone: primary?.phone ?? '',
      imageUrl: primary?.imageUrl ?? '',
      roleName: roleName,
      roleCode: roleCode,
      isActive: primary?.isActive ?? true,
      statusLabel: primary?.statusLabel ?? 'Active',
      subordinatesCount: subCount,
      assignedLeadsCount: leadsCount,
      subordinates: children,
      assignedLeads: effectiveLeads,
      administrators: administrators,
    );
  }

  CrmHierarchyNode copyWith({
    String? imageUrl,
    List<CrmHierarchyNode>? subordinates,
    int? subordinatesCount,
    List<CrmHierarchyMember>? administrators,
  }) {
    final nextSubs = subordinates ?? this.subordinates;
    return CrmHierarchyNode(
      id: id,
      parentId: parentId,
      fullName: fullName,
      username: username,
      email: email,
      phone: phone,
      imageUrl: imageUrl ?? this.imageUrl,
      roleName: roleName,
      roleCode: roleCode,
      isActive: isActive,
      statusLabel: statusLabel,
      subordinatesCount: subordinatesCount ??
          (nextSubs.length > this.subordinatesCount
              ? nextSubs.length
              : this.subordinatesCount),
      assignedLeadsCount: assignedLeadsCount,
      subordinates: nextSubs,
      assignedLeads: assignedLeads,
      administrators: administrators ?? this.administrators,
    );
  }

  static List<CrmHierarchyNode> parseListResponse(dynamic body) {
    dynamic rawRoot;
    if (body is List) {
      rawRoot = body;
    } else if (body is Map) {
      final map = Map<String, dynamic>.from(body);
      final dataNode = map['data'];
      if (dataNode is List) {
        rawRoot = dataNode;
      } else if (dataNode is Map) {
        rawRoot = dataNode['hierarchy'] ??
            dataNode['tree'] ??
            dataNode['crm'] ??
            dataNode['nodes'] ??
            dataNode['administrators'] ??
            dataNode['users'] ??
            dataNode['items'] ??
            dataNode['data'] ??
            (dataNode.containsKey('id') ||
                    dataNode.containsKey('role_id') ||
                    dataNode.containsKey('full_name')
                ? [dataNode]
                : null);
      } else {
        rawRoot = map['hierarchy'] ??
            map['tree'] ??
            map['crm'] ??
            map['nodes'] ??
            map['administrators'] ??
            map['users'] ??
            map['items'] ??
            (map.containsKey('id') ||
                    map.containsKey('role_id') ||
                    map.containsKey('full_name')
                ? [map]
                : null);
      }
    }

    var parsed =
        _extractMapList(rawRoot).map(CrmHierarchyNode.fromJson).toList();
    if (parsed.isEmpty) return const [];

    // 1. If API returned a flat list with parent_id references on role nodes, assemble role tree
    final hasNested = parsed.any((n) => n.subordinates.isNotEmpty);
    final hasParentRefs =
        parsed.any((n) => n.parentId != null && n.parentId! > 0);
    if (!hasNested && hasParentRefs) {
      final byId = <int, CrmHierarchyNode>{
        for (final n in parsed)
          if (n.id > 0) n.id: n,
      };
      final childrenByParent = <int, List<CrmHierarchyNode>>{};
      final roots = <CrmHierarchyNode>[];
      for (final node in parsed) {
        final pid = node.parentId;
        if (pid != null && pid > 0 && pid != node.id && byId.containsKey(pid)) {
          childrenByParent.putIfAbsent(pid, () => []).add(node);
        } else {
          roots.add(node);
        }
      }

      CrmHierarchyNode attachChildren(CrmHierarchyNode node, Set<int> visited) {
        if (node.id <= 0 || visited.contains(node.id)) return node;
        final nextVisited = {...visited, node.id};
        final rawKids = childrenByParent[node.id] ?? const [];
        final builtKids =
            rawKids.map((c) => attachChildren(c, nextVisited)).toList();
        return node.copyWith(
          subordinates: builtKids,
          subordinatesCount: builtKids.length > node.subordinatesCount
              ? builtKids.length
              : node.subordinatesCount,
        );
      }

      parsed = roots.map((r) => attachChildren(r, <int>{})).toList();
    }

    // 2. Link administrators across the entire tree by parent_id -> directReports & manager metadata
    final reportsByParentId = <int, List<CrmHierarchyMember>>{};
    final seenMemberIdsByParent = <int, Set<int>>{};
    final memberById = <int, CrmHierarchyMember>{};
    final memberRoleById = <int, String>{};

    void collectMembers(CrmHierarchyNode node) {
      for (final m in node.administrators) {
        if (m.id > 0) {
          memberById[m.id] = m;
          final resolvedRole =
              m.roleName.isNotEmpty ? m.roleName : node.roleName;
          if (resolvedRole.isNotEmpty) {
            memberRoleById[m.id] = resolvedRole;
          }
        }
        final pid = m.parentId;
        if (pid != null && pid > 0 && pid != m.id) {
          final seen = seenMemberIdsByParent.putIfAbsent(pid, () => <int>{});
          if (m.id == 0 || seen.add(m.id)) {
            reportsByParentId.putIfAbsent(pid, () => []).add(m);
          }
        }
      }
      for (final child in node.subordinates) {
        collectMembers(child);
      }
    }

    for (final root in parsed) {
      collectMembers(root);
    }

    CrmHierarchyMember attachReports(
      CrmHierarchyMember member,
      Set<int> visited,
    ) {
      final mgr = (member.parentId != null && member.parentId! > 0)
          ? memberById[member.parentId!]
          : null;
      final resolvedManagerName = member.managerName.isNotEmpty
          ? member.managerName
          : (mgr?.fullName ?? '');
      final resolvedManagerRole = member.managerRoleName.isNotEmpty
          ? member.managerRoleName
          : (member.parentId != null
              ? (memberRoleById[member.parentId!] ?? '')
              : '');

      if (member.id <= 0 || visited.contains(member.id)) {
        return member.copyWith(
          managerName: resolvedManagerName,
          managerRoleName: resolvedManagerRole,
        );
      }
      final nextVisited = {...visited, member.id};
      final rawReports = reportsByParentId[member.id] ?? const [];
      final linkedReports =
          rawReports.map((r) => attachReports(r, nextVisited)).toList();
      return member.copyWith(
        managerName: resolvedManagerName,
        managerRoleName: resolvedManagerRole,
        directReports: linkedReports,
        subordinatesCount: linkedReports.isNotEmpty
            ? linkedReports.length
            : member.subordinatesCount,
      );
    }

    CrmHierarchyNode enrichNode(CrmHierarchyNode node) {
      final enrichedAdmins = node.administrators
          .map((m) => attachReports(m, <int>{}))
          .toList();
      final enrichedChildren = node.subordinates.map(enrichNode).toList();
      return node.copyWith(
        administrators: enrichedAdmins,
        subordinates: enrichedChildren,
      );
    }

    return parsed.map(enrichNode).toList();
  }

  /// Collects all distinct member IDs across the hierarchy tree.
  static Set<int> collectMemberIds(List<CrmHierarchyNode> nodes) {
    final ids = <int>{};
    for (final n in nodes) {
      _collectIdsFromNode(n, ids);
    }
    return ids;
  }

  static void _collectIdsFromNode(CrmHierarchyNode node, Set<int> ids) {
    for (final m in node.administrators) {
      _collectIdsFromMember(m, ids);
    }
    for (final child in node.subordinates) {
      _collectIdsFromNode(child, ids);
    }
  }

  static void _collectIdsFromMember(CrmHierarchyMember member, Set<int> ids) {
    if (member.id > 0) ids.add(member.id);
    for (final sub in member.directReports) {
      _collectIdsFromMember(sub, ids);
    }
    for (final subNode in member.subordinates) {
      _collectIdsFromNode(subNode, ids);
    }
  }

  /// Applies `adminId -> imageUrl` and `adminId -> location` maps across all members in the tree.
  static List<CrmHierarchyNode> applyAdminMetadata(
    List<CrmHierarchyNode> nodes, {
    Map<int, String> imageByAdminId = const {},
    Map<int, String> locationByAdminId = const {},
  }) {
    if (imageByAdminId.isEmpty && locationByAdminId.isEmpty) return nodes;

    CrmHierarchyMember updateMember(CrmHierarchyMember m) {
      final mappedImg = m.id > 0 ? (imageByAdminId[m.id] ?? '') : '';
      final mappedLoc = m.id > 0 ? (locationByAdminId[m.id] ?? '') : '';
      final nextImg = m.imageUrl.isNotEmpty ? m.imageUrl : mappedImg;
      final nextLoc = m.location.isNotEmpty ? m.location : mappedLoc;
      final nextReports = m.directReports.map(updateMember).toList();
      final nextMemberSubs = m.subordinates.isNotEmpty
          ? applyAdminMetadata(
              m.subordinates,
              imageByAdminId: imageByAdminId,
              locationByAdminId: locationByAdminId,
            )
          : m.subordinates;
      return m.copyWith(
        location: nextLoc,
        imageUrl: nextImg,
        directReports: nextReports,
        subordinates: nextMemberSubs,
      );
    }

    return nodes.map((n) {
      final nextAdmins = n.administrators.map(updateMember).toList();
      final nextChildren = applyAdminMetadata(
        n.subordinates,
        imageByAdminId: imageByAdminId,
        locationByAdminId: locationByAdminId,
      );
      final primaryImg = nextAdmins.isNotEmpty ? nextAdmins.first.imageUrl : '';
      return n.copyWith(
        imageUrl: n.imageUrl.isNotEmpty ? n.imageUrl : primaryImg,
        administrators: nextAdmins,
        subordinates: nextChildren,
      );
    }).toList();
  }

  /// Applies an `adminId -> imageUrl` map across all members in the tree.
  static List<CrmHierarchyNode> applyImageMap(
    List<CrmHierarchyNode> nodes,
    Map<int, String> imageByAdminId,
  ) =>
      applyAdminMetadata(nodes, imageByAdminId: imageByAdminId);
}
