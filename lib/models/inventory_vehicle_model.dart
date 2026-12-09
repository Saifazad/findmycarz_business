import 'package:intl/intl.dart';
import '../core/constants/api_config.dart';

String _normalizeCarImageUrl(dynamic raw) {
  var path = raw?.toString().trim() ?? '';
  if (path.isEmpty || path.toLowerCase() == 'null') return '';
  if (path.startsWith('http://') ||
      path.startsWith('https://') ||
      path.startsWith('assets/')) {
    return path;
  }
  if (path.startsWith('/')) {
    path = path.substring(1);
  }
  return '${ApiConfig.siteUrl}/$path';
}

List<String> _resolveCarImages(Map<String, dynamic> json) {
  final result = <String>[];
  void addUrl(dynamic raw) {
    final url = _normalizeCarImageUrl(raw);
    if (url.isNotEmpty && !result.contains(url)) {
      result.add(url);
    }
  }

  for (final key in [
    'thumb_image',
    'image_url',
    'cover_image',
    'thumbnail',
    'image'
  ]) {
    addUrl(json[key]);
  }

  final gallery = json['images'] ?? json['gallery'] ?? json['galleries'];
  if (gallery is List) {
    for (final item in gallery) {
      if (item is String) {
        addUrl(item);
      } else if (item is Map) {
        addUrl(item['image_url'] ??
            item['image'] ??
            item['image_path'] ??
            item['url'] ??
            item['path'] ??
            item['image_name']);
      }
    }
  }
  return result;
}

String _resolveCarImageUrl(Map<String, dynamic> json) {
  final images = _resolveCarImages(json);
  return images.isNotEmpty ? images.first : '';
}

String _cleanString(dynamic val) {
  if (val == null || val is Map || val is List) return '';
  final s = val.toString().trim();
  if (s.isEmpty || s.toLowerCase() == 'null') return '';
  return s;
}

String _extractNameOrLabel(
  dynamic raw, [
  List<String> mapKeys = const [
    'name',
    'title',
    'label',
    'brand_name',
    'model_name',
    'full_name',
    'username',
    'city_name',
    'state_name',
    'client_name',
    'company_name',
  ],
]) {
  final direct = _cleanString(raw);
  if (direct.isNotEmpty) return direct;
  if (raw is Map) {
    for (final key in mapKeys) {
      final val = _cleanString(raw[key]);
      if (val.isNotEmpty) return val;
    }
  }
  return '';
}

String _pickString(Map<String, dynamic> json, List<String> keys) {
  for (final key in keys) {
    final s = _cleanString(json[key]);
    if (s.isNotEmpty) return s;
  }
  return '';
}

String _pickEntityString(
  Map<String, dynamic> json,
  List<String> keys, [
  List<String> mapKeys = const [
    'name',
    'title',
    'label',
    'brand_name',
    'model_name',
    'full_name',
    'username',
    'city_name',
    'state_name',
    'client_name',
    'company_name',
  ],
]) {
  for (final key in keys) {
    final s = _extractNameOrLabel(json[key], mapKeys);
    if (s.isNotEmpty) return s;
  }
  return '';
}

String _pickNestedString(
  Map<String, dynamic> json,
  List<String> parentKeys,
  List<String> childKeys,
) {
  for (final parentKey in parentKeys) {
    final parent = json[parentKey];
    if (parent is Map) {
      for (final childKey in childKeys) {
        final s = _cleanString(parent[childKey]);
        if (s.isNotEmpty) return s;
      }
    }
  }
  return '';
}

String _capitalizeLabel(String value) {
  final trimmed = value.trim();
  if (trimmed.isEmpty) return '';
  if (trimmed == trimmed.toLowerCase()) {
    return trimmed[0].toUpperCase() + trimmed.substring(1);
  }
  return trimmed;
}

