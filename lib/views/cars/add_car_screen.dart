import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../core/constants/api_config.dart';
import '../../core/theme/app_colors.dart';
import '../../viewmodels/inventory_viewmodel.dart';
import '../../viewmodels/theme_viewmodel.dart';
import '../widgets/app_date_picker_theme.dart';
import '../widgets/custom_back_button.dart';
import '../widgets/admin_profile_avatar.dart';
import '../widgets/car_image_preview_dialog.dart';

part 'add_car_manufacturer_model_part.dart';
part 'add_car_body_color_part.dart';
part 'add_car_sections_rules_part.dart';
part 'add_car_features_media_seo_part.dart';
part 'add_car_new_car_part.dart';

class AddCarScreen extends StatefulWidget {
  final String carUid;
  final String? carApiId;
  final bool isEdit;
  const AddCarScreen({
    super.key,
    this.carUid = "#CARUID979",
    this.carApiId,
    this.isEdit = false,
  });

  @override
  State<AddCarScreen> createState() => _AddCarScreenState();
}

class _AddCarScreenState extends State<AddCarScreen> {
  final _formKey = GlobalKey<FormState>();
  final ScrollController _scrollController = ScrollController();
  int _currentStep = 0;
  bool _isLoadingCarDetail = false;

  bool get _isEditMode =>
      widget.isEdit ||
      (widget.carUid != "#CARUID979" && widget.carUid.isNotEmpty);

  bool get _isNewCar => _vehicleType.toLowerCase().contains('new');

  // Accordion Expand/Collapse States
  bool _seoMetadataExpanded = true;
  bool _dragAndSortEnabled = true;

  // Publishing State (Image 1 & 2)
  bool _publishingExpanded = true;
  bool _isSubmitting = false;
  bool _isFetchingRc = false;
  final Set<int> _validatedSteps = {};
  String _publishingStatus = "Published";
  String _location = "";
  String _homepageVisibility = "Show";
  String _scheduleOption = "Immediately";
  final List<String> _publishingOptions = [
    "Published",
    "Draft",
    "Inactive",
    "Pending",
  ];
  bool _isEditingLocation = false;
  String _carLocationId = '';
  String _selectedLocationWithId = "";
  String _initialThumbImageUrl = '';
  final List<String> _locationOptions = [];
  bool _isEditingStatus = false;
  String _tempPublishingStatus = "Draft";
  final List<String> _statusOptionsList = [
    "Draft",
    "Published",
    "Inactive",
    "Pending",
  ];
  bool _isEditingHomepage = false;
  String _tempHomepageVisibility = "Show";
  final List<String> _homepageOptionsList = [
    "Show",
    "Hide",
  ];
  bool _isEditingSchedule = false;
  final _scheduleCtrl = TextEditingController();

  // Home Sections & Tax Rules State (Image 1)
  List<String> _selectedHomeSections = [];
  bool _homeSectionsExpanded = true;
  bool _isAddingHomeSection = false;
  final _newHomeSectionNameCtrl = TextEditingController();
  bool _newHomeSectionHasPriceTabs = false;
  final Set<String> _hiddenHomeSections = {};
  String _selectedRtoRule = "";
  bool _rtoRulesExpanded = true;
  bool _isAddingRtoRule = false;
  int? _editingRtoRuleIndex;
  String _newRtoState = "State";
  final _newRtoMaxPriceCtrl = TextEditingController();
  final _newRtoPercentageCtrl = TextEditingController();
  String _editRtoState = "State";
  final _editRtoMaxPriceCtrl = TextEditingController();
  final _editRtoPercentageCtrl = TextEditingController(text: "0");
  final Set<String> _hiddenRtoRules = {};
  String _selectedTcsRule = "";
  bool _tcsRulesExpanded = true;
  bool _isAddingTcsRule = false;
  int? _editingTcsRuleIndex;
  final _newTcsAbovePriceCtrl = TextEditingController();
  final _newTcsPercentageCtrl = TextEditingController();
  final _editTcsAbovePriceCtrl = TextEditingController();
  final _editTcsPercentageCtrl = TextEditingController(text: "12.00");
  final Set<String> _hiddenTcsRules = {};

  final List<String> _indianStates = [
    "State",
  ];

  final List<Map<String, dynamic>> _homeSectionsList = [];

  final List<Map<String, dynamic>> _rtoRulesList = [];

  final List<Map<String, dynamic>> _tcsRulesList = [];

  // Make, Model & Features State
  bool _manufacturerExpanded = true;
  final _manufacturerSearchCtrl = TextEditingController();
  bool _isAddingManufacturer = false;
  final _newManufacturerNameCtrl = TextEditingController();
  String? _newManufacturerImageMock;
  bool _modelExpanded = true;
  final _modelSearchCtrl = TextEditingController();
  bool _isAddingModel = false;
  final _newModelNameCtrl = TextEditingController();
  String? _editingModel;
  final _editModelNameCtrl = TextEditingController();
  bool _bodyTypeExpanded = true;
  final _bodyTypeSearchCtrl = TextEditingController();
  bool _isAddingBodyType = false;
  final _newBodyTypeNameCtrl = TextEditingController();
  String? _newBodyTypeImageMock;
  bool _exteriorColorExpanded = true;
  final _exteriorColorSearchCtrl = TextEditingController();
  bool _isAddingExteriorColor = false;
  final _newExteriorColorNameCtrl = TextEditingController();
  final _newExteriorColorCodeCtrl = TextEditingController(text: "#000000");
  String? _newExteriorColorImageMock;
  bool _featuresExpanded = true;
  final _featuresSearchCtrl = TextEditingController();
  bool _isAddingFeature = false;
  final _newFeatureNameCtrl = TextEditingController();
  String _selectedManufacturer = "Select";
  String _selectedModel = "Select manufacturer first";
  final Map<String, String> _brandIdsByName = {};
  final Map<String, String> _modelIdsByName = {};
  final Map<String, String> _brandImagesByName = {};
  final Map<String, String> _bodyTypeIdsByName = {};
  final Map<String, String> _colorIdsByName = {};
  final Map<String, String> _bodyTypeImagesByName = {};
  final Map<String, String> _featureIdsByName = {};
  final Map<String, String> _homeSectionIdsByName = {};
  final Set<String> _loadedModelBrands = {};
  String _selectedBodyType = "Select";
  String _selectedExteriorColor = "Select";
  List<String> _selectedFeatures = [];
  final Set<String> _hiddenManufacturers = {};
  final Set<String> _hiddenModels = {};
  final Set<String> _hiddenBodyTypes = {};
  final Set<String> _hiddenExteriorColors = {};
  final Set<String> _hiddenFeatures = {};

  final List<String> _manufacturers = [];

  final Map<String, List<String>> _modelsByManufacturer = {};

  final List<String> _bodyTypes = [];

  final List<Map<String, dynamic>> _exteriorColors = [];

  final List<String> _featuresList = [];

  // Primary Details Controllers
  final _rcNumberCtrl = TextEditingController();
  final _carNameCtrl = TextEditingController();
  final _ownerNameCtrl = TextEditingController();
  final _engineCcCtrl = TextEditingController();
  final _grossWeightCtrl = TextEditingController();
  final _unladenWeightCtrl = TextEditingController();
  final _cylindersCtrl = TextEditingController();
  final _insuranceCompanyCtrl = TextEditingController();
  final _policyNumberCtrl = TextEditingController();
  final _engineNumberCtrl = TextEditingController();
  final _chassisNumberCtrl = TextEditingController();
  final _financerCtrl = TextEditingController();
  final _makeYearCtrl = TextEditingController();
  final _askingPriceCtrl = TextEditingController();
  final _discountCtrl = TextEditingController();
  final _mileageCtrl = TextEditingController();
  final _kmDrivenCtrl = TextEditingController();
  final _descriptionCtrl = TextEditingController();

  // Date Controllers
  final _fitnessValidUptoCtrl = TextEditingController();
  final _registrationDateCtrl = TextEditingController();
  final _insuranceExpiryCtrl = TextEditingController();
  final _puccValidUptoCtrl = TextEditingController();