String _resolveClientName(Map<String, dynamic> json) {
  for (final flagKey in [
    'is_created_by_owner',
    'is_owner',
    'is_owner_listed',
    'owner_listed',
    'is_owner_car',
    'by_owner',
  ]) {
    final flag = json[flagKey];
    if (flag == true || flag == 1 || flag?.toString() == '1') {
      return 'Owner';
    }
  }

  final flat = _pickString(json, [
    'client_name',
    'client_label',
    'client_type',
    'client',
    'owner_type',
    'seller_type',
    'user_type',
    'listed_by',
    'listing_type',
    'posted_by',
    'posted_by_type',
    'added_by',
    'added_by_type',
    'created_by_type',
    'car_source',
    'source_type',
    'inventory_type',
    'vendor_type',
    'company_name',
    'company',
    'source',
    'role',
  ]);
  if (flat.isNotEmpty && !RegExp(r'^\d+$').hasMatch(flat)) {
    return _capitalizeLabel(flat);
  }

  final nested = _pickNestedString(
    json,
    [
      'creator',
      'client',
      'company',
      'seller',
      'owner',
      'user',
      'created_by',
      'added_by',
    ],
    [
      'client_name',
      'client_type',
      'company_name',
      'type',
      'user_type',
      'account_type',
      'role',
      'label',
      'title',
      'name',
    ],
  );
  if (nested.isNotEmpty) return _capitalizeLabel(nested);

  return '';
}

String _resolveAgentName(Map<String, dynamic> json) {
  const agentNameKeys = [
    'agent_name',
    'assigned_dealer_name',
    'administrator_name',
    'dealer_name',
    'agent',
    'assigned_dealer',
    'administrator',
    'dealer',
  ];
  const nestedNameKeys = [
    'agent_name',
    'full_name',
    'name',
    'username',
    'dealer_name',
    'administrator_name',
  ];

  final name = _pickEntityString(json, agentNameKeys, nestedNameKeys);
  if (name.isEmpty) return '';

  String agentId = _pickString(json, [
    'agent_id',
    'assigned_dealer_id',
    'administrator_id',
    'dealer_id',
  ]);
  if (agentId.isEmpty) {
    agentId = _pickNestedString(
      json,
      ['agent', 'assigned_dealer', 'administrator', 'dealer'],
      ['id', 'agent_id', 'administrator_id', 'dealer_id', 'user_id'],
    );
  }

  if (agentId.isNotEmpty && !name.contains('[#')) {
    return '$name [#$agentId]';
  }
  return name;
}

String _resolveOwnerName(Map<String, dynamic> json) {
  final flat = _pickString(json, [
    'agent',
    'agent_name',
    'owner_name',
    'seller_name',
    'dealer_name',
    'user_name',
    'customer_name',
    'name',
  ]);
  if (flat.isNotEmpty) return flat;
  return _pickNestedString(
    json,
    [
      'owner',
      'assigned_dealer',
      'administrator',
      'agent',
      'user',
      'dealer',
      'seller'
    ],
    ['owner_name', 'full_name', 'name', 'username'],
  );
}

bool _isPlaceholderPhone(String val) {
  final digits = val.replaceAll(RegExp(r'\D'), '');
  if (digits.length < 6) return true;
  return RegExp(r'^0+$').hasMatch(digits);
}

String _resolveOwnerPhone(Map<String, dynamic> json) {
  const flatPhoneKeys = [
    'phone',
    'owner_phone',
    'contact_number',
    'contact_no',
    'mobile',
    'mobile_no',
    'mobile_number',
    'phone_number',
    'whatsapp_number',
    'agent_phone',
    'assigned_dealer_phone',
    'administrator_phone',
    'dealer_phone',
    'contact',
    'alt_phone',
  ];
  for (final key in flatPhoneKeys) {
    final s = _cleanString(json[key]);
    if (s.isNotEmpty && !_isPlaceholderPhone(s)) return s;
  }

  const nestedParents = [
    'assigned_dealer',
    'administrator',
    'agent',
    'dealer',
    'owner',
    'user',
    'seller',
  ];
  const nestedPhoneKeys = [
    'phone',
    'mobile',
    'mobile_no',
    'mobile_number',
    'phone_number',
    'contact_number',
    'contact_no',
    'contact',
    'whatsapp_number',
    'alt_phone',
  ];
  for (final parentKey in nestedParents) {
    final parent = json[parentKey];
    if (parent is Map) {
      for (final childKey in nestedPhoneKeys) {
        final s = _cleanString(parent[childKey]);
        if (s.isNotEmpty && !_isPlaceholderPhone(s)) return s;
      }
    }
  }
  return '';
}

String _cleanLocationPart(dynamic raw, List<String> mapKeys) {
  final extracted = _extractNameOrLabel(raw, mapKeys);
  if (extracted.isEmpty || RegExp(r'^\d+$').hasMatch(extracted)) return '';
  return extracted;
}

String _extractCityStateFromMap(dynamic raw) {
  if (raw is! Map) return '';
  final map = Map<String, dynamic>.from(raw);
  const cityNestedKeys = ['city_name', 'city', 'name', 'title', 'label'];
  const stateNestedKeys = ['state_name', 'state', 'name', 'title', 'label'];

  String city = '';
  for (final key in ['city_name', 'city', 'district']) {
    city = _cleanLocationPart(map[key], cityNestedKeys);
    if (city.isNotEmpty) break;
  }

  String state = '';
  for (final key in ['state_name', 'state']) {
    state = _cleanLocationPart(map[key], stateNestedKeys);
    if (state.isNotEmpty) break;
  }

  final combined = [city, state].where((e) => e.isNotEmpty).join(', ');
  if (combined.isNotEmpty) return combined;

  for (final key in ['city_state', 'full_location', 'location', 'address']) {
    final s =
        _cleanLocationPart(map[key], ['location', 'address', 'name', 'title']);
    if (s.isNotEmpty) return s;
  }
  return '';
}

String _resolveLocation(Map<String, dynamic> json) {
  const cityNestedKeys = ['city_name', 'city', 'name', 'title', 'label'];
  const stateNestedKeys = ['state_name', 'state', 'name', 'title', 'label'];

  String pickCityState(List<String> cityKeys, List<String> stateKeys) {
    String city = '';
    for (final key in cityKeys) {
      city = _cleanLocationPart(json[key], cityNestedKeys);
      if (city.isNotEmpty) break;
    }
    String state = '';
    for (final key in stateKeys) {
      state = _cleanLocationPart(json[key], stateNestedKeys);
      if (state.isNotEmpty) break;
    }
    return [city, state].where((e) => e.isNotEmpty).join(', ');
  }

  // 1. Assigned Agent / Dealer / Administrator location first (matches Web CRM row)
  final agentFlatLoc = pickCityState(
    ['assigned_dealer_city', 'administrator_city', 'agent_city', 'dealer_city'],
    [
      'assigned_dealer_state',
      'administrator_state',
      'agent_state',
      'dealer_state'
    ],
  );
  if (agentFlatLoc.isNotEmpty) return agentFlatLoc;

  for (final parentKey in [
    'assigned_dealer',
    'administrator',
    'agent',
    'dealer'
  ]) {
    final loc = _extractCityStateFromMap(json[parentKey]);
    if (loc.isNotEmpty) return loc;
  }

  final explicitLocation = _pickString(json, [
    'assigned_dealer_location',
    'administrator_location',
    'agent_location',
    'dealer_location',
    'city_state',
    'full_location',
  ]);
  if (explicitLocation.isNotEmpty) return explicitLocation;

  // 2. Map or comma-separated `location` field (e.g. "Bikaner, Rajasthan")
  final rawLocation = json['location'];
  if (rawLocation is Map) {
    final loc = _extractCityStateFromMap(rawLocation);
    if (loc.isNotEmpty) return loc;
  } else {
    final locStr = _cleanString(rawLocation);
    if (locStr.isNotEmpty && locStr.contains(',')) return locStr;
  }

  // 3. Fallback to vehicle/owner city & state (skipping bare numeric IDs)
  final carCityState = pickCityState(
    ['city_name', 'city', 'rto_city', 'district', 'owner_city'],
    ['state_name', 'state', 'rto_state', 'owner_state'],
  );
  if (carCityState.isNotEmpty) return carCityState;

  for (final parentKey in ['owner', 'user']) {
    final loc = _extractCityStateFromMap(json[parentKey]);
    if (loc.isNotEmpty) return loc;
  }

  return _pickEntityString(
    json,
    ['address', 'location'],
    ['location', 'address', 'name', 'title'],
  );
}

String _formatCarDate(String raw) {
  if (raw.isEmpty) return '';
  final isoMatch = RegExp(r'^(\d{4})-(\d{2})-(\d{2})').firstMatch(raw);
  if (isoMatch != null) {
    final monthNum = int.tryParse(isoMatch.group(2) ?? '');
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    if (monthNum != null && monthNum >= 1 && monthNum <= 12) {
      return '${isoMatch.group(3)} ${months[monthNum - 1]} ${isoMatch.group(1)}';
    }
  }
  return raw;
}