  // SEO Controllers
  final _metaTitleCtrl = TextEditingController();
  final _permanentUrlSlugCtrl = TextEditingController(text: "caruid979");
  final _metaKeywordsCtrl = TextEditingController();
  final _metaDescriptionCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    final cleanUid =
        widget.carUid.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '');
    _permanentUrlSlugCtrl.text = cleanUid.isNotEmpty ? cleanUid : "caruid979";
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _loadPublishingOptions();
        _loadMasterBrands();
        _loadMasterBodyTypes();
        _loadMasterColors();
        _loadMasterFeatures();
        _loadMasterRtoRules();
        _loadMasterTcsRules();
        _loadMasterHomeSections();
        _loadCarsMetaOptions();
      }
    });
    if (_isEditMode) {
      final apiId = widget.carApiId?.trim();
      if (apiId != null && apiId.isNotEmpty) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _loadCarDetail(apiId);
        });
      }
    }
  }

  Future<void> _refreshMasterData() async {
    context.read<InventoryViewModel>().invalidateMasterCache();
    await Future.wait([
      _loadPublishingOptions(),
      _loadMasterBrands(),
      _loadMasterBodyTypes(),
      _loadMasterColors(),
      _loadMasterFeatures(),
      _loadMasterRtoRules(),
      _loadMasterTcsRules(),
      _loadMasterHomeSections(),
      _loadCarsMetaOptions(),
    ]);
    if (_isEditMode) {
      final apiId = widget.carApiId?.trim();
      if (apiId != null && apiId.isNotEmpty) {
        await _loadCarDetail(apiId);
      }
    }
  }

  Future<void> _loadCarDetail(String carId) async {
    setState(() => _isLoadingCarDetail = true);
    try {
      final detail =
          await context.read<InventoryViewModel>().fetchCarDetail(carId);
      if (!mounted || detail == null) return;
      setState(() => _applyCarDetail(detail));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            "Failed to load car details: ${e.toString().replaceFirst('Exception: ', '')}",
            style: GoogleFonts.poppins(fontSize: 12),
          ),
          backgroundColor: const Color(0xFFEF4444),
        ),
      );
    } finally {
      if (mounted) setState(() => _isLoadingCarDetail = false);
    }
  }

  Future<void> _loadPublishingOptions() async {
    try {
      final data =
          await context.read<InventoryViewModel>().fetchPublishingOptions();
      if (!mounted || data == null) return;
      setState(() => _applyPublishingOptions(data));
    } catch (_) {
      // Keep default fallback publishing options if API fails
    }
  }

  Future<void> _loadMasterBrands() async {
    try {
      final brandItems =
          await context.read<InventoryViewModel>().fetchMasterBrandsWithIds();
      if (!mounted || brandItems.isEmpty) return;
      final brands = <String>[];
      setState(() {
        for (final item in brandItems) {
          final name = item['name'] ?? '';
          final id = item['id'] ?? '';
          final image = item['image'] ?? '';
          if (name.isNotEmpty) {
            brands.add(name);
            if (id.isNotEmpty) {
              _brandIdsByName[name.toLowerCase()] = id;
            }
            if (image.isNotEmpty) {
              _brandImagesByName[name.toLowerCase()] = image;
            }
          }
        }
        if (brands.isNotEmpty) {
          _manufacturers
            ..clear()
            ..addAll(brands);
        }
        if (_selectedManufacturer != "Select" &&
            _selectedManufacturer.isNotEmpty &&
            !_manufacturers.contains(_selectedManufacturer)) {
          _manufacturers.insert(0, _selectedManufacturer);
        }
      });
      if (_selectedManufacturer != "Select" &&
          _selectedManufacturer.isNotEmpty &&
          !_loadedModelBrands.contains(_selectedManufacturer.toLowerCase())) {
        _loadModelsForBrand(_selectedManufacturer);
      }
    } catch (_) {
      // Keep default fallback manufacturers if API fails
    }
  }

  Future<void> _loadModelsForBrand(
    String brandName, {
    String? explicitBrandId,
  }) async {
    final cleanName = brandName.trim();
    if (cleanName.isEmpty || cleanName == "Select") return;
    final brandId =
        (explicitBrandId != null && explicitBrandId.trim().isNotEmpty)
            ? explicitBrandId.trim()
            : _brandIdsByName[cleanName.toLowerCase()];
    if (brandId == null || brandId.isEmpty) return;
    try {
      final modelItems = await context
          .read<InventoryViewModel>()
          .fetchMasterModelsWithIds(brandId: brandId);
      if (!mounted) return;
      _loadedModelBrands.add(cleanName.toLowerCase());
      if (modelItems.isEmpty) return;
      final models = <String>[];
      setState(() {
        for (final item in modelItems) {
          final name = item['name'] ?? '';
          final id = item['id'] ?? '';
          if (name.isNotEmpty) {
            models.add(name);
            if (id.isNotEmpty) {
              _modelIdsByName[
                  '${cleanName.toLowerCase()}::${name.toLowerCase()}'] = id;
              _modelIdsByName[name.toLowerCase()] = id;
            }
          }
        }
        final merged = List<String>.from(models);
        if (_selectedManufacturer == cleanName &&
            _selectedModel.isNotEmpty &&
            _selectedModel != "Select manufacturer first" &&
            _selectedModel != "Select model" &&
            !merged.contains(_selectedModel)) {
          merged.insert(0, _selectedModel);
        }
        _modelsByManufacturer[cleanName] = merged;
      });
    } catch (_) {
      // Keep existing fallback models if API fails
    }
  }

  Color _parseColorValue(String hex, String name) {
    final cleaned = hex.replaceAll('#', '').trim();
    if (cleaned.length == 6 || cleaned.length == 8) {
      final fullHex = cleaned.length == 6 ? 'FF$cleaned' : cleaned;
      final parsed = int.tryParse(fullHex, radix: 16);
      if (parsed != null) return Color(parsed);
    }
    final lower = name.toLowerCase();
    if (lower.contains('white')) return Colors.white;
    if (lower.contains('silver')) return const Color(0xFFC0C0C0);
    if (lower.contains('grey') || lower.contains('gray')) {
      return const Color(0xFF808080);
    }
    if (lower.contains('black')) return const Color(0xFF1E293B);
    if (lower.contains('red')) return const Color(0xFFDC2626);
    if (lower.contains('blue')) return const Color(0xFF2563EB);
    if (lower.contains('brown')) return const Color(0xFF78350F);
    if (lower.contains('gold') || lower.contains('beige')) {
      return const Color(0xFFD4AF37);
    }
    if (lower.contains('green')) return const Color(0xFF16A34A);
    if (lower.contains('orange')) return const Color(0xFFEA580C);
    if (lower.contains('yellow')) return const Color(0xFFCA8A04);
    return const Color(0xFF94A3B8);
  }

  Future<void> _loadMasterColors() async {
    try {
      final colors =
          await context.read<InventoryViewModel>().fetchMasterColors();
      if (!mounted || colors.isEmpty) return;
      setState(() {
        _exteriorColors
          ..clear()
          ..addAll(colors.map((c) {
            final name = c['name'] ?? '';
            final id = c['id'] ?? '';
            if (name.isNotEmpty && id.isNotEmpty) {
              _colorIdsByName[name.toLowerCase()] = id;
            }
            final colorVal = _parseColorValue(c['hex'] ?? '', name);
            return {
              "name": name,
              "color": colorVal,
              "border": colorVal.computeLuminance() > 0.8,
            };
          }));
        if (_selectedExteriorColor != "Select" &&
            _selectedExteriorColor.isNotEmpty &&
            !_exteriorColors.any((e) => e["name"] == _selectedExteriorColor)) {
          final colorVal = _parseColorValue('', _selectedExteriorColor);
          _exteriorColors.insert(0, {
            "name": _selectedExteriorColor,
            "color": colorVal,
            "border": colorVal.computeLuminance() > 0.8,
          });
        }
      });
    } catch (_) {
      // Keep default fallback colors if API fails
    }
  }

  Future<void> _loadMasterFeatures() async {
    try {
      final featureItems =
          await context.read<InventoryViewModel>().fetchMasterFeaturesWithIds();
      if (!mounted || featureItems.isEmpty) return;
      final features = <String>[];
      setState(() {
        for (final item in featureItems) {
          final name = item['name'] ?? '';
          final id = item['id'] ?? '';
          if (name.isNotEmpty) {
            features.add(name);
            if (id.isNotEmpty) {
              _featureIdsByName[name.toLowerCase()] = id;
            }
          }
        }
        if (features.isNotEmpty) {
          _featuresList
            ..clear()
            ..addAll(features);
        }
        for (final sel in _selectedFeatures) {
          if (sel.isNotEmpty && !_featuresList.contains(sel)) {
            _featuresList.insert(0, sel);
          }
        }
      });
    } catch (_) {
      // Keep default fallback features if API fails
    }
  }

  Future<void> _loadMasterBodyTypes() async {
    try {
      final bodyTypeItems = await context
          .read<InventoryViewModel>()
          .fetchMasterBodyTypesWithImages();
      if (!mounted || bodyTypeItems.isEmpty) return;
      final bodyTypes = <String>[];
      setState(() {
        for (final item in bodyTypeItems) {
          final name = item['name'] ?? '';
          final id = item['id'] ?? '';
          final image = item['image'] ?? '';
          if (name.isNotEmpty) {
            bodyTypes.add(name);
            if (id.isNotEmpty) {
              _bodyTypeIdsByName[name.toLowerCase()] = id;
            }
            if (image.isNotEmpty) {
              _bodyTypeImagesByName[name.toLowerCase()] = image;
            }
          }
        }
        if (bodyTypes.isNotEmpty) {
          _bodyTypes
            ..clear()
            ..addAll(bodyTypes);
        }
        if (_selectedBodyType != "Select" &&
            _selectedBodyType.isNotEmpty &&
            !_bodyTypes.contains(_selectedBodyType)) {
          _bodyTypes.insert(0, _selectedBodyType);
        }
      });
    } catch (_) {
      // Keep default fallback body types if API fails
    }
  }

  Future<void> _loadMasterRtoRules() async {
    try {
      final data =
          await context.read<InventoryViewModel>().fetchMasterRtoRulesData();
      if (!mounted) return;
      final rules =
          List<Map<String, dynamic>>.from(data['rules'] as List? ?? const []);
      final statesFromApi =
          List<String>.from(data['states'] as List? ?? const []);
      if (rules.isEmpty && statesFromApi.isEmpty) return;
      setState(() {
        if (rules.isNotEmpty) {
          _rtoRulesList
            ..clear()
            ..addAll(rules.map((r) {
              final rawMax = r['maxPrice']?.toString() ?? '0';
              final numVal = double.tryParse(rawMax.replaceAll(',', ''));
              final formattedMax = numVal != null
                  ? NumberFormat('#,##0', 'en_US').format(numVal)
                  : rawMax;
              return {
                'state': r['state']?.toString() ?? '',
                'maxPrice': formattedMax,
                'percentage': r['percentage']?.toString() ?? '0',
              };
            }));
          final formattedRules = _rtoRulesList
              .map((r) =>
                  "${r['state']}: Max ₹${r['maxPrice']} (${r['percentage']}%)")
              .toList();
          if (formattedRules.isNotEmpty &&
              !formattedRules.contains(_selectedRtoRule)) {
            _selectedRtoRule = formattedRules.first;
          }
        }
        final combinedStates = <String>[
          ...statesFromApi,
          ..._rtoRulesList
              .map((r) => r['state']?.toString().trim() ?? '')
              .where((s) => s.isNotEmpty),
        ];
        final uniqueStates = <String>[];
        for (final st in combinedStates) {
          if (st.toLowerCase() != 'state' &&
              !uniqueStates.any((e) => e.toLowerCase() == st.toLowerCase())) {
            uniqueStates.add(st);
          }
        }
        if (uniqueStates.isNotEmpty) {
          _indianStates
            ..clear()
            ..add("State")
            ..addAll(uniqueStates);
          if (_editRtoState != "State" &&
              _editRtoState.isNotEmpty &&
              !_indianStates.contains(_editRtoState)) {
            _indianStates.add(_editRtoState);
          }
          if (_newRtoState != "State" &&
              _newRtoState.isNotEmpty &&
              !_indianStates.contains(_newRtoState)) {
            _indianStates.add(_newRtoState);
          }
        }
      });
    } catch (_) {
      // Keep default fallback RTO rules if API fails
    }
  }

  Future<void> _loadMasterTcsRules() async {
    try {
      final rules =
          await context.read<InventoryViewModel>().fetchMasterTcsRules();
      if (!mounted || rules.isEmpty) return;
      setState(() {
        _tcsRulesList
          ..clear()
          ..addAll(rules.map((r) {
            final rawAbove = r['abovePrice']?.toString() ?? '0';
            final numVal = double.tryParse(rawAbove.replaceAll(',', ''));
            final formattedAbove = numVal != null
                ? NumberFormat('#,##0', 'en_US').format(numVal)
                : rawAbove;
            return {
              'abovePrice': formattedAbove,
              'percentage': r['percentage']?.toString() ?? '0',
            };
          }));
        final formattedRules = _tcsRulesList
            .map((r) => "Above ₹${r['abovePrice']} @ ${r['percentage']}%")
            .toList();
        if (formattedRules.isNotEmpty &&
            !formattedRules.contains(_selectedTcsRule)) {
          _selectedTcsRule = formattedRules.first;
        }
      });
    } catch (_) {
      // Keep default fallback TCS rules if API fails
    }
  }

  Future<void> _loadMasterHomeSections() async {
    try {
      final sections =
          await context.read<InventoryViewModel>().fetchMasterHomeSections();
      if (!mounted || sections.isEmpty) return;
      setState(() {
        _homeSectionsList
          ..clear()
          ..addAll(sections);
        for (final s in sections) {
          final name = (s['name'] ?? '').toString().trim();
          final id = (s['id'] ?? '').toString().trim();
          if (name.isNotEmpty && id.isNotEmpty) {
            _homeSectionIdsByName[name.toLowerCase()] = id;
          }
        }
        for (final sel in _selectedHomeSections) {
          if (sel.isNotEmpty &&
              !_homeSectionsList.any((s) => s['name'] == sel)) {
            _homeSectionsList.insert(0, {'name': sel, 'hasPriceTabs': false});
          }
        }
      });
    } catch (_) {
      // Keep default fallback home sections if API fails
    }
  }

  List<String> _extractOptionStrings(dynamic raw,
      {bool includeIdSuffix = false}) {
    final result = <String>[];
    if (raw is List) {
      for (final item in raw) {
        if (item is String) {
          final s = item.trim();
          if (s.isNotEmpty && !result.contains(s)) result.add(s);
        } else if (item is Map) {
          final map = Map<String, dynamic>.from(item);
          final label = _pickField(map, [
            'label',
            'name',
            'full_name',
            'business_name',
            'dealership_name',
            'company_name',
            'dealer_name',
            'agent_name',
            'display_name',
            'username',
            'title',
            'text',
            'value',
          ]);
          if (label.isEmpty) continue;
          final id = _pickField(map, [
            'id',
            'dealer_id',
            'location_id',
            'assigned_dealer_id',
            'administrator_id',
            'agent_id',
            'branch_id',
            'user_id',
            'value',
          ]);
          final formatted =
              (includeIdSuffix && id.isNotEmpty && !label.contains('[#'))
                  ? '$label [#$id]'
                  : label;
          if (!result.contains(formatted)) result.add(formatted);
        }
      }
    } else if (raw is Map) {
      final nested =
          raw['data'] ?? raw['items'] ?? raw['list'] ?? raw['options'];
      if (nested is List || nested is Map) {
        return _extractOptionStrings(nested, includeIdSuffix: includeIdSuffix);
      }
      for (final entry in raw.entries) {
        final keyStr = entry.key.toString().trim();
        final val = entry.value;
        if (val is Map) {
          final map = Map<String, dynamic>.from(val);
          final label = _pickField(map, [
            'label',
            'name',
            'full_name',
            'dealer_name',
            'agent_name',
            'title',
            'text',
            'value',
          ]);
          if (label.isEmpty) continue;
          final id =
              _pickField(map, ['id', 'dealer_id', 'location_id']).isNotEmpty
                  ? _pickField(map, ['id', 'dealer_id', 'location_id'])
                  : (RegExp(r'^\d+$').hasMatch(keyStr) ? keyStr : '');
          final formatted =
              (includeIdSuffix && id.isNotEmpty && !label.contains('[#'))
                  ? '$label [#$id]'
                  : label;
          if (!result.contains(formatted)) result.add(formatted);
        } else {
          final s = (val ?? entry.key).toString().trim();
          if (s.isEmpty) continue;
          final formatted = (includeIdSuffix &&
                  RegExp(r'^\d+$').hasMatch(keyStr) &&
                  !s.contains('[#'))
              ? '$s [#$keyStr]'
              : s;
          if (!result.contains(formatted)) result.add(formatted);
        }
      }
    }
    return result;
  }

  void _applyPublishingOptions(Map<String, dynamic> data) {
    List<String> locations = [];
    for (final key in const [
      'team',
      'teams',
      'locations',
      'location_options',
      'assigned_dealers',
      'dealers',
      'dealer_options',
      'showrooms',
      'hubs',
      'branches',
      'agents',
      'administrators',
      'partners',
      'vendors',
      'clients',
      'users',
    ]) {
      final extracted = _extractOptionStrings(data[key], includeIdSuffix: true);
      if (extracted.isNotEmpty) {
        locations = extracted;
        break;
      }
    }
    if (locations.isEmpty) {
      const nonLocationKeys = {
        'statuses',
        'status_options',
        'publishing_statuses',
        'publishing_options',
        'home_visibilities',
        'homepage_options',
        'homepage_visibility',
        'visibility_options',
        'homepage',
        'rto_rules',
        'tcs_rules',
      };
      for (final entry in data.entries) {
        if (!nonLocationKeys.contains(entry.key.toLowerCase()) &&
            (entry.value is List || entry.value is Map)) {
          final extracted =
              _extractOptionStrings(entry.value, includeIdSuffix: true);
          if (extracted.isNotEmpty) {
            locations = extracted;
            break;
          }
        }
      }
    }
    if (locations.isNotEmpty) {
      _locationOptions
        ..clear()
        ..addAll(locations);
      if (_isEditMode && _carLocationId.isNotEmpty) {
        final byId = _locationOptions.firstWhere(
          (opt) => opt.contains('[#$_carLocationId]'),
          orElse: () => '',
        );
        if (byId.isNotEmpty) {
          _selectedLocationWithId = byId;
          _location = byId.replaceAll(RegExp(r'\s*\[#\d+\]'), '').trim();
        }
      }
      if (!_locationOptions.contains(_selectedLocationWithId)) {
        final locMatch = _location.trim().isNotEmpty
            ? _locationOptions.firstWhere(
                (opt) =>
                    opt.toLowerCase().contains(_location.trim().toLowerCase()),
                orElse: () => '',
              )
            : '';
        if (_isEditMode && locMatch.isNotEmpty) {
          _selectedLocationWithId = locMatch;
          _location = locMatch.replaceAll(RegExp(r'\s*\[#\d+\]'), '').trim();
        } else if (_isEditMode && _location.trim().isNotEmpty) {
          if (_selectedLocationWithId.trim().isEmpty) {
            _selectedLocationWithId = _carLocationId.isNotEmpty
                ? '${_location.trim()} [#$_carLocationId]'
                : _location.trim();
          }
          _locationOptions.insert(0, _selectedLocationWithId);
        } else {
          _selectedLocationWithId = _locationOptions.first;
          _location = _selectedLocationWithId
              .replaceAll(RegExp(r'\s*\[#\d+\]'), '')
              .trim();
        }
      }
      final extractedLocId = _extractTaggedId(_selectedLocationWithId);
      if (extractedLocId.isNotEmpty) {
        _carLocationId = extractedLocId;
      }
    }

    final statuses = _extractOptionStrings(
      data['statuses'] ??
          data['status_options'] ??
          data['publishing_statuses'] ??
          data['publishing_options'],
    );
    if (statuses.isNotEmpty) {
      _statusOptionsList
        ..clear()
        ..addAll(statuses);
      _publishingOptions
        ..clear()
        ..addAll(statuses);
      final matchedCurrent = _statusOptionsList.firstWhere(
        (s) => s.toLowerCase() == _publishingStatus.toLowerCase(),
        orElse: () => '',
      );
      if (matchedCurrent.isNotEmpty) {
        _publishingStatus = matchedCurrent;
      } else if (!_isEditMode) {
        _publishingStatus = _statusOptionsList.firstWhere(
          (s) {
            final l = s.toLowerCase();
            return (l.contains('publish') || l == 'active') &&
                !l.contains('inact');
          },
          orElse: () => _statusOptionsList.first,
        );
      } else {
        _publishingStatus = _statusOptionsList.first;
      }
      _tempPublishingStatus = _publishingStatus;
    }

    final homepage = _extractOptionStrings(
      data['home_visibilities'] ??
          data['homepage_options'] ??
          data['homepage_visibility'] ??
          data['visibility_options'] ??
          data['homepage'],
    );
    if (homepage.isNotEmpty) {
      _homepageOptionsList
        ..clear()
        ..addAll(homepage);
      if (!_homepageOptionsList.contains(_homepageVisibility)) {
        _homepageVisibility = _homepageOptionsList.first;
      }
      if (!_homepageOptionsList.contains(_tempHomepageVisibility)) {
        _tempHomepageVisibility = _homepageVisibility;
      }
    }
  }

  String _pickField(Map<String, dynamic> data, List<String> keys) {
    for (final key in keys) {
      final val = data[key];
      if (val is Map) {
        final nested = (val['name'] ??
                val['full_name'] ??
                val['company_name'] ??
                val['dealer_name'] ??
                val['agent_name'] ??
                val['title'] ??
                val['label'] ??
                val['username'] ??
                val['value'] ??
                '')
            .toString()
            .trim();
        if (nested.isNotEmpty && nested.toLowerCase() != 'null') return nested;
      } else if (val != null) {
        final s = val.toString().trim();
        if (s.isNotEmpty && s.toLowerCase() != 'null') return s;
      }
    }
    return '';
  }

  String _matchDropdown(String raw, List<String> options, String fallback) {
    if (raw.isEmpty) return fallback;
    final lower = raw.toLowerCase();
    for (final opt in options) {
      if (opt.toLowerCase() == lower) return opt;
    }
    for (final opt in options) {
      if (opt.toLowerCase().contains(lower) ||
          lower.contains(opt.toLowerCase())) {
        return opt;
      }
    }
    return fallback;
  }

  String _findNameById(
      Map<String, String> idMap, String id, List<String> candidates) {
    if (id.isEmpty) return '';
    for (final entry in idMap.entries) {
      if (entry.value == id && !entry.key.contains('::')) {
        return candidates.firstWhere(
          (c) => c.toLowerCase() == entry.key,
          orElse: () => entry.key,
        );
      }
    }
    return '';
  }

  String _findModelNameById(String brandName, String modelId) {
    if (brandName.isEmpty || modelId.isEmpty) return '';
    final prefix = '${brandName.toLowerCase()}::';
    final models = _modelsByManufacturer[brandName] ?? const <String>[];
    for (final entry in _modelIdsByName.entries) {
      if (entry.value == modelId && entry.key.startsWith(prefix)) {
        final lowerName = entry.key.substring(prefix.length);
        return models.firstWhere(
          (m) => m.toLowerCase() == lowerName,
          orElse: () => lowerName,
        );
      }
    }
    return '';
  }

  void _applyCarDetail(Map<String, dynamic> data) {
    final merged = <String, dynamic>{};
    for (final nestedKey in const ['specifications', 'pricing', 'owner']) {
      final nested = data[nestedKey];
      if (nested is Map) {
        for (final entry in nested.entries) {
          final k = entry.key.toString();
          if (!merged.containsKey(k) && entry.value != null) {
            merged[k] = entry.value;
          }
        }
      }
    }
    for (final entry in data.entries) {
      if (entry.value != null) {
        merged[entry.key] = entry.value;
      }
    }

    final carName =
        _pickField(merged, ['car_name', 'title', 'make_model', 'name']);
    final rawBrandName = _pickField(
        merged, ['brand', 'make', 'manufacturer', 'brand_name', 'maker_name']);
    final rawModelName = _pickField(
        merged, ['model', 'model_name', 'brand_model', 'maker_model']);
    final rcNum = _pickField(merged, [
      'rc_number',
      'registration_number',
      'license_plate',
      'reg_no',
      'reg_number',
    ]).toUpperCase();
    final owner = _pickField(merged, ['owner_name', 'seller_name']);
    String year = _pickField(
        merged, ['make_year', 'year', 'model_year', 'manufacturing_year']);
    if (year.isEmpty) {
      final rawDateForYear = _pickField(merged, [
        'manufacturing_date',
        'manufacturing_date_formatted',
        'registration_date',
        'reg_date',
      ]);
      if (rawDateForYear.isNotEmpty) {
        year = RegExp(r'\b(19|20)\d{2}\b')
                .firstMatch(rawDateForYear)
                ?.group(0) ??
            RegExp(r'\d{4}').firstMatch(rawDateForYear)?.group(0) ??
            '';
      }
    }
    final price = _pickField(merged, [
      'used_price',
      'asking_price',
      'selling_price',
      'price',
      'expected_price',
    ]);
    final discount = _pickField(
        merged, ['discount', 'discount_percentage', 'discount_amount']);
    final mileage = _pickField(merged, ['mileage', 'fuel_efficiency']);
    final km =
        _pickField(merged, ['km_driven', 'kms_driven', 'driven', 'odometer']);
    final desc = _pickField(merged, ['description', 'remarks', 'notes']);

    if (rcNum.isNotEmpty) _rcNumberCtrl.text = rcNum;
    if (owner.isNotEmpty && owner.toUpperCase() != 'DUMMY') {
      _ownerNameCtrl.text = owner;
    }
    if (year.isNotEmpty) _makeYearCtrl.text = year;
    if (price.isNotEmpty) _askingPriceCtrl.text = price;
    if (discount.isNotEmpty) _discountCtrl.text = discount;
    if (mileage.isNotEmpty) _mileageCtrl.text = mileage;
    if (km.isNotEmpty) _kmDrivenCtrl.text = km;
    if (desc.isNotEmpty) _descriptionCtrl.text = desc;

    String cleanNumeric(String val) {
      final stripped = val.replaceAll(RegExp(r'[^0-9.]'), '');
      return stripped.replaceFirst(RegExp(r'\.00$'), '');
    }

    final engineCc = _pickField(merged, ['engine_cc', 'cubic_capacity', 'cc']);
    final grossWt = _pickField(merged, ['gross_weight']);
    final unladenWt = _pickField(merged, ['unladen_weight']);
    final cylinders = _pickField(merged, ['cylinders', 'no_of_cylinders']);
    final insComp = _pickField(merged, ['insurance_company', 'insurer']);
    final policyNo = _pickField(
        merged, ['policy_number', 'insurance_policy', 'insurance_policy_no']);
    final engineNo = _pickField(merged, ['engine_number', 'engine_no']);
    final chassisNo = _pickField(merged, ['chassis_number', 'chassis_no']);
    final financer =
        _pickField(merged, ['financer', 'financier', 'hypothecated_to']);
    if (engineCc.isNotEmpty) {
      final cleaned = cleanNumeric(engineCc);
      _engineCcCtrl.text = cleaned.isNotEmpty ? cleaned : engineCc;
    }
    if (grossWt.isNotEmpty) {
      final cleaned = cleanNumeric(grossWt);
      _grossWeightCtrl.text = cleaned.isNotEmpty ? cleaned : grossWt;
    }
    if (unladenWt.isNotEmpty) {
      final cleaned = cleanNumeric(unladenWt);
      _unladenWeightCtrl.text = cleaned.isNotEmpty ? cleaned : unladenWt;
    }
    if (cylinders.isNotEmpty) _cylindersCtrl.text = cylinders;
    if (insComp.isNotEmpty) _insuranceCompanyCtrl.text = insComp;
    if (policyNo.isNotEmpty) _policyNumberCtrl.text = policyNo;
    if (engineNo.isNotEmpty) _engineNumberCtrl.text = engineNo;
    if (chassisNo.isNotEmpty) _chassisNumberCtrl.text = chassisNo;
    if (financer.isNotEmpty) _financerCtrl.text = financer;

    final fitness = _pickField(merged,
        ['fitness_valid_upto', 'fit_up_to', 'fitness_certificate_validity']);
    final regDate = _pickField(merged, ['registration_date', 'reg_date']);
    final insExp =
        _pickField(merged, ['insurance_expiry', 'insurance_valid_upto']);
    final pucc =
        _pickField(merged, ['pucc_valid_upto', 'pucc_upto', 'puc_valid_upto']);
    if (fitness.isNotEmpty) _fitnessValidUptoCtrl.text = fitness;
    if (regDate.isNotEmpty) _registrationDateCtrl.text = regDate;
    if (insExp.isNotEmpty) _insuranceExpiryCtrl.text = insExp;
    if (pucc.isNotEmpty) _puccValidUptoCtrl.text = pucc;

    final metaTitle = _pickField(data, ['meta_title']);
    final slug = _pickField(data, ['slug', 'url_slug']);
    final metaKeywords = _pickField(data, ['meta_keywords']);
    final metaDesc = _pickField(data, ['meta_description']);
    if (metaTitle.isNotEmpty) _metaTitleCtrl.text = metaTitle;
    if (slug.isNotEmpty) _permanentUrlSlugCtrl.text = slug;
    if (metaKeywords.isNotEmpty) _metaKeywordsCtrl.text = metaKeywords;
    if (metaDesc.isNotEmpty) _metaDescriptionCtrl.text = metaDesc;

    String brandId = '';
    for (final key in const ['brand', 'make', 'manufacturer']) {
      final rawBrand = data[key];
      if (rawBrand is Map && rawBrand['id'] != null) {
        brandId = rawBrand['id'].toString().trim();
        break;
      }
    }
    if (brandId.isEmpty) {
      brandId = _pickField(
          merged, ['matched_brand_id', 'brand_id', 'manufacturer_id']);
    }

    String resolvedBrand = _findNameById(_brandIdsByName, brandId, _manufacturers);
    if (resolvedBrand.isEmpty && rawBrandName.isNotEmpty) {
      resolvedBrand = _matchDropdown(rawBrandName, _manufacturers, rawBrandName);
    }

    String resolvedModel = '';
    if (resolvedBrand.isNotEmpty) {
      if (!_manufacturers.contains(resolvedBrand)) {
        _manufacturers.insert(0, resolvedBrand);
      }
      _selectedManufacturer = resolvedBrand;
      if (brandId.isNotEmpty) {
        _brandIdsByName[resolvedBrand.toLowerCase()] = brandId;
      }
      String modelId = '';
      for (final key in const ['model', 'car_model']) {
        final rawModel = data[key];
        if (rawModel is Map && rawModel['id'] != null) {
          modelId = rawModel['id'].toString().trim();
          break;
        }
      }
      if (modelId.isEmpty) {
        modelId = _pickField(merged, ['matched_model_id', 'model_id']);
      }
      resolvedModel = _findModelNameById(_selectedManufacturer, modelId);
      if (resolvedModel.isEmpty && rawModelName.isNotEmpty) {
        final models = _modelsByManufacturer[_selectedManufacturer] ?? [];
        resolvedModel = _matchDropdown(rawModelName, models, rawModelName);
      }
      if (resolvedModel.isNotEmpty) {
        final models = _modelsByManufacturer[_selectedManufacturer] ?? [];
        if (!models.contains(resolvedModel)) {
          _modelsByManufacturer[_selectedManufacturer] = [
            resolvedModel,
            ...models
          ];
        }
        _selectedModel = resolvedModel;
        if (modelId.isNotEmpty) {
          _modelIdsByName[
                  '${_selectedManufacturer.toLowerCase()}::${resolvedModel.toLowerCase()}'] =
              modelId;
          _modelIdsByName[resolvedModel.toLowerCase()] = modelId;
        }
      }
      _loadModelsForBrand(
        _selectedManufacturer,
        explicitBrandId: brandId.isNotEmpty ? brandId : null,
      );
    }

    if (carName.isNotEmpty) {
      _carNameCtrl.text = carName;
    } else {
      final displayBrand = resolvedBrand.isNotEmpty ? resolvedBrand : rawBrandName;
      final displayModel = resolvedModel.isNotEmpty ? resolvedModel : rawModelName;
      if (displayBrand.isNotEmpty || displayModel.isNotEmpty) {
        _carNameCtrl.text =
            [displayBrand, displayModel].where((e) => e.isNotEmpty).join(' ');
      }
    }

    final locName = _pickField(data, [
      'location',
      'assigned_dealer_name',
      'assigned_dealer',
      'administrator_name',
      'administrator',
      'dealer_name',
      'dealer',
      'showroom_name',
      'showroom',
      'branch_name',
      'branch',
      'hub',
      'agent_name',
      'agent',
      'company_name',
    ]);
    String locId = _pickField(data, [
      'location_id',
      'dealer_id',
      'assigned_dealer_id',
      'administrator_id',
      'branch_id',
      'user_id',
    ]);
    if (locId.isEmpty) {
      for (final key in const [
        'location',
        'assigned_dealer',
        'administrator',
        'dealer',
        'showroom',
        'branch',
        'user',
      ]) {
        final rawLoc = data[key];
        if (rawLoc is Map && rawLoc['id'] != null) {
          locId = rawLoc['id'].toString().trim();
          break;
        }
      }
    }
    _carLocationId = locId;
    if (locName.isNotEmpty || locId.isNotEmpty) {
      final cleanLocName =
          locName.replaceAll(RegExp(r'\s*\[#\d+\]'), '').trim();
      final matchedLoc = _locationOptions.firstWhere(
        (opt) =>
            (cleanLocName.isNotEmpty &&
                opt.toLowerCase().contains(cleanLocName.toLowerCase())) ||
            (locId.isNotEmpty && opt.contains('[#$locId]')),
        orElse: () => '',
      );
      if (matchedLoc.isNotEmpty) {
        _selectedLocationWithId = matchedLoc;
        _location = matchedLoc.replaceAll(RegExp(r'\s*\[#\d+\]'), '').trim();
      } else if (cleanLocName.isNotEmpty) {
        _location = cleanLocName;
        _selectedLocationWithId =
            locId.isNotEmpty ? '$_location [#$locId]' : _location;
        if (!_locationOptions.contains(_selectedLocationWithId)) {
          _locationOptions.insert(0, _selectedLocationWithId);
        }
      }
    }

    String pubStatus =
        _pickField(data, ['publishing_status', 'publish_status', 'status']);
    if (pubStatus.isEmpty) {
      final activeFlag = data['is_active'] ?? data['is_published'];
      if (activeFlag == false || activeFlag == 0 || activeFlag == '0') {
        pubStatus = 'Inactive';
      } else if (activeFlag == true || activeFlag == 1 || activeFlag == '1') {
        pubStatus = 'Published';
      }
    } else if (pubStatus == '0') {
      pubStatus = 'Inactive';
    } else if (pubStatus == '1') {
      pubStatus = 'Published';
    }
    if (pubStatus.isNotEmpty) {
      final matchedStatus =
          _matchDropdown(pubStatus, _publishingOptions, pubStatus);
      if (!_publishingOptions.contains(matchedStatus)) {
        _publishingOptions.insert(0, matchedStatus);
      }
      if (!_statusOptionsList.contains(matchedStatus)) {
        _statusOptionsList.insert(0, matchedStatus);
      }
      _publishingStatus = matchedStatus;
      _tempPublishingStatus = matchedStatus;
    }

    final rawHomepage = data['home_visibility'] ??
        data['homepage'] ??
        data['homepage_visibility'] ??
        data['home_page_visibility'] ??
        data['homepage_status'] ??
        data['show_on_homepage'] ??
        data['is_homepage'] ??
        data['visibility'];
    if (rawHomepage != null) {
      String hpStr = rawHomepage.toString().trim().toLowerCase();
      if (hpStr == 'true' ||
          hpStr == '1' ||
          hpStr == 'yes' ||
          hpStr == 'public') {
        hpStr = 'Show';
      } else if (hpStr == 'false' ||
          hpStr == '0' ||
          hpStr == 'no' ||
          hpStr == 'private') {
        hpStr = 'Hide';
      }
      if (hpStr.isNotEmpty && hpStr != 'null') {
        final matchedHp =
            _matchDropdown(hpStr, _homepageOptionsList, _homepageVisibility);
        _homepageVisibility = matchedHp;
        _tempHomepageVisibility = matchedHp;
      }
    }

    final scheduleVal = _pickField(data, [
      'schedule',
      'schedule_at',
      'scheduled_at',
      'publish_at',
      'publishing_schedule',
      'schedule_date',
      'scheduled_date',
      'publish_date',
      'schedule_time',
      'schedule_datetime',
      'published_at',
    ]);
    if (scheduleVal.isNotEmpty) {
      final cleanSchedule = scheduleVal
          .replaceFirst('T', ' ')
          .replaceAll(RegExp(r'\.\d+Z?$'), '');
      _scheduleOption = cleanSchedule;
      _scheduleCtrl.text = cleanSchedule;
    }

    String addAndMatchOption(
        String raw, List<String> options, String fallback) {
      final matched = _matchDropdown(raw, options, raw);
      if (matched.isNotEmpty && !options.contains(matched)) {
        options.add(matched);
      }
      return matched.isNotEmpty ? matched : fallback;
    }

    final avail = _pickField(data, ['availability', 'car_status']);
    if (avail.isNotEmpty) {
      _status = addAndMatchOption(avail, _statusOptions, _status);
    }

    final vType =
        _pickField(data, ['vehicle_type', 'condition', 'car_type', 'type']);
    if (vType.isNotEmpty) {
      final label =
          vType.toLowerCase().contains('new') ? 'New car' : 'Used car';
      _vehicleType = addAndMatchOption(label, _vehicleTypes, _vehicleType);
    }

    String trans =
        _pickField(merged, ['transmission', 'gear_type', 'gearbox_type']);
    if (trans.isEmpty &&
        (merged.containsKey('license_plate') ||
            merged.containsKey('request_id') ||
            merged['brand_model'] != null)) {
      final transSource =
          _pickField(merged, ['brand_model', 'variant_name', 'model'])
              .toUpperCase();
      trans = RegExp(
                  r'(AMT|AUTOMATIC| AT |^AT | AT$|CVT|DCT|DSG|TIPTRONIC)')
              .hasMatch(transSource)
          ? 'Automatic'
          : 'Manual';
    }
    if (trans.isNotEmpty) {
      _transmission =
          addAndMatchOption(trans, _transmissionOptions, _transmission);
    }

    String fuel = _pickField(merged, ['fuel_type', 'fuel']);
    if (fuel.isNotEmpty) {
      if (fuel.toUpperCase().contains('PETROL') &&
          fuel.toUpperCase().contains('CNG')) {
        fuel = 'Petrol+CNG';
      }
      _fuelType = addAndMatchOption(fuel, _fuelOptions, _fuelType);
    }

    String own = _pickField(
        merged, ['ownership', 'owner_type', 'owner_number', 'owner_count']);
    if (own.isNotEmpty) {
      final ownNum = int.tryParse(own.trim());
      if (ownNum != null) {
        if (ownNum == 1) {
          own = '1st Owner';
        } else if (ownNum == 2) {
          own = '2nd Owner';
        } else if (ownNum == 3) {
          own = '3rd Owner';
        } else {
          own = '${ownNum}th Owner';
        }
      }
      _ownership = addAndMatchOption(own, _ownershipOptions, _ownership);
    }

    final rcSt = _pickField(merged, ['rc_status']);
    if (rcSt.isNotEmpty) {
      _rcStatus = addAndMatchOption(rcSt, _rcStatusOptions, _rcStatus);
    }

    String seats = _pickField(merged, ['seating_capacity', 'seats']);
    if (seats.isNotEmpty) {
      final seatNum = int.tryParse(seats.trim());
      if (seatNum != null) {
        seats = '$seatNum Seater';
      }
      _seatingCapacity =
          addAndMatchOption(seats, _seatingOptions, _seatingCapacity);
    }

    String rto = _pickField(merged, ['rto_code', 'rto']);
    if (rto.isNotEmpty) {
      _rtoCode = addAndMatchOption(rto, _rtoOptions, _rtoCode);
    } else {
      final rtoNameRaw = _pickField(merged, ['rto_name']);
      final plateMatch = RegExp(r'^([A-Z]{2})[- ]?(\d{2})')
          .firstMatch(rcNum.replaceAll(RegExp(r'\s+'), '').toUpperCase());
      if (plateMatch != null) {
        final hyphenPrefix = '${plateMatch.group(1)}-${plateMatch.group(2)}';
        final plainPrefix = '${plateMatch.group(1)}${plateMatch.group(2)}';
        final existingByPrefix = _rtoOptions.firstWhere(
          (opt) {
            final u = opt.toUpperCase();
            return u.startsWith(hyphenPrefix) || u.startsWith(plainPrefix);
          },
          orElse: () => '',
        );
        if (existingByPrefix.isNotEmpty) {
          _rtoCode = existingByPrefix;
        } else {
          final city = rtoNameRaw.split(',').first.trim();
          final label = city.isNotEmpty ? '$hyphenPrefix ($city)' : hyphenPrefix;
          if (!_rtoOptions.contains(label)) {
            _rtoOptions.insert(_rtoOptions.isNotEmpty ? 1 : 0, label);
          }
          _rtoCode = label;
        }
      } else if (rtoNameRaw.isNotEmpty) {
        _rtoCode = addAndMatchOption(rtoNameRaw, _rtoOptions, _rtoCode);
      }
    }

    final rawBt = merged['body_type'];
    final btId = rawBt is Map && rawBt['id'] != null
        ? rawBt['id'].toString().trim()
        : _pickField(merged, ['matched_body_type_id', 'body_type_id']);
    final btNameById = _findNameById(_bodyTypeIdsByName, btId, _bodyTypes);
    final bodyTypeRaw = _pickField(merged, ['body_type', 'body_type_name']);
    final resolvedBodyType =
        btNameById.isNotEmpty ? btNameById : bodyTypeRaw;
    if (resolvedBodyType.isNotEmpty) {
      _selectedBodyType =
          addAndMatchOption(resolvedBodyType, _bodyTypes, _selectedBodyType);
      if (btId.isNotEmpty) {
        _bodyTypeIdsByName[_selectedBodyType.toLowerCase()] = btId;
      }
    }

    final rawColor = merged['color'];
    final cId = rawColor is Map && rawColor['id'] != null
        ? rawColor['id'].toString().trim()
        : _pickField(merged, ['matched_color_id', 'color_id']);
    final colorNames = _exteriorColors
        .map((e) => e['name']?.toString() ?? '')
        .where((s) => s.isNotEmpty)
        .toList();
    final cNameById = _findNameById(_colorIdsByName, cId, colorNames);
    final colorName = cNameById.isNotEmpty
        ? cNameById
        : _pickField(merged, ['color', 'exterior_color', 'color_name']);
    if (colorName.isNotEmpty) {
      final matchedColor = colorNames.firstWhere(
        (n) => n.toLowerCase() == colorName.toLowerCase(),
        orElse: () => colorName,
      );
      if (!_exteriorColors.any((e) => e['name'] == matchedColor)) {
        final colorVal = _parseColorValue('', matchedColor);
        _exteriorColors.insert(0, {
          'name': matchedColor,
          'color': colorVal,
          'border': colorVal.computeLuminance() > 0.8,
        });
      }
      _selectedExteriorColor = matchedColor;
      if (cId.isNotEmpty) {
        _colorIdsByName[matchedColor.toLowerCase()] = cId;
      }
    }

    final rawFeatures = merged['features'];
    if (rawFeatures is List && rawFeatures.isNotEmpty) {
      final parsedFeatures = <String>[];
      for (final f in rawFeatures) {
        if (f is String && f.trim().isNotEmpty) {
          parsedFeatures.add(f.trim());
        } else if (f is Map) {
          final fName =
              (f['name'] ?? f['title'] ?? f['feature'] ?? '').toString().trim();
          final fId = f['id']?.toString().trim() ?? '';
          if (fName.isNotEmpty) {
            parsedFeatures.add(fName);
            if (fId.isNotEmpty) {
              _featureIdsByName[fName.toLowerCase()] = fId;
            }
          }
        }
      }
      if (parsedFeatures.isNotEmpty) {
        _selectedFeatures = parsedFeatures;
        for (final f in parsedFeatures) {
          if (!_featuresList.contains(f)) {
            _featuresList.insert(0, f);
          }
        }
      }
    }

    final rawSpecs = merged['technical_specifications'];
    if (rawSpecs is List && rawSpecs.isNotEmpty) {
      for (final s in rawSpecs) {
        if (s is Map) {
          final specId =
              (s['spec_id'] ?? s['technical_specification_id'] ?? s['id'] ?? '')
                  .toString()
                  .trim();
          final specName = (s['name'] ?? s['label'] ?? '').toString().trim();
          final specVal = (s['value'] ?? '').toString().trim();
          if (specId.isNotEmpty) {
            if (!_selectedNewCarSpecIds.contains(specId)) {
              _selectedNewCarSpecIds.add(specId);
            }
            _newCarSpecValueCtrls[specId]?.dispose();
            _newCarSpecValueCtrls[specId] =
                TextEditingController(text: specVal);
            if (specName.isNotEmpty &&
                !_newCarTechSpecMasters.any((m) => m['id'] == specId)) {
              _newCarTechSpecMasters.add({'id': specId, 'name': specName});
            }
          }
        }
      }
    }

    // Populate existing car photos into _uploadedImages in Edit mode
    _galleryImageIdsByUrl.clear();
    _removedGalleryImageIds.clear();
    final resolvedImages = <String>[];
    String normalizeImageUrl(dynamic raw) {
      var path = raw?.toString().trim() ?? '';
      if (path.isEmpty || path.toLowerCase() == 'null') return '';
      if (!path.startsWith('http://') &&
          !path.startsWith('https://') &&
          !path.startsWith('assets/')) {
        if (path.startsWith('/')) path = path.substring(1);
        path = '${ApiConfig.siteUrl}/$path';
      }
      return path;
    }

    void addImageUrl(dynamic raw, {String? imageId}) {
      final path = normalizeImageUrl(raw);
      if (path.isEmpty) return;
      if (imageId != null && imageId.isNotEmpty) {
        _galleryImageIdsByUrl[path] = imageId;
      }
      if (!resolvedImages.contains(path) && resolvedImages.length < 20) {
        resolvedImages.add(path);
      }
    }

    final rawGallery = data['gallery_images'] ??
        data['images'] ??
        data['gallery'] ??
        data['galleries'] ??
        data['photos'];
    if (rawGallery is List) {
      for (final item in rawGallery) {
        if (item is String) {
          addImageUrl(item);
        } else if (item is Map) {
          final imgId =
              (item['id'] ?? item['gallery_id'] ?? '').toString().trim();
          addImageUrl(
            item['image_url'] ??
                item['image'] ??
                item['image_path'] ??
                item['url'] ??
                item['path'] ??
                item['image_name'],
            imageId: imgId,
          );
        }
      }
    }
    for (final key in [
      'thumb_image',
      'image_url',
      'cover_image',
      'thumbnail',
      'image',
    ]) {
      addImageUrl(data[key]);
    }
    if (resolvedImages.isNotEmpty) {
      _uploadedImages
        ..clear()
        ..addAll(resolvedImages);
      final rawThumb = (data['thumb_image'] ?? '').toString().trim();
      if (rawThumb.isNotEmpty && rawThumb.toLowerCase() != 'null') {
        _initialThumbImageUrl = rawThumb.startsWith('http')
            ? rawThumb
            : '${ApiConfig.siteUrl}/${rawThumb.startsWith('/') ? rawThumb.substring(1) : rawThumb}';
      } else {
        _initialThumbImageUrl = resolvedImages.first;
      }
    }
  }

  // Dropdown States
  String _vehicleType = "Used car";
  String _status = "Available";
  String _rtoCode = "Select RTO";
  String _seatingCapacity = "Select Seats";
  String _rcStatus = "Select Status";
  String _ownership = "Select Ownership";
  String _transmission = "Select...";
  String _fuelType = "Select...";

  // New Car Mode: Fuel Masters, Variants & Technical Specs State
  final List<Map<String, String>> _newCarFuelMasters = [];
  final List<Map<String, String>> _newCarTechSpecMasters = [];
  final List<String> _selectedNewCarFuelIds = [];
  final Map<String, TextEditingController> _newCarFuelMileageCtrls = {};
  final Map<String, List<_NewCarVariantRow>> _newCarVariantsByFuel = {};
  final List<String> _selectedNewCarSpecIds = [];
  final Map<String, TextEditingController> _newCarSpecValueCtrls = {};
  final TextEditingController _newCarFuelSearchCtrl = TextEditingController();
  final TextEditingController _newCarSpecSearchCtrl = TextEditingController();

  // Image Upload list
  final List<String> _uploadedImages = [];
  final Map<String, String> _galleryImageIdsByUrl = {};
  final List<String> _removedGalleryImageIds = [];

  void _removeUploadedImageAt(int idx) {
    if (idx < 0 || idx >= _uploadedImages.length) return;
    final removedUrl = _uploadedImages.removeAt(idx);
    final imageId = _galleryImageIdsByUrl[removedUrl];
    if (imageId != null &&
        imageId.isNotEmpty &&
        !_removedGalleryImageIds.contains(imageId)) {
      _removedGalleryImageIds.add(imageId);
    }
  }

  // Options
  final List<String> _vehicleTypes = ["Used car", "New car"];
  final List<String> _statusOptions = [
    "Available",
    "Sold",
    "Upcoming",
  ];
  final List<String> _rtoOptions = [
    "Select RTO",
    "DL-01 (Delhi North)",
    "DL-02 (Delhi South)",
    "UK-07 (Dehradun)",
    "UK-01 (Almora)",
    "HR-26 (Gurgaon)",
    "UP-14 (Ghaziabad)",
    "UP-16 (Noida)",
    "MH-01 (Mumbai South)",
    "MH-02 (Mumbai West)",
    "RJ-14 (Jaipur)",
    "KA-01 (Bangalore)",
  ];
  final List<String> _seatingOptions = [
    "Select Seats",
    "1 Seater",
    "2 Seater",
    "3 Seater",
    "4 Seater",
    "5 Seater",
    "6 Seater",
    "7 Seater",
    "8 Seater",
    "9 Seater",
    "10 Seater",
    "11 Seater",
    "12 Seater",
  ];
  final List<String> _rcStatusOptions = [
    "Select Status",
    "Active",
    "Inactive",
    "Expired",
    "Suspended",
    "Cancelled",
    "Surrendered",
    "NOC Issued",
  ];
  final List<String> _ownershipOptions = [
    "Select Ownership",
    "1st Owner",
    "2nd Owner",
    "3rd Owner",
    "4th Owner",
    "5th Owner",
  ];
  final List<String> _transmissionOptions = [
    "Select...",
    "Manual",
    "Automatic",
    "CVT",
    "DCT",
    "AMT",
  ];
  final List<String> _fuelOptions = [
    "Select...",
    "Petrol",
    "Diesel",
    "CNG",
    "Electric",
    "Petrol+CNG",
  ];

  @override
  void dispose() {
    _scrollController.dispose();
    _rcNumberCtrl.dispose();
    _carNameCtrl.dispose();
    _ownerNameCtrl.dispose();
    _engineCcCtrl.dispose();
    _grossWeightCtrl.dispose();
    _unladenWeightCtrl.dispose();
    _cylindersCtrl.dispose();
    _insuranceCompanyCtrl.dispose();
    _policyNumberCtrl.dispose();
    _engineNumberCtrl.dispose();
    _chassisNumberCtrl.dispose();
    _financerCtrl.dispose();
    _makeYearCtrl.dispose();
    _askingPriceCtrl.dispose();
    _discountCtrl.dispose();
    _mileageCtrl.dispose();
    _kmDrivenCtrl.dispose();
    _descriptionCtrl.dispose();
    _fitnessValidUptoCtrl.dispose();
    _registrationDateCtrl.dispose();
    _insuranceExpiryCtrl.dispose();
    _puccValidUptoCtrl.dispose();
    _metaTitleCtrl.dispose();
    _permanentUrlSlugCtrl.dispose();
    _metaKeywordsCtrl.dispose();
    _metaDescriptionCtrl.dispose();
    _manufacturerSearchCtrl.dispose();
    _newManufacturerNameCtrl.dispose();
    _modelSearchCtrl.dispose();
    _newModelNameCtrl.dispose();
    _editModelNameCtrl.dispose();
    _bodyTypeSearchCtrl.dispose();
    _newBodyTypeNameCtrl.dispose();
    _exteriorColorSearchCtrl.dispose();
    _newExteriorColorNameCtrl.dispose();
    _newExteriorColorCodeCtrl.dispose();
    _featuresSearchCtrl.dispose();
    _newFeatureNameCtrl.dispose();
    _newHomeSectionNameCtrl.dispose();
    _newRtoMaxPriceCtrl.dispose();
    _newRtoPercentageCtrl.dispose();
    _editRtoMaxPriceCtrl.dispose();
    _editRtoPercentageCtrl.dispose();
    _newTcsAbovePriceCtrl.dispose();
    _newTcsPercentageCtrl.dispose();
    _editTcsAbovePriceCtrl.dispose();
    _editTcsPercentageCtrl.dispose();
    _scheduleCtrl.dispose();
    _newCarFuelSearchCtrl.dispose();
    _newCarSpecSearchCtrl.dispose();
    for (final c in _newCarFuelMileageCtrls.values) {
      c.dispose();
    }
    for (final rows in _newCarVariantsByFuel.values) {
      for (final r in rows) {
        r.dispose();
      }
    }
    for (final c in _newCarSpecValueCtrls.values) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _fetchRcDetails() async {
    if (_isFetchingRc) return;
    final rc =
        _rcNumberCtrl.text.trim().replaceAll(RegExp(r'\s+'), '').toUpperCase();
    if (_rcNumberCtrl.text != rc) {
      _rcNumberCtrl.text = rc;
    }
    if (rc.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Please enter a registration number first."),
          backgroundColor: Colors.red,
          duration: Duration(seconds: 2),
        ),
      );
      return;
    }

    setState(() => _isFetchingRc = true);
    final messenger = ScaffoldMessenger.of(context);
    try {
      final detail =
          await context.read<InventoryViewModel>().verifyRcDetails(rc);
      if (!mounted) return;
      if (detail != null && detail.isNotEmpty) {
        setState(() {
          _applyCarDetail(detail);
          _syncAutoSlug();
        });

        final brandId = _pickField(
            detail, ['matched_brand_id', 'brand_id', 'manufacturer_id']);
        final modelId = _pickField(detail, ['matched_model_id', 'model_id']);
        final rawModel =
            _pickField(detail, ['brand_model', 'model', 'model_name']);
        if (_selectedManufacturer != "Select" &&
            _selectedManufacturer.isNotEmpty) {
          await _loadModelsForBrand(
            _selectedManufacturer,
            explicitBrandId: brandId.isNotEmpty ? brandId : null,
          );
          if (mounted && (modelId.isNotEmpty || rawModel.isNotEmpty)) {
            setState(() {
              final models =
                  _modelsByManufacturer[_selectedManufacturer] ?? const [];
              String resolvedModel =
                  _findModelNameById(_selectedManufacturer, modelId);
              if (resolvedModel.isEmpty && rawModel.isNotEmpty) {
                resolvedModel = _matchDropdown(rawModel, models, '');
              }
              if (resolvedModel.isNotEmpty) {
                _selectedModel = resolvedModel;
                if (modelId.isNotEmpty) {
                  _modelIdsByName[
                          '${_selectedManufacturer.toLowerCase()}::${resolvedModel.toLowerCase()}'] =
                      modelId;
                  _modelIdsByName[resolvedModel.toLowerCase()] = modelId;
                }
                if (_pickField(detail, ['car_name']).isEmpty) {
                  _carNameCtrl.text =
                      '$_selectedManufacturer $resolvedModel';
                  _syncAutoSlug();
                }
              }
            });
          }
        }

        messenger.showSnackBar(
          const SnackBar(
            content:
                Text("RC Details fetched and fields auto-filled successfully!"),
            backgroundColor: Color(0xFF008844),
            duration: Duration(seconds: 2),
          ),
        );
      } else {
        messenger.showSnackBar(
          const SnackBar(
            content: Text("No RC details found for this registration number."),
            backgroundColor: Colors.red,
            duration: Duration(seconds: 2),
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;
      messenger.showSnackBar(
        SnackBar(
          content: Text(e.toString().replaceFirst('Exception: ', '')),
          backgroundColor: Colors.red,
          duration: const Duration(seconds: 2),
        ),
      );
    } finally {
      if (mounted) setState(() => _isFetchingRc = false);
    }
  }

  Future<void> _pickDate(TextEditingController controller) async {
    final now = DateTime.now();
    DateTime initial = now;
    final raw = controller.text.trim();
    if (raw.isNotEmpty) {
      initial = DateTime.tryParse(raw) ??
          (() {
            try {
              return DateFormat('dd-MM-yyyy').parseStrict(raw);
            } catch (_) {
              return now;
            }
          })();
    }
    final first = DateTime(1990);
    final last = DateTime(2040);
    if (initial.isBefore(first)) initial = first;
    if (initial.isAfter(last)) initial = last;

    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: first,
      lastDate: last,
      builder: buildAppDatePickerTheme,
    );

    if (picked != null) {
      setState(() {
        controller.text = DateFormat('yyyy-MM-dd').format(picked);
      });
    }
  }

  Future<void> _pickGalleryImages() async {
    final remaining = 20 - _uploadedImages.length;
    if (remaining <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Maximum 20 images limit reached!"),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }
    try {
      final picked = await ImagePicker().pickMultiImage(imageQuality: 85);
      if (!mounted || picked.isEmpty) return;
      final toAdd = picked.take(remaining).map((x) => x.path).toList();
      setState(() {
        _uploadedImages.addAll(toAdd);
      });
      if (picked.length > remaining) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("Maximum 20 images limit reached!"),
            backgroundColor: Colors.orange,
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text("Failed to pick image: $e"),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  void _scrollToTop() {
    if (_scrollController.hasClients) {
      _scrollController.animateTo(
        0,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeInOut,
      );
    }
  }

  bool _hasValidNewCarFuelVariants() {
    if (_selectedNewCarFuelIds.isEmpty) return false;
    for (final ftId in _selectedNewCarFuelIds) {
      final rows = _newCarVariantsByFuel[ftId];
      if (rows == null || rows.isEmpty) return false;
      for (final row in rows) {
        if (row.nameCtrl.text.trim().isEmpty) return false;
        final p =
            double.tryParse(row.priceCtrl.text.replaceAll(',', '').trim()) ?? 0;
        if (p <= 0) return false;
      }
    }
    return true;
  }

  void _syncAutoSlug() {
    if (_isEditMode) return;
    final cleanUid =
        widget.carUid.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '');
    final nameSlug = _carNameCtrl.text
        .trim()
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]+'), '-')
        .replaceAll(RegExp(r'^-+|-+$'), '');
    final prefix = _isNewCar ? 'new' : 'used';
    final parts = [
      prefix,
      if (nameSlug.isNotEmpty) nameSlug,
      if (cleanUid.isNotEmpty) cleanUid,
    ];
    _permanentUrlSlugCtrl.text = parts.join('-');
  }

  String? _validateStep(int step) {
    switch (step) {
      case 0:
        if (_carNameCtrl.text.trim().isEmpty) {
          return "Please enter Car name.";
        }
        if (!_isNewCar &&
            (_ownership.trim().isEmpty || _ownership.startsWith("Select"))) {
          return "Please select Ownership.";
        }
        if (_makeYearCtrl.text.trim().isEmpty) {
          return "Please enter Make year.";
        }
        if (!_isNewCar &&
            (_fuelType.trim().isEmpty || _fuelType.startsWith("Select"))) {
          return "Please select Fuel type.";
        }
        if (!_isNewCar &&
            (_transmission.trim().isEmpty ||
                _transmission.startsWith("Select"))) {
          return "Please select Transmission.";
        }
        return null;
      case 1:
        if (_isNewCar) {
          return _getNewCarFuelVariantsError();
        }
        if (_rtoCode.trim().isEmpty || _rtoCode.startsWith("Select")) {
          return "Please select RTO code.";
        }
        return null;
      case 2:
        if (!_isNewCar && _askingPriceCtrl.text.trim().isEmpty) {
          return "Please enter Asking price.";
        }
        if (_descriptionCtrl.text.trim().isEmpty) {
          return "Please enter Description.";
        }
        return null;
      case 3:
        if (_selectedManufacturer.trim().isEmpty ||
            _selectedManufacturer == "Select") {
          return "Please select Manufacturer.";
        }
        if (_selectedModel.trim().isEmpty ||
            _selectedModel.startsWith("Select")) {
          return "Please select Model.";
        }
        if (_selectedExteriorColor.trim().isEmpty ||
            _selectedExteriorColor == "Select") {
          return "Please select Exterior Color.";
        }
        return null;
      case 5:
        if (_uploadedImages.isEmpty) {
          return "Please upload at least one car photo.";
        }
        return null;
      default:
        return null;
    }
  }

  void _nextStep() {
    final err = _validateStep(_currentStep);
    if (err != null) {
      setState(() => _validatedSteps.add(_currentStep));
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(err),
          backgroundColor: const Color(0xFFDC2626),
          duration: const Duration(seconds: 2),
        ),
      );
      return;
    }
    if (_currentStep < 6) {
      setState(() {
        _currentStep++;
      });
      _scrollToTop();
    }
  }

  void _previousStep() {
    if (_currentStep > 0) {
      setState(() {
        _currentStep--;
      });
      _scrollToTop();
    }
  }

  String _extractTaggedId(String raw) {
    return RegExp(r'\[#(\d+)\]').firstMatch(raw)?.group(1) ?? '';
  }

  String _cleanNumber(String raw) => raw.replaceAll(',', '').trim();

  bool _shouldReplaceThumbnail() {
    if (!_isEditMode) return true;
    if (_initialThumbImageUrl.isEmpty) return true;
    if (!_uploadedImages.contains(_initialThumbImageUrl)) return true;
    return _uploadedImages.isNotEmpty &&
        !_uploadedImages.first.startsWith('http');
  }

  Future<void> _submitForm() async {
    debugPrint(
        '[CAR_LOG] FORM tapped isSubmitting=$_isSubmitting isEdit=$_isEditMode carApiId=${widget.carApiId} carName=${_carNameCtrl.text}');
    if (_isSubmitting) return;
    if (_carNameCtrl.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Please enter the Car Name."),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    String targetId = '';
    if (_isEditMode) {
      final rawApiId = (widget.carApiId ?? '').trim();
      targetId = rawApiId.isNotEmpty
          ? rawApiId
          : widget.carUid.replaceAll(RegExp(r'[^0-9]'), '');
      if (targetId.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("Vehicle ID missing for update."),
            backgroundColor: Colors.red,
          ),
        );
        return;
      }
    }

    setState(() => _isSubmitting = true);
    try {
      final brandId =
          _brandIdsByName[_selectedManufacturer.toLowerCase()] ?? '';
      final modelId = _modelIdsByName[
              '${_selectedManufacturer.toLowerCase()}::${_selectedModel.toLowerCase()}'] ??
          _modelIdsByName[_selectedModel.toLowerCase()] ??
          '';
      final bodyTypeId = _selectedBodyType != "Select"
          ? (_bodyTypeIdsByName[_selectedBodyType.toLowerCase()] ?? '')
          : '';
      final colorId = _selectedExteriorColor != "Select"
          ? (_colorIdsByName[_selectedExteriorColor.toLowerCase()] ?? '')
          : '';
      final featureValues = _selectedFeatures
          .map((f) => _featureIdsByName[f.toLowerCase()] ?? f)
          .where((v) => v.trim().isNotEmpty)
          .toList();
      final homeSectionValues = _selectedHomeSections
          .map((s) => _homeSectionIdsByName[s.toLowerCase()] ?? s)
          .where((v) => v.trim().isNotEmpty)
          .toList();
      final seatsNum = _seatingCapacity.startsWith("Select")
          ? ''
          : (RegExp(r'\d+').firstMatch(_seatingCapacity)?.group(0) ??
              _seatingCapacity);
      final pubLower = _publishingStatus.trim().toLowerCase();
      final statusFlag =
          (pubLower.contains('inact') || pubLower.contains('draft'))
              ? '0'
              : '1';
      final showOnHome =
          !_homepageVisibility.trim().toLowerCase().contains('hide');

      final resolvedLocationId = _carLocationId.isNotEmpty
          ? _carLocationId
          : _extractTaggedId(_selectedLocationWithId);

      final fields = <String, dynamic>{
        'vehicle_type': _isNewCar ? 'new' : 'used',
        'car_name': _carNameCtrl.text.trim(),
        'title': _carNameCtrl.text.trim(),
        if (brandId.isNotEmpty) 'brand_id': brandId,
        if (_selectedManufacturer != "Select") 'brand': _selectedManufacturer,
        if (modelId.isNotEmpty) 'model_id': modelId,
        if (_selectedModel != "Select" && _selectedModel != "Select Model")
          'model': _selectedModel,
        'make_year': _cleanNumber(_makeYearCtrl.text),
        'description': _descriptionCtrl.text.trim(),
        'car_status': _status.trim().toLowerCase(),
        if (!_isNewCar) ...{
          'registration_number': _rcNumberCtrl.text.trim(),
          'owner_name': _ownerNameCtrl.text.trim(),
          'used_price': _cleanNumber(_askingPriceCtrl.text),
          'price': _cleanNumber(_askingPriceCtrl.text),
          'discount': _cleanNumber(_discountCtrl.text),
          'mileage': _cleanNumber(_mileageCtrl.text),
          'driven': _cleanNumber(_kmDrivenCtrl.text),
          'cubic_capacity': _cleanNumber(_engineCcCtrl.text),
          'gross_weight': _cleanNumber(_grossWeightCtrl.text),
          'unladen_weight': _cleanNumber(_unladenWtCtrlOrEmpty()),
          'cylinders': _cleanNumber(_cylindersCtrl.text),
          'insurance_company': _insuranceCompanyCtrl.text.trim(),
          'policy_number': _policyNumberCtrl.text.trim(),
          'engine_no': _engineNumberCtrl.text.trim(),
          'chassis_no': _chassisNumberCtrl.text.trim(),
          'financer': _financerCtrl.text.trim(),
          'fitness_valid_upto': _fitnessValidUptoCtrl.text.trim(),
          'registration_date': _registrationDateCtrl.text.trim(),
          'insurance_expiry': _insuranceExpiryCtrl.text.trim(),
          'pucc_valid_upto': _puccValidUptoCtrl.text.trim(),
          if (!_ownership.startsWith('Select')) 'ownership': _ownership,
          if (!_fuelType.startsWith('Select')) 'fuel_type': _fuelType,
          if (!_transmission.startsWith('Select')) 'gearbox_type': _transmission,
          if (!_rtoCode.startsWith('Select')) 'rto': _rtoCode,
          if (seatsNum.isNotEmpty) 'seats': seatsNum,
          if (!_rcStatus.startsWith('Select')) 'rc_status': _rcStatus,
          if (bodyTypeId.isNotEmpty) 'body_type_id': bodyTypeId,
          if (_selectedBodyType != "Select") 'body_type': _selectedBodyType,
        },
        if (_isNewCar && _selectedNewCarFuelIds.isNotEmpty) ...{
          'fuel_types[]': List<String>.from(_selectedNewCarFuelIds),
          for (final ftId in _selectedNewCarFuelIds) ...{
            'fuel_values[$ftId][mileage]':
                _cleanNumber(_newCarFuelMileageCtrls[ftId]?.text ?? '0').isEmpty
                    ? '0'
                    : _cleanNumber(_newCarFuelMileageCtrls[ftId]?.text ?? '0'),
            if ((_newCarVariantsByFuel[ftId] ?? const []).isNotEmpty) ...{
              'fuel_variant_name[$ftId][]': _newCarVariantsByFuel[ftId]!
                  .map((r) => r.nameCtrl.text.trim())
                  .toList(),
              'fuel_variant_price[$ftId][]': _newCarVariantsByFuel[ftId]!
                  .map((r) => _cleanNumber(r.priceCtrl.text).isEmpty
                      ? '0'
                      : _cleanNumber(r.priceCtrl.text))
                  .toList(),
              'fuel_variant_insurance_price[$ftId][]':
                  _newCarVariantsByFuel[ftId]!
                      .map((r) => _cleanNumber(r.insuranceCtrl.text).isEmpty
                          ? '0'
                          : _cleanNumber(r.insuranceCtrl.text))
                      .toList(),
              'fuel_variant_tcs_price[$ftId][]': _newCarVariantsByFuel[ftId]!
                  .map((r) => _cleanNumber(r.tcsCtrl.text).isEmpty
                      ? '0'
                      : _cleanNumber(r.tcsCtrl.text))
                  .toList(),
            },
          },
        },
        if (_isNewCar && _selectedNewCarSpecIds.isNotEmpty)
          for (final specId in _selectedNewCarSpecIds)
            if ((_newCarSpecValueCtrls[specId]?.text.trim() ?? '').isNotEmpty)
              'selected_spec_value[$specId]':
                  _newCarSpecValueCtrls[specId]!.text.trim(),
        if (colorId.isNotEmpty) 'color_id': colorId,
        if (_selectedExteriorColor != "Select") 'color': _selectedExteriorColor,
        if (featureValues.isNotEmpty) 'features[]': featureValues,
        if (homeSectionValues.isNotEmpty) 'home_sections[]': homeSectionValues,
        'meta_title': _metaTitleCtrl.text.trim(),
        'slug': _permanentUrlSlugCtrl.text.trim(),
        'meta_keywords': _metaKeywordsCtrl.text.trim(),
        'meta_description': _metaDescriptionCtrl.text.trim(),
        'status': statusFlag,
        'home_visibility': showOnHome ? '1' : '0',
        'visibility': showOnHome ? '1' : '0',
        if (_scheduleOption != "Immediately" &&
            _scheduleCtrl.text.trim().isNotEmpty)
          'publish_date': _scheduleCtrl.text.trim(),
        if (_location.trim().isNotEmpty) 'location': _location.trim(),
        if (resolvedLocationId.isNotEmpty &&
            int.tryParse(resolvedLocationId) != null)
          'assigned_to': int.parse(resolvedLocationId),
      };

      final vm = context.read<InventoryViewModel>();
      final ok = _isEditMode
          ? await vm.updateVehicle(
              carId: targetId,
              fields: fields,
              imagePaths: _uploadedImages,
              deletedGalleryImageIds:
                  List<String>.from(_removedGalleryImageIds),
              replaceThumbnail: _shouldReplaceThumbnail(),
            )
          : await vm.createVehicle(
              fields: fields,
              imagePaths: _uploadedImages,
            );
      if (!mounted) return;
      if (ok) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              _isEditMode
                  ? "Vehicle ${widget.carUid} updated successfully!"
                  : "Vehicle ${widget.carUid} added successfully!",
            ),
            backgroundColor: const Color(0xFF008844),
          ),
        );
        Navigator.pop(context, true);
      } else {
        setState(() => _isSubmitting = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              _isEditMode
                  ? "Failed to update vehicle."
                  : "Failed to add vehicle.",
            ),
            backgroundColor: Colors.red,
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _isSubmitting = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString().replaceFirst('Exception: ', '')),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  String _unladenWtCtrlOrEmpty() => _unladenWeightCtrl.text.trim();

  @override
  Widget build(BuildContext context) {
    context.watch<ThemeViewModel>();
    return PopScope(
      canPop: _currentStep == 0,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        if (_currentStep > 0) {
          _previousStep();
        }
      },
      child: Scaffold(
        backgroundColor: context.scaffoldBg,
        appBar: AppBar(
          backgroundColor: context.appBarBg,
          elevation: 0.5,
          leading: CustomBackButton(
            isDarkMode: context.isDark,
            onPressed: () {
              if (_currentStep > 0) {
                _previousStep();
              } else {
                Navigator.pop(context);
              }
            },
          ),
          title: RichText(
            text: TextSpan(
              children: [
                TextSpan(
                  text: _isEditMode
                      ? (_isNewCar ? "Edit New Car " : "Edit Used Car ")
                      : (_isNewCar ? "Add New Car " : "Add Used Car "),
                  style: GoogleFonts.poppins(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: context.textPrimary,
                  ),
                ),
                TextSpan(
                  text: widget.carUid,
                  style: GoogleFonts.poppins(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: const Color(0xFF10B981),
                  ),
                ),
              ],
            ),
          ),
          actions: const [
            AdminProfileAvatar(),
            SizedBox(width: 14),
          ],
        ),
        body: Column(
          children: [
            if (_isLoadingCarDetail)
              LinearProgressIndicator(
                minHeight: 2.5,
                color: const Color(0xFF10B981),
                backgroundColor: context.borderColor,
              ),
            // Sticky 7-Step Progress Header
            _buildStepProgressBar(),
            Divider(height: 1, thickness: 1, color: context.borderColor),

            // Active Step Content
            Expanded(
              child: Form(
                key: _formKey,
                child: RefreshIndicator(
                  color: context.accentBlue,
                  onRefresh: _refreshMasterData,
                  child: SingleChildScrollView(
                    controller: _scrollController,
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildStepContent(),
                        const SizedBox(height: 16),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
        bottomNavigationBar: _buildStickyBottomBar(),
      ),
    );
  }

  // ================= 7-STEP STEPPER HEADER =================
  Widget _buildStepProgressBar() {
    final steps = [
      {"title": "Basic", "icon": Icons.directions_car_filled_outlined},
      {
        "title": _isNewCar ? "Variants" : "Specs",
        "icon": _isNewCar ? Icons.local_gas_station_rounded : Icons.speed_rounded
      },
      {
        "title": _isNewCar ? "Details" : "Price",
        "icon": _isNewCar
            ? Icons.notes_rounded
            : Icons.currency_rupee_rounded
      },
      {"title": "Brand", "icon": Icons.branding_watermark_outlined},
      {"title": "Features", "icon": Icons.tune_rounded},
      {"title": "Photos", "icon": Icons.photo_library_outlined},
      {"title": "Publish", "icon": Icons.rocket_launch_outlined},
    ];

    final stepTitles = [
      "Vehicle Identity & Basic Info",
      _isNewCar
          ? "Fuel Variants & Technical Specs"
          : "Technical Specs, RTO & Insurance",
      _isNewCar
          ? "Variants Summary & Description"
          : "Pricing, Odometer & Description",
      "Brand, Model & Exterior",
      "Features & Equipment Checklist",
      "Image Gallery (Car Photos)",
      "Publishing, Visibility & SEO",
    ];

    final progressPct = ((_currentStep + 1) * 100 ~/ 7);

    return Container(
      color: context.appBarBg,
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Step circles with connecting lines (scrollable if screen is narrow)
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            child: Row(
              children: List.generate(steps.length * 2 - 1, (index) {
                if (index.isOdd) {
                  final stepIdx = index ~/ 2;
                  final isPassed = stepIdx < _currentStep;
                  return Container(
                    width: 20,
                    height: 2,
                    color: isPassed
                        ? const Color(0xFF10B981)
                        : context.borderColor,
                  );
                }
                final stepIdx = index ~/ 2;
                final isCurrent = stepIdx == _currentStep;
                final isPassed = stepIdx < _currentStep;

                return InkWell(
                  onTap: () {
                    if (stepIdx > _currentStep) {
                      for (int s = _currentStep; s < stepIdx; s++) {
                        final err = _validateStep(s);
                        if (err != null) {
                          setState(() {
                            _validatedSteps.add(s);
                            if (s != _currentStep) {
                              _currentStep = s;
                            }
                          });
                          _scrollToTop();
                          return;
                        }
                      }
                    }
                    setState(() => _currentStep = stepIdx);
                    _scrollToTop();
                  },
                  borderRadius: BorderRadius.circular(20),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 2),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: isCurrent ? 32 : 26,
                          height: isCurrent ? 32 : 26,
                          decoration: BoxDecoration(
                            color: isCurrent
                                ? const Color(0xFF003366)
                                : (isPassed
                                    ? const Color(0xFF10B981)
                                    : context.surfaceBg),
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: isCurrent
                                  ? context.accentBlue
                                  : (isPassed
                                      ? const Color(0xFF10B981)
                                      : context.borderColor),
                              width: isCurrent ? 2 : 1,
                            ),
                            boxShadow: isCurrent
                                ? [
                                    BoxShadow(
                                      color: const Color(0xFF003366)
                                          .withValues(alpha: 0.25),
                                      blurRadius: 6,
                                      offset: const Offset(0, 2),
                                    )
                                  ]
                                : null,
                          ),
                          child: Center(
                            child: isPassed
                                ? const Icon(Icons.check_rounded,
                                    size: 14, color: Colors.white)
                                : (isCurrent
                                    ? Icon(steps[stepIdx]["icon"] as IconData,
                                        size: 15, color: Colors.white)
                                    : Text(
                                        "${stepIdx + 1}",
                                        style: GoogleFonts.poppins(
                                          fontSize: 10,
                                          fontWeight: FontWeight.w600,
                                          color: context.textMuted,
                                        ),
                                      )),
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          steps[stepIdx]["title"] as String,
                          style: GoogleFonts.poppins(
                            fontSize: 9,
                            fontWeight:
                                isCurrent ? FontWeight.bold : FontWeight.w500,
                            color: isCurrent
                                ? context.accentBlue
                                : (isPassed
                                    ? const Color(0xFF10B981)
                                    : context.textMuted),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }),
            ),
          ),
          const SizedBox(height: 10),
          // Active step title banner with progress percentage
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
            decoration: BoxDecoration(
              color: context.inputBg,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: context.borderColor),
            ),
            child: Row(
              children: [
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                  decoration: BoxDecoration(
                    color: const Color(0xFF003366),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    "Step ${_currentStep + 1} of 7",
                    style: GoogleFonts.poppins(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    stepTitles[_currentStep],
                    style: GoogleFonts.poppins(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: context.textPrimary,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                Text(
                  "$progressPct%",
                  style: GoogleFonts.poppins(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: const Color(0xFF10B981),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ================= STICKY BOTTOM NAVIGATION BAR =================
  Widget _buildStickyBottomBar() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: context.appBarBg,
        border: Border(
          top: BorderSide(color: context.borderColor, width: 1),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: context.isDark ? 0.25 : 0.05),
            blurRadius: 8,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Row(
          children: [
            // Left Action Button
            if (_currentStep > 0) ...[
              Expanded(
                flex: 1,
                child: OutlinedButton.icon(
                  onPressed: _previousStep,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: context.textPrimary,
                    side: BorderSide(color: context.borderColor),
                    padding: const EdgeInsets.symmetric(vertical: 13),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  icon: const Icon(Icons.arrow_back_rounded, size: 16),
                  label: Text(
                    "Back",
                    style: GoogleFonts.poppins(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
            ] else ...[
              Expanded(
                flex: 1,
                child: OutlinedButton(
                  onPressed: () => Navigator.pop(context),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: context.textMuted,
                    side: BorderSide(color: context.borderColor),
                    padding: const EdgeInsets.symmetric(vertical: 13),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  child: Text(
                    "Cancel",
                    style: GoogleFonts.poppins(
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
            ],

            // Right Action Button (Next or Submit)
            Expanded(
              flex: 2,
              child: ElevatedButton.icon(
                onPressed: _isSubmitting
                    ? null
                    : (_currentStep < 6 ? _nextStep : _submitForm),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF003366),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 13),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                  elevation: 0,
                ),
                icon: Icon(
                  _currentStep < 6
                      ? Icons.arrow_forward_rounded
                      : Icons.check_circle_outline,
                  size: 17,
                ),
                label: Text(
                  _currentStep < 6
                      ? "Next Step (${_currentStep + 1}/7)"
                      : (_isEditMode ? "Update Vehicle" : "Save Vehicle"),
                  style: GoogleFonts.poppins(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ================= REUSABLE STEP CARD CONTAINER =================
  Widget _buildStepCard({
    required String title,
    required Widget child,
    String? subtitle,
    IconData? icon,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: context.cardBg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: context.borderColor),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: context.isDark ? 0.2 : 0.02),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (icon != null) ...[
                Icon(icon, size: 18, color: context.accentBlue),
                const SizedBox(width: 8),
              ],
              Text(
                title,
                style: GoogleFonts.poppins(
                  fontSize: 14.5,
                  fontWeight: FontWeight.bold,
                  color: context.textPrimary,
                ),
              ),
            ],
          ),
          if (subtitle != null) ...[
            const SizedBox(height: 3),
            Text(
              subtitle,
              style: GoogleFonts.poppins(
                fontSize: 11,
                color: context.textMuted,
              ),
            ),
          ],
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 10),
            child: Divider(height: 1, thickness: 1, color: context.borderColor),
          ),
          child,
        ],
      ),
    );
  }

  // ================= ACTIVE STEP CONTENT SELECTOR =================
  Widget _buildStepContent() {
    switch (_currentStep) {
      case 0:
        return _buildStep1BasicInfo();
      case 1:
        return _buildStep2TechnicalAndDocs();
      case 2:
        return _buildStep3PriceAndDescription();
      case 3:
        return _buildStep4BrandAndModel();
      case 4:
        return _buildStep5Features();
      case 5:
        return _buildStep6ImageGallery();
      case 6:
        return _buildStep7PublishingAndSeo();
      default:
        return _buildStep1BasicInfo();
    }
  }

  // ================= STEP 1: VEHICLE IDENTITY & BASIC INFO (FROM IMAGE) =================
  Widget _buildStep1BasicInfo() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // 1. RC Auto-fetch & Vehicle Type Card
        _buildStepCard(
          title: _isNewCar
              ? "Vehicle Type"
              : "Registration & Vehicle Type",
          subtitle: _isNewCar
              ? "New car selected — enter car info, fuel variants & tech specs"
              : "Enter registration number to auto-fill vehicle details",
          icon: _isNewCar
              ? Icons.directions_car_filled_rounded
              : Icons.qr_code_scanner_rounded,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildResponsiveRow(
                children: [
                  _buildFlexibleField(
                    flex: 1,
                    label: "Vehicle type *",
                    child: _buildDropdown(
                      value: _vehicleType,
                      items: _vehicleTypes,
                      onChanged: (val) {
                        if (val != null) {
                          setState(() {
                            _vehicleType = val;
                            _validatedSteps.clear();
                            _syncAutoSlug();
                          });
                        }
                      },
                    ),
                  ),
                  if (!_isNewCar)
                    _buildFlexibleField(
                      flex: 2,
                      label: "RC verification (auto-fill fields)",
                      labelColor: const Color(0xFF008844),
                      child: Row(
                        children: [
                          Expanded(
                            child: _buildTextField(
                              controller: _rcNumberCtrl,
                              hintText: "REGISTRATION NUMBER (E.G. DL01CA1234)",
                              textCapitalization: TextCapitalization.characters,
                              inputFormatters: [
                                TextInputFormatter.withFunction(
                                  (oldValue, newValue) {
                                    final upper = newValue.text.toUpperCase();
                                    return TextEditingValue(
                                      text: upper,
                                      selection: TextSelection(
                                        baseOffset: newValue
                                            .selection.baseOffset
                                            .clamp(0, upper.length),
                                        extentOffset: newValue
                                            .selection.extentOffset
                                            .clamp(0, upper.length),
                                      ),
                                    );
                                  },
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          ElevatedButton(
                            onPressed: _isFetchingRc ? null : _fetchRcDetails,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF06B6D4),
                              foregroundColor: Colors.white,
                              elevation: 0,
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 14, vertical: 14),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ),
                            child: _isFetchingRc
                                ? const SizedBox(
                                    width: 16,
                                    height: 16,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.white,
                                    ),
                                  )
                                : Text(
                                    "Fetch details",
                                    style: GoogleFonts.poppins(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),

        // 2. Basic Information Card
        _buildStepCard(
          title: "Basic Car Information",
          subtitle: _isNewCar
              ? "Car name, availability status and launch/make year"
              : "Car name, status, owner details, year and powertrain",
          icon: Icons.directions_car_filled_outlined,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildResponsiveRow(
                children: [
                  _buildFlexibleField(
                    label: "Status *",
                    child: _buildDropdown(
                      value: _status,
                      items: _statusOptions,
                      onChanged: (val) {
                        if (val != null) setState(() => _status = val);
                      },
                    ),
                  ),
                  _buildFlexibleField(
                    label: "Car name *",
                    child: _buildTextField(
                      controller: _carNameCtrl,
                      hintText: "e.g. Swift",
                      hasError: _validatedSteps.contains(0) &&
                          _carNameCtrl.text.trim().isEmpty,
                      onChanged: (_) {
                        _syncAutoSlug();
                        if (_validatedSteps.contains(0)) setState(() {});
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              _buildResponsiveRow(
                children: [
                  if (!_isNewCar) ...[
                    _buildFlexibleField(
                      label: "Owner name",
                      child: _buildTextField(
                        controller: _ownerNameCtrl,
                        hintText: "Owner name",
                      ),
                    ),
                    _buildFlexibleField(
                      label: "Ownership *",
                      child: _buildDropdown(
                        value: _ownership,
                        items: _ownershipOptions,
                        hasError: _validatedSteps.contains(0) &&
                            (_ownership.trim().isEmpty ||
                                _ownership == "Select"),
                        onChanged: (val) {
                          if (val != null) setState(() => _ownership = val);
                        },
                      ),
                    ),
                  ],
                  _buildFlexibleField(
                    label: "Make year *",
                    child: _buildTextField(
                      controller: _makeYearCtrl,
                      hintText: "YYYY",
                      keyboardType: TextInputType.number,
                      hasError: _validatedSteps.contains(0) &&
                          _makeYearCtrl.text.trim().isEmpty,
                      onChanged: (_) {
                        if (_validatedSteps.contains(0)) setState(() {});
                      },
                    ),
                  ),
                ],
              ),
              if (!_isNewCar) ...[
                const SizedBox(height: 14),
                _buildResponsiveRow(
                  children: [
                    _buildFlexibleField(
                      label: "Fuel type *",
                      child: _buildDropdown(
                        value: _fuelType,
                        items: _fuelOptions,
                        hasError: _validatedSteps.contains(0) &&
                            (_fuelType.trim().isEmpty || _fuelType == "Select"),
                        onChanged: (val) {
                          if (val != null) setState(() => _fuelType = val);
                        },
                      ),
                    ),
                    _buildFlexibleField(
                      label: "Transmission *",
                      child: _buildDropdown(
                        value: _transmission,
                        items: _transmissionOptions,
                        hasError: _validatedSteps.contains(0) &&
                            (_transmission.trim().isEmpty ||
                                _transmission == "Select"),
                        onChanged: (val) {
                          if (val != null) setState(() => _transmission = val);
                        },
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  // ================= STEP 2: TECHNICAL, RTO & INSURANCE (FROM IMAGE) =================
  Widget _buildStep2TechnicalAndDocs() {
    if (_isNewCar) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildNewCarFuelVariantsCard(),
          _buildNewCarTechSpecsCard(),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // 1. Engine & Seating Specifications Card
        _buildStepCard(
          title: "Engine & Seating Specifications",
          subtitle:
              "Engine size, seating capacity, cylinders & vehicle weights",
          icon: Icons.speed_rounded,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildResponsiveRow(
                children: [
                  _buildFlexibleField(
                    label: "Seating capacity",
                    child: _buildSearchableDropdownTrigger(
                      value: _seatingCapacity,
                      onTap: () => _openSearchableOptionSheet(
                        options: _seatingOptions,
                        selectedOption: _seatingCapacity,
                        hintText: "Search seats...",
                        emptyText: "No seats found",
                        onSelected: (val) =>
                            setState(() => _seatingCapacity = val),
                      ),
                    ),
                  ),
                  _buildFlexibleField(
                    label: "Cubic capacity (engine)",
                    child: _buildTextField(
                      controller: _engineCcCtrl,
                      hintText: "CC",
                      suffixText: "cc",
                      keyboardType: TextInputType.number,
                    ),
                  ),
                  _buildFlexibleField(
                    label: "Cylinders",
                    child: _buildTextField(
                      controller: _cylindersCtrl,
                      hintText: "No. of cylinders",
                      keyboardType: TextInputType.number,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              _buildResponsiveRow(
                children: [
                  _buildFlexibleField(
                    label: "Gross vehicle weight",
                    child: _buildTextField(
                      controller: _grossWeightCtrl,
                      hintText: "Gross weight",
                      suffixText: "kg",
                      keyboardType: TextInputType.number,
                    ),
                  ),
                  _buildFlexibleField(
                    label: "Unladen weight",
                    child: _buildTextField(
                      controller: _unladenWeightCtrl,
                      hintText: "Unladen weight",
                      suffixText: "kg",
                      keyboardType: TextInputType.number,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),

        // 2. RTO & Registration Card
        _buildStepCard(
          title: "Registration & Validity",
          subtitle: "RTO jurisdiction, fitness certificate & PUCC dates",
          icon: Icons.verified_user_outlined,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildResponsiveRow(
                children: [
                  _buildFlexibleField(
                    label: "RTO code *",
                    child: _buildSearchableDropdownTrigger(
                      value: _rtoCode,
                      hasError: _validatedSteps.contains(1) &&
                          (_rtoCode.trim().isEmpty || _rtoCode == "Select"),
                      onTap: () => _openSearchableOptionSheet(
                        options: _rtoOptions,
                        selectedOption: _rtoCode,
                        hintText: "Search RTO...",
                        emptyText: "No RTO found",
                        onSelected: (val) => setState(() => _rtoCode = val),
                      ),
                    ),
                  ),
                  _buildFlexibleField(
                    label: "RC status",
                    child: _buildSearchableDropdownTrigger(
                      value: _rcStatus,
                      onTap: () => _openSearchableOptionSheet(
                        options: _rcStatusOptions,
                        selectedOption: _rcStatus,
                        hintText: "Search status...",
                        emptyText: "No status found",
                        onSelected: (val) => setState(() => _rcStatus = val),
                      ),
                    ),
                  ),
                  _buildFlexibleField(
                    label: "Registration date",
                    child: _buildDateField(
                      controller: _registrationDateCtrl,
                      hintText: "YYYY-MM-DD",
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              _buildResponsiveRow(
                children: [
                  _buildFlexibleField(
                    label: "Fitness valid upto",
                    child: _buildDateField(
                      controller: _fitnessValidUptoCtrl,
                      hintText: "YYYY-MM-DD",
                    ),
                  ),
                  _buildFlexibleField(
                    label: "PUCC valid upto",
                    child: _buildDateField(
                      controller: _puccValidUptoCtrl,
                      hintText: "YYYY-MM-DD",
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),

        // 3. Insurance & Finance Card
        _buildStepCard(
          title: "Insurance & Finance Details",
          subtitle: "Policy information, bank hypothecation & engine numbers",
          icon: Icons.shield_outlined,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildResponsiveRow(
                children: [
                  _buildFlexibleField(
                    label: "Insurance expiry",
                    child: _buildDateField(
                      controller: _insuranceExpiryCtrl,
                      hintText: "YYYY-MM-DD",
                    ),
                  ),
                  _buildFlexibleField(
                    label: "Insurance company",
                    child: _buildTextField(
                      controller: _insuranceCompanyCtrl,
                      hintText: "Insurance company",
                    ),
                  ),
                  _buildFlexibleField(
                    label: "Policy number",
                    child: _buildTextField(
                      controller: _policyNumberCtrl,
                      hintText: "Policy number",
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              _buildResponsiveRow(
                children: [
                  _buildFlexibleField(
                    label: "Engine number",
                    child: _buildTextField(
                      controller: _engineNumberCtrl,
                      hintText: "Engine no.",
                    ),
                  ),
                  _buildFlexibleField(
                    label: "Chassis number",
                    child: _buildTextField(
                      controller: _chassisNumberCtrl,
                      hintText: "Chassis no.",
                    ),
                  ),
                  _buildFlexibleField(
                    label: "Financer",
                    child: _buildTextField(
                      controller: _financerCtrl,
                      hintText: "Bank / finance name",
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  // ================= STEP 3: PRICING, ODOMETER & DESCRIPTION (FROM IMAGE) =================
  Widget _buildStep3PriceAndDescription() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (_isNewCar)
          _buildNewCarVariantsSummaryCard()
        else ...[
          // 1. Pricing Card
          _buildStepCard(
            title: "Pricing & Discounts",
            subtitle: "Set asking selling price and customer discounts",
            icon: Icons.currency_rupee_rounded,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildResponsiveRow(
                  children: [
                    _buildFlexibleField(
                      label: "Asking price (â‚¹) *",
                      child: _buildTextField(
                        controller: _askingPriceCtrl,
                        hintText: "Enter asking price",
                        keyboardType: TextInputType.number,
                        hasError: _validatedSteps.contains(2) &&
                            _askingPriceCtrl.text.trim().isEmpty,
                        onChanged: (_) {
                          if (_validatedSteps.contains(2)) setState(() {});
                        },
                      ),
                    ),
                    _buildFlexibleField(
                      label: "Discount (%)",
                      child: _buildTextField(
                        controller: _discountCtrl,
                        hintText: "e.g. 10",
                        suffixText: "%",
                        keyboardType: TextInputType.number,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          // 2. Odometer & Mileage Card
          _buildStepCard(
            title: "Odometer & Mileage",
            subtitle: "Distance driven and fuel efficiency",
            icon: Icons.av_timer_rounded,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildResponsiveRow(
                  children: [
                    _buildFlexibleField(
                      label: "KM driven",
                      child: _buildTextField(
                        controller: _kmDrivenCtrl,
                        hintText: "e.g. 45,000",
                        suffixText: "km",
                        keyboardType: TextInputType.number,
                      ),
                    ),
                    _buildFlexibleField(
                      label: "Mileage",
                      child: _buildTextField(
                        controller: _mileageCtrl,
                        hintText: "e.g. 18",
                        suffixText: "km/l",
                        keyboardType: TextInputType.number,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],

        // 3. Vehicle Description Card
        _buildStepCard(
          title: "Vehicle Description",
          subtitle:
              "Highlight condition, service records, and special features",
          icon: Icons.notes_rounded,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildLabel("Description *"),
              const SizedBox(height: 6),
              TextFormField(
                controller: _descriptionCtrl,
                maxLines: 4,
                onChanged: (_) {
                  if (_validatedSteps.contains(2)) setState(() {});
                },
                style: GoogleFonts.poppins(
                  fontSize: 13,
                  color: context.textPrimary,
                ),
                decoration: InputDecoration(
                  hintText: "Enter vehicle description...",
                  hintStyle: GoogleFonts.poppins(
                    fontSize: 12,
                    color: context.textMuted,
                  ),
                  filled: true,
                  fillColor: context.inputBg,
                  contentPadding: const EdgeInsets.all(12),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide: BorderSide(
                      color: (_validatedSteps.contains(2) &&
                              _descriptionCtrl.text.trim().isEmpty)
                          ? const Color(0xFFDC2626)
                          : context.borderColor,
                      width: (_validatedSteps.contains(2) &&
                              _descriptionCtrl.text.trim().isEmpty)
                          ? 1.5
                          : 1.0,
                    ),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide: BorderSide(
                      color: (_validatedSteps.contains(2) &&
                              _descriptionCtrl.text.trim().isEmpty)
                          ? const Color(0xFFDC2626)
                          : context.borderColor,
                      width: (_validatedSteps.contains(2) &&
                              _descriptionCtrl.text.trim().isEmpty)
                          ? 1.5
                          : 1.0,
                    ),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide:
                        BorderSide(color: context.accentBlue, width: 1.5),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // ================= STEP 4: BRAND, MODEL & EXTERIOR =================
  Widget _buildStep4BrandAndModel() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // 1. Manufacturer Card
        _buildManufacturerCard(),

        // 2. Model Card
        _buildModelCard(),

        // 3. Body Type Card (Used Car only — hidden for New Car matching Website)
        if (!_isNewCar) _buildBodyTypeCard(),

        // 4. Exterior Color Card
        _buildExteriorColorCard(),
      ],
    );
  }

  // ================= STEP 5: FEATURES CHECKLIST =================
  Widget _buildStep5Features() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildFeaturesCard(),
      ],
    );
  }

  // ================= STEP 6: IMAGE GALLERY (CAR PHOTOS) =================
  Widget _buildStep6ImageGallery() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildImageGalleryCard(),
      ],
    );
  }

  // ================= STEP 7: PUBLISHING, VISIBILITY & SEO =================
  Widget _buildStep7PublishingAndSeo() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // 1. Publishing Card
        _buildPublishingCard(),

        // 2. Home Sections Card
        _buildHomeSectionsCard(),

        // 3. RTO Rules Card
        _buildRtoRulesCard(),

        // 4. TCS Rules Card
        _buildTcsRulesCard(),

        // 5. SEO Metadata Card
        _buildSeoMetadataCard(),
      ],
    );
  }

  // ================= PUBLISHING CARD (IMAGE 2) =================
  Widget _buildPublishingCard() {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: context.cardBg,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: context.borderColor),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: context.isDark ? 0.2 : 0.02),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header (Collapsible)
          InkWell(
            onTap: () {
              setState(() {
                _publishingExpanded = !_publishingExpanded;
              });
            },
            borderRadius: BorderRadius.circular(10),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
              child: Row(
                children: [
                  const Icon(
                    Icons.near_me_outlined,
                    color: Color(0xFF10B981),
                    size: 19,
                  ),
                  const SizedBox(width: 12),
                  Text(
                    "Publishing",
                    style: GoogleFonts.poppins(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: context.textPrimary,
                    ),
                  ),
                  const Spacer(),
                  Icon(
                    _publishingExpanded
                        ? Icons.keyboard_arrow_up_rounded
                        : Icons.keyboard_arrow_down_rounded,
                    size: 22,
                    color: context.textMuted,
                  ),
                ],
              ),
            ),
          ),

          if (_publishingExpanded) ...[
            Divider(height: 1, thickness: 1, color: context.borderColor),
            Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Top Buttons: Save Draft & Preview (ONLY in Add Mode)
                  if (!_isEditMode) ...[
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        OutlinedButton(
                          onPressed: _saveDraft,
                          style: OutlinedButton.styleFrom(
                            foregroundColor: const Color(0xFF4F46E5),
                            side: const BorderSide(color: Color(0xFF818CF8)),
                            padding: const EdgeInsets.symmetric(
                                horizontal: 16, vertical: 8),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(6),
                            ),
                          ),
                          child: Text(
                            "Save Draft",
                            style: GoogleFonts.poppins(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        OutlinedButton(
                          onPressed: _showVehiclePreview,
                          style: OutlinedButton.styleFrom(
                            foregroundColor: const Color(0xFF4F46E5),
                            side: const BorderSide(color: Color(0xFF818CF8)),
                            padding: const EdgeInsets.symmetric(
                                horizontal: 18, vertical: 8),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(6),
                            ),
                          ),
                          child: Text(
                            "Preview",
                            style: GoogleFonts.poppins(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Divider(
                        height: 1, thickness: 1, color: context.borderColor),
                  ],

                  // Row 1: Location
                  _buildPublishingDetailRow(
                    icon: Icons.location_on_outlined,
                    label: "Location:",
                    value: _location.isNotEmpty ? _location : "Select Location",
                    onEdit: () {
                      setState(() {
                        _isEditingLocation = !_isEditingLocation;
                      });
                    },
                    onLongPress: _showLocationPicker,
                  ),
                  if (_isEditingLocation) ...[
                    const SizedBox(height: 4),
                    if (_locationOptions.isNotEmpty)
                      InkWell(
                        onTap: _openSearchableLocationSheet,
                        borderRadius: BorderRadius.circular(8),
                        child: Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 11),
                          decoration: BoxDecoration(
                            color: context.inputBg,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: context.borderColor),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  _locationOptions
                                          .contains(_selectedLocationWithId)
                                      ? _selectedLocationWithId
                                      : _locationOptions.first,
                                  style: GoogleFonts.poppins(
                                    fontSize: 13.5,
                                    color: context.textPrimary,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              Icon(
                                Icons.arrow_drop_down,
                                color: context.textMuted,
                              ),
                            ],
                          ),
                        ),
                      )
                    else
                      Text(
                        "No locations loaded",
                        style: GoogleFonts.poppins(
                          fontSize: 12,
                          color: context.textMuted,
                        ),
                      ),
                    const SizedBox(height: 8),
                    _buildInlineOkButton(
                      onTap: () {
                        setState(() {
                          _isEditingLocation = false;
                        });
                      },
                    ),
                    const SizedBox(height: 8),
                  ],
                  Divider(height: 1, thickness: 1, color: context.borderColor),

                  // Row 2: Status
                  _buildPublishingDetailRow(
                    icon: Icons.vpn_key_outlined,
                    label: "Status:",
                    value: _publishingStatus,
                    onEdit: () {
                      setState(() {
                        _isEditingStatus = !_isEditingStatus;
                        _tempPublishingStatus = _publishingStatus;
                      });
                    },
                    onLongPress: _showPublishingStatusPicker,
                  ),
                  if (_isEditingStatus) ...[
                    const SizedBox(height: 4),
                    _buildPublishingDropdown(
                      value: _statusOptionsList.contains(_tempPublishingStatus)
                          ? _tempPublishingStatus
                          : (_statusOptionsList.isNotEmpty
                              ? _statusOptionsList.first
                              : "Draft"),
                      items: _statusOptionsList,
                      onChanged: (val) {
                        if (val != null) {
                          setState(() {
                            _tempPublishingStatus = val;
                          });
                        }
                      },
                    ),
                    const SizedBox(height: 8),
                    _buildInlineOkButton(
                      onTap: () {
                        setState(() {
                          _publishingStatus = _tempPublishingStatus;
                          _isEditingStatus = false;
                        });
                      },
                    ),
                    const SizedBox(height: 8),
                  ],
                  Divider(height: 1, thickness: 1, color: context.borderColor),

                  // Row 3: Homepage
                  _buildPublishingDetailRow(
                    icon: Icons.home_outlined,
                    label: "Homepage:",
                    value: _homepageVisibility,
                    onEdit: () {
                      setState(() {
                        _isEditingHomepage = !_isEditingHomepage;
                        _tempHomepageVisibility = _homepageVisibility;
                      });
                    },
                    onLongPress: _showHomepagePicker,
                  ),
                  if (_isEditingHomepage) ...[
                    const SizedBox(height: 4),
                    _buildPublishingDropdown(
                      value:
                          _homepageOptionsList.contains(_tempHomepageVisibility)
                              ? _tempHomepageVisibility
                              : (_homepageOptionsList.isNotEmpty
                                  ? _homepageOptionsList.first
                                  : "Show"),
                      items: _homepageOptionsList,
                      onChanged: (val) {
                        if (val != null) {
                          setState(() {
                            _tempHomepageVisibility = val;
                          });
                        }
                      },
                    ),
                    const SizedBox(height: 8),
                    _buildInlineOkButton(
                      onTap: () {
                        setState(() {
                          _homepageVisibility = _tempHomepageVisibility;
                          _isEditingHomepage = false;
                        });
                      },
                    ),
                    const SizedBox(height: 8),
                  ],
                  Divider(height: 1, thickness: 1, color: context.borderColor),

                  // Row 4: Schedule
                  _buildPublishingDetailRow(
                    icon: Icons.calendar_today_outlined,
                    label: "Schedule:",
                    value: _scheduleOption,
                    onEdit: () {
                      setState(() {
                        _isEditingSchedule = !_isEditingSchedule;
                        _scheduleCtrl.text = _scheduleOption == "Immediately"
                            ? ""
                            : _scheduleOption;
                      });
                    },
                    onLongPress: _showSchedulePicker,
                  ),
                  if (_isEditingSchedule) ...[
                    const SizedBox(height: 4),
                    Container(
                      height: 42,
                      decoration: BoxDecoration(
                        color: context.inputBg,
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(color: context.borderColor),
                      ),
                      child: TextField(
                        controller: _scheduleCtrl,
                        style: GoogleFonts.poppins(
                          fontSize: 13,
                          color: context.textPrimary,
                        ),
                        decoration: InputDecoration(
                          hintText: "",
                          contentPadding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 10),
                          border: InputBorder.none,
                          isDense: true,
                          suffixIcon: InkWell(
                            onTap: () async {
                              final pickedDate = await showDatePicker(
                                context: context,
                                initialDate: DateTime.now(),
                                firstDate: DateTime(2020),
                                lastDate: DateTime(2035),
                                builder: buildAppDatePickerTheme,
                              );
                              if (pickedDate != null) {
                                if (!mounted) return;
                                final pickedTime = await showTimePicker(
                                  context: context,
                                  initialTime: TimeOfDay.now(),
                                );
                                if (pickedTime != null) {
                                  final formatted =
                                      "${pickedDate.year}-${pickedDate.month.toString().padLeft(2, '0')}-${pickedDate.day.toString().padLeft(2, '0')} ${pickedTime.hour.toString().padLeft(2, '0')}:${pickedTime.minute.toString().padLeft(2, '0')}";
                                  _scheduleCtrl.text = formatted;
                                }
                              }
                            },
                            child: Icon(
                              Icons.calendar_today_outlined,
                              size: 17,
                              color: context.textMuted,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    _buildInlineOkButton(
                      onTap: () {
                        setState(() {
                          _scheduleOption = _scheduleCtrl.text.trim().isNotEmpty
                              ? _scheduleCtrl.text.trim()
                              : "Immediately";
                          _isEditingSchedule = false;
                        });
                      },
                    ),
                    const SizedBox(height: 8),
                  ],
                ],
              ),
            ),

            // Footer Button: Update Vehicle (ONLY in Edit Mode, matching Image 1)
            if (_isEditMode) ...[
              Divider(height: 1, thickness: 1, color: context.borderColor),
              Container(
                width: double.infinity,
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  color: context.surfaceBg,
                  borderRadius:
                      const BorderRadius.vertical(bottom: Radius.circular(10)),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    ElevatedButton(
                      onPressed: _isSubmitting ? null : _submitForm,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF0EA5E9),
                        foregroundColor: Colors.white,
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 9),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(6),
                        ),
                      ),
                      child: Text(
                        "Update Vehicle",
                        style: GoogleFonts.poppins(
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ],
      ),
    );
  }

  Widget _buildSearchableDropdownTrigger({
    required String value,
    required VoidCallback onTap,
    bool hasError = false,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        height: 48,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          color: context.inputBg,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: hasError ? const Color(0xFFDC2626) : context.borderColor,
            width: hasError ? 1.5 : 1.0,
          ),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                value.isEmpty ? "Select..." : value,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.poppins(
                  fontSize: 12.5,
                  color: value.isEmpty || value.startsWith("Select")
                      ? context.textMuted
                      : context.textPrimary,
                ),
              ),
            ),
            Icon(
              Icons.keyboard_arrow_down_rounded,
              color: context.textMuted,
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _openSearchableOptionSheet({
    required List<String> options,
    required String selectedOption,
    required String hintText,
    required String emptyText,
    required ValueChanged<String> onSelected,
  }) async {
    final filteredOptions =
        options.where((e) => !e.startsWith("Select")).toList();
    final selected = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: context.cardBg,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (_) => _SearchableLocationSheet(
        options: filteredOptions,
        selectedOption: selectedOption,
        hintText: hintText,
        emptyText: emptyText,
        compactOnKeyboard: true,
      ),
    );
    if (!mounted || selected == null) return;
    onSelected(selected);
  }

  Future<void> _openSearchableLocationSheet() async {
    final selected = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: context.cardBg,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (_) => _SearchableLocationSheet(
        options: _locationOptions,
        selectedOption: _selectedLocationWithId,
      ),
    );
    if (!mounted || selected == null) return;
    setState(() {
      _selectedLocationWithId = selected;
      _location = selected.replaceAll(RegExp(r'\s*\[#\d+\]'), '').trim();
      final extractedLocId = _extractTaggedId(selected);
      if (extractedLocId.isNotEmpty) {
        _carLocationId = extractedLocId;
      }
    });
  }

  Widget _buildPublishingDetailRow({
    required IconData icon,
    required String label,
    required String value,
    required VoidCallback onEdit,
    VoidCallback? onLongPress,
  }) {
    return InkWell(
      onLongPress: onLongPress,
      borderRadius: BorderRadius.circular(4),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 11),
        child: Row(
          children: [
            Icon(icon, size: 18, color: context.textMuted),
            const SizedBox(width: 10),
            Text(
              label,
              style: GoogleFonts.poppins(
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: context.textSecondary,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                value,
                style: GoogleFonts.poppins(
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                  color: context.textPrimary,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            InkWell(
              onTap: onEdit,
              borderRadius: BorderRadius.circular(4),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                child: Text(
                  "Edit",
                  style: GoogleFonts.poppins(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: const Color(0xFF0D9488),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPublishingDropdown({
    required String value,
    required List<String> items,
    required ValueChanged<String?> onChanged,
  }) {
    return Container(
      height: 42,
      decoration: BoxDecoration(
        color: context.inputBg,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: context.borderColor),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: items.isEmpty
              ? null
              : (items.contains(value) ? value : items.first),
          hint: Text(
            value.isNotEmpty ? value : "Select...",
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.poppins(
              fontSize: 13,
              color: context.textMuted,
            ),
          ),
          isExpanded: true,
          borderRadius: BorderRadius.circular(12),
          elevation: 6,
          dropdownColor: context.cardBg,
          icon: Padding(
            padding: const EdgeInsets.only(right: 10),
            child:
                Icon(Icons.arrow_drop_down, color: context.textMuted, size: 22),
          ),
          style: GoogleFonts.poppins(
            fontSize: 13,
            color: context.textPrimary,
            fontWeight: FontWeight.normal,
          ),
          padding: const EdgeInsets.symmetric(horizontal: 12),
          selectedItemBuilder: (context) {
            return items.map((opt) {
              return Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  opt,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.poppins(
                    fontSize: 13,
                    color: context.textPrimary,
                  ),
                ),
              );
            }).toList();
          },
          items: items.map((opt) {
            final currentValue = items.contains(value) ? value : items.first;
            final isSelected = opt == currentValue;
            final lower = opt.toLowerCase();
            final IconData iconData;
            if (lower.contains("publish") ||
                lower.contains("active") ||
                lower.contains("live") ||
                lower.contains("public")) {
              iconData = Icons.check_circle_outline_rounded;
            } else if (lower.contains("draft") ||
                lower.contains("inactive") ||
                lower.contains("private")) {
              iconData = Icons.pause_circle_outline_rounded;
            } else if (lower.contains("sold")) {
              iconData = Icons.sell_outlined;
            } else {
              iconData = Icons.tune_rounded;
            }

            return DropdownMenuItem<String>(
              value: opt,
              child: Row(
                children: [
                  Icon(
                    iconData,
                    size: 17,
                    color: isSelected ? context.accentBlue : context.textMuted,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      opt,
                      style: GoogleFonts.poppins(
                        fontSize: 13,
                        fontWeight:
                            isSelected ? FontWeight.w600 : FontWeight.w400,
                        color: isSelected
                            ? context.accentBlue
                            : context.textPrimary,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  if (isSelected)
                    Icon(
                      Icons.check_rounded,
                      size: 16,
                      color: context.accentBlue,
                    ),
                ],
              ),
            );
          }).toList(),
          onChanged: onChanged,
        ),
      ),
    );
  }

  Widget _buildInlineOkButton({required VoidCallback onTap}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(6),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 7),
            decoration: BoxDecoration(
              color: context.surfaceBg,
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: context.borderColor),
            ),
            child: Text(
              "OK",
              style: GoogleFonts.poppins(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: context.textPrimary,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _SearchableLocationSheet extends StatefulWidget {
  final List<String> options;
  final String selectedOption;
  final String hintText;
  final String emptyText;
  final bool compactOnKeyboard;

  const _SearchableLocationSheet({
    required this.options,
    required this.selectedOption,
    this.hintText = "Search location...",
    this.emptyText = "No location found",
    this.compactOnKeyboard = false,
  });

  @override
  State<_SearchableLocationSheet> createState() =>
      _SearchableLocationSheetState();
}

class _SearchableLocationSheetState extends State<_SearchableLocationSheet> {
  final TextEditingController _searchCtrl = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _query.isEmpty
        ? widget.options
        : widget.options
            .where((o) => o.toLowerCase().contains(_query.toLowerCase()))
            .toList();
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final topPadding = MediaQuery.viewPaddingOf(context).top;
    final screenHeight = MediaQuery.sizeOf(context).height;
    final sheetContent = Column(
      children: [
        const SizedBox(height: 10),
        Container(
          width: 40,
          height: 4,
          decoration: BoxDecoration(
            color: context.borderColor,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: TextField(
            controller: _searchCtrl,
            onChanged: (val) => setState(() => _query = val.trim()),
            style:
                GoogleFonts.poppins(fontSize: 13.5, color: context.textPrimary),
            decoration: InputDecoration(
              hintText: widget.hintText,
              hintStyle: GoogleFonts.poppins(
                fontSize: 13,
                color: context.textMuted,
              ),
              prefixIcon: Icon(
                Icons.search_rounded,
                size: 20,
                color: context.textMuted,
              ),
              suffixIcon: _query.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.close, size: 18),
                      onPressed: () {
                        _searchCtrl.clear();
                        setState(() => _query = '');
                      },
                    )
                  : null,
              isDense: true,
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: BorderSide(color: context.borderColor),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: BorderSide(color: context.borderColor),
              ),
            ),
          ),
        ),
        Expanded(
          child: Padding(
            padding: EdgeInsets.only(
                bottom: widget.compactOnKeyboard ? bottomInset : 0),
            child: filtered.isEmpty
                ? Center(
                    child: Text(
                      widget.emptyText,
                      style: GoogleFonts.poppins(
                        fontSize: 13,
                        color: context.textMuted,
                      ),
                    ),
                  )
                : ListView.separated(
                    itemCount: filtered.length,
                    separatorBuilder: (_, __) => Divider(
                      height: 1,
                      color: context.borderColor,
                    ),
                    itemBuilder: (_, i) {
                      final item = filtered[i];
                      final isSelected = item == widget.selectedOption;
                      return ListTile(
                        dense: true,
                        title: Text(
                          item,
                          style: GoogleFonts.poppins(
                            fontSize: 13.5,
                            fontWeight:
                                isSelected ? FontWeight.w600 : FontWeight.w400,
                            color: isSelected
                                ? context.accentBlue
                                : context.textPrimary,
                          ),
                        ),
                        trailing: isSelected
                            ? const Icon(
                                Icons.check_circle_rounded,
                                size: 18,
                                color: Color(0xFF2563EB),
                              )
                            : null,
                        onTap: () {
                          FocusScope.of(context).unfocus();
                          Navigator.pop(context, item);
                        },
                      );
                    },
                  ),
          ),
        ),
      ],
    );

    if (widget.compactOnKeyboard) {
      final fixedHeight = (screenHeight * 0.58).clamp(
          320.0, (screenHeight - topPadding - 96).clamp(320.0, screenHeight));
      return SafeArea(
        top: false,
        child: SizedBox(height: fixedHeight, child: sheetContent),
      );
    }

    final availableHeight = (screenHeight - bottomInset - topPadding - 96)
        .clamp(220.0, screenHeight);
    final sheetHeight = (screenHeight * 0.52).clamp(220.0, availableHeight);

    return SafeArea(
      top: false,
      child: Padding(
        padding: EdgeInsets.only(bottom: bottomInset),
        child: SizedBox(height: sheetHeight, child: sheetContent),
      ),
    );
  }
}