String _resolveStatus(
  Map<String, dynamic> json, {
  String activeLabel = 'Published',
  bool preferStatusLabel = true,
}) {
  if (preferStatusLabel) {
    final label = _pickString(json, ['status_label']);
    if (label.isNotEmpty) return _capitalizeLabel(label);
  }

  final raw = json['status'] ?? json['is_active'];
  if (raw == null) {
    final label = _pickString(json, ['status_label']);
    return label.isNotEmpty ? _capitalizeLabel(label) : activeLabel;
  }
  if (raw is bool) return raw ? activeLabel : 'Inactive';
  final s = raw.toString().trim().toLowerCase();
  if (s == '0' || s == 'false' || s == 'inactive' || s == 'draft') {
    return 'Inactive';
  }
  if (s == '1' || s == 'true' || s == 'active' || s == 'published') {
    return activeLabel;
  }
  return _capitalizeLabel(raw.toString());
}

String _resolveVisibility(Map<String, dynamic> json) {
  final raw = json['visibility'] ?? json['is_public'];
  if (raw == null) return 'Public';
  if (raw is bool) return raw ? 'Public' : 'Private';
  final s = raw.toString().trim().toLowerCase();
  if (s == '0' || s == 'false' || s == 'private') return 'Private';
  if (s == '1' || s == 'true' || s == 'public') return 'Public';
  return _capitalizeLabel(raw.toString());
}

class CarsStatsModel {
  final int totalCars;
  final int availableCars;
  final int soldCars;
  final int newCars;
  final int usedCars;

  const CarsStatsModel({
    this.totalCars = 0,
    this.availableCars = 0,
    this.soldCars = 0,
    this.newCars = 0,
    this.usedCars = 0,
  });

  factory CarsStatsModel.fromJson(dynamic json) {
    if (json == null || json is! Map) return const CarsStatsModel();
    final root = json['data'] is Map
        ? json['data'] as Map<String, dynamic>
        : (json['stats'] is Map
            ? json['stats'] as Map<String, dynamic>
            : Map<String, dynamic>.from(json));

    int parseInt(dynamic val) =>
        val is int ? val : int.tryParse(val?.toString() ?? '0') ?? 0;

    return CarsStatsModel(
      totalCars:
          parseInt(root['total_cars'] ?? root['total'] ?? root['all_cars']),
      availableCars: parseInt(
          root['available_cars'] ?? root['available'] ?? root['active_cars']),
      soldCars: parseInt(root['sold_cars'] ?? root['sold']),
      newCars: parseInt(root['new_cars'] ?? root['new']),
      usedCars: parseInt(root['used_cars'] ?? root['used']),
    );
  }
}

class InventoryVehicle {
  final String id;
  final String? apiId;
  final String makeModel;
  final String subtitle;
  final String image;
  final List<String> images;
  final String condition; // "Used" or "New"
  final String year;
  final String availability; // "Available", "Sold", "Booked"
  final String company;
  final String agent;
  final String phone;
  final String location;
  final String date;
  final String status; // "Inactive", "Published"
  final String visibility; // "Public", "Private"
  bool isSelected;

  InventoryVehicle({
    required this.id,
    this.apiId,
    required this.makeModel,
    required this.subtitle,
    required this.image,
    this.images = const [],
    required this.condition,
    required this.year,
    required this.availability,
    required this.company,
    required this.agent,
    required this.phone,
    required this.location,
    required this.date,
    required this.status,
    required this.visibility,
    this.isSelected = false,
  });

  /// Factory constructor for parsing REST API responses
  factory InventoryVehicle.fromJson(Map<String, dynamic> json) {
    final brand = _pickEntityString(
      json,
      [
        'brand',
        'brand_name',
        'make',
        'make_name',
        'manufacturer',
        'manufacturer_name',
        'car_brand',
      ],
      ['name', 'brand_name', 'make_name', 'title'],
    );
    final model = _pickEntityString(
      json,
      ['model', 'model_name', 'car_model'],
      ['name', 'model_name', 'title'],
    );
    final combinedMakeModel =
        [brand, model].where((e) => e.trim().isNotEmpty).join(' | ');
    final explicitMakeModel = _pickString(json, ['make_model']);
    final carName = _pickString(json, ['car_name', 'title']);

    final resolvedMakeModel = explicitMakeModel.isNotEmpty
        ? explicitMakeModel
        : (combinedMakeModel.isNotEmpty
            ? combinedMakeModel
            : (carName.isNotEmpty ? carName : 'Vehicle'));

    final resolvedSubtitle =
        _pickString(json, ['subtitle', 'car_name', 'title', 'variant']);

    final rawId = _pickString(json, ['car_uid', 'uid', 'id']);
    final formattedId =
        rawId.isNotEmpty && !rawId.startsWith('#') ? '#$rawId' : rawId;

    final rawCondition =
        _pickString(json, ['condition', 'vehicle_type', 'car_type', 'type']);
    final formattedCondition = rawCondition.isEmpty
        ? ''
        : rawCondition[0].toUpperCase() +
            rawCondition.substring(1).toLowerCase();

    final resolvedYear = _pickString(
        json, ['make_year', 'year', 'model_year', 'manufacturing_year']);

    final resolvedAvailability =
        _capitalizeLabel(_pickString(json, ['availability', 'car_status']));
    final resolvedDate =
        _formatCarDate(_pickString(json, ['date', 'created_at']));

    return InventoryVehicle(
      id: formattedId,
      apiId: _pickString(json, ['id', 'car_id']),
      makeModel: resolvedMakeModel,
      subtitle: resolvedSubtitle,
      image: _resolveCarImageUrl(json),
      images: _resolveCarImages(json),
      condition: formattedCondition,
      year: resolvedYear,
      availability: resolvedAvailability,
      company: _resolveClientName(json),
      agent: _resolveAgentName(json),
      phone: _resolveOwnerPhone(json),
      location: _resolveLocation(json),
      date: resolvedDate,
      status: _resolveStatus(json, activeLabel: 'Published'),
      visibility: _resolveVisibility(json),
      isSelected: json['is_selected'] == true,
    );
  }

  /// Serialization for future API requests
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'make_model': makeModel,
      'subtitle': subtitle,
      'image': image,
      'condition': condition,
      'year': year,
      'availability': availability,
      'company': company,
      'agent': agent,
      'phone': phone,
      'location': location,
      'date': date,
      'status': status,
      'visibility': visibility,
      'is_selected': isSelected,
    };
  }

  InventoryVehicle copyWith({
    String? id,
    String? apiId,
    String? makeModel,
    String? subtitle,
    String? image,
    List<String>? images,
    String? condition,
    String? year,
    String? availability,
    String? company,
    String? agent,
    String? phone,
    String? location,
    String? date,
    String? status,
    String? visibility,
    bool? isSelected,
  }) {
    return InventoryVehicle(
      id: id ?? this.id,
      apiId: apiId ?? this.apiId,
      makeModel: makeModel ?? this.makeModel,
      subtitle: subtitle ?? this.subtitle,
      image: image ?? this.image,
      images: images ?? this.images,
      condition: condition ?? this.condition,
      year: year ?? this.year,
      availability: availability ?? this.availability,
      company: company ?? this.company,
      agent: agent ?? this.agent,
      phone: phone ?? this.phone,
      location: location ?? this.location,
      date: date ?? this.date,
      status: status ?? this.status,
      visibility: visibility ?? this.visibility,
      isSelected: isSelected ?? this.isSelected,
    );
  }
}

String _resolveOwnerListedPhone(Map<String, dynamic> json) {
  final direct = _pickString(json, [
    'owner_phone',
    'phone',
    'contact_number',
    'mobile',
    'mobile_no',
    'phone_number',
    'whatsapp_number',
  ]);
  if (direct.isNotEmpty) return direct;

  final ownerNested = _pickNestedString(
    json,
    ['owner', 'user', 'seller'],
    ['phone', 'mobile', 'mobile_no', 'contact_number', 'phone_number'],
  );
  if (ownerNested.isNotEmpty) return ownerNested;

  final ownerObj = json['owner'];
  if (ownerObj is Map && ownerObj['user'] is Map) {
    return _pickString(
      Map<String, dynamic>.from(ownerObj['user'] as Map),
      ['phone', 'mobile', 'phone_number'],
    );
  }
  return '';
}

String _resolveOwnerListedLocation(Map<String, dynamic> json) {
  final ownerCity = _pickNestedString(
    json,
    ['owner', 'user', 'seller'],
    ['city_name', 'city'],
  );
  if (ownerCity.isNotEmpty && !RegExp(r'^\d+$').hasMatch(ownerCity)) {
    return ownerCity;
  }

  final directCity = _cleanLocationPart(
    json['city_name'] ?? json['city'] ?? json['rto_city'] ?? json['owner_city'],
    const ['city_name', 'city', 'name', 'title', 'label'],
  );
  if (directCity.isNotEmpty) return directCity;

  final ownerObj = json['owner'];
  if (ownerObj is Map && ownerObj['user'] is Map) {
    final userLoc = _cleanString(ownerObj['user']['location']);
    if (userLoc.isNotEmpty) return userLoc;
  }
  return '';
}

String _formatOwnerListedPrice(Map<String, dynamic> json) {
  final rawNumeric =
      json['price'] ?? json['used_price'] ?? json['selling_price'];
  if (rawNumeric != null) {
    final cleaned = rawNumeric.toString().replaceAll(RegExp(r'[^0-9.]'), '');
    final parsed = num.tryParse(cleaned);
    if (parsed != null) {
      return '₹${NumberFormat.decimalPattern('en_IN').format(parsed.round())}';
    }
  }
  final formatted = _pickString(json, ['used_price_formatted', 'price_formatted']);
  if (formatted.isNotEmpty) return formatted;
  return '';
}

class OwnerListedCar {
  final String id;
  final String title;
  final String yearModel;
  final String image;
  final List<String> images;
  final String status; // "Active", "Inactive"
  final String ownerName;
  final String ownerPhone;
  final String price;
  final String kms;
  final String location;
  final String listedDate;

  OwnerListedCar({
    required this.id,
    required this.title,
    required this.yearModel,
    required this.image,
    this.images = const [],
    required this.status,
    required this.ownerName,
    required this.ownerPhone,
    required this.price,
    required this.kms,
    required this.location,
    required this.listedDate,
  });

  factory OwnerListedCar.fromJson(Map<String, dynamic> json) {
    final brand = _pickEntityString(
      json,
      [
        'brand',
        'brand_name',
        'make',
        'make_name',
        'manufacturer',
        'manufacturer_name',
        'car_brand',
      ],
      ['name', 'brand_name', 'make_name', 'title'],
    );
    final model = _pickEntityString(
      json,
      ['model', 'model_name', 'car_model'],
      ['name', 'model_name', 'title'],
    );
    final combinedTitle =
        [brand, model].where((e) => e.trim().isNotEmpty).join(' ');
    final fallbackTitle = _pickString(json, ['title', 'car_name', 'make_model']);

    final rawYear =
        _pickString(json, ['year_model', 'make_year', 'model_year', 'year']);
    final formattedYear = rawYear.isNotEmpty && !rawYear.contains('Model')
        ? '$rawYear Model'
        : rawYear;

    final rawStatus =
        _resolveStatus(json, activeLabel: 'Active', preferStatusLabel: false);

    final formattedPrice = _formatOwnerListedPrice(json);

    final rawKms = _pickString(json, [
      'driven_formatted',
      'kms',
      'km_driven',
      'driven',
      'mileage',
    ]);
    String formattedKms = '';
    if (rawKms.isNotEmpty) {
      final lower = rawKms.toLowerCase();
      if (lower.endsWith('kms')) {
        formattedKms = rawKms;
      } else if (lower.endsWith('km')) {
        formattedKms = '${rawKms}s';
      } else {
        formattedKms = '$rawKms kms';
      }
    }

    return OwnerListedCar(
      id: _pickString(json, ['id', 'car_uid']),
      title: combinedTitle.isNotEmpty
          ? combinedTitle
          : (fallbackTitle.isNotEmpty ? fallbackTitle : 'Vehicle'),
      yearModel: formattedYear,
      image: _resolveCarImageUrl(json),
      images: _resolveCarImages(json),
      status: rawStatus,
      ownerName: _resolveOwnerName(json),
      ownerPhone: _resolveOwnerListedPhone(json),
      price: formattedPrice,
      kms: formattedKms,
      location: _resolveOwnerListedLocation(json),
      listedDate: _pickString(
        json,
        ['created_at_short', 'listed_date', 'created_at', 'date'],
      ),
    );
  }
}
