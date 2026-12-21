import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:infinite_scroll_pagination/infinite_scroll_pagination.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/constants/api_config.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/rbac_helper.dart';
import '../administrators/modals/document_viewer_modal.dart';
import '../../models/inventory_vehicle_model.dart';
import '../../viewmodels/administrators_viewmodel.dart';
import '../../viewmodels/inventory_viewmodel.dart';
import '../../viewmodels/theme_viewmodel.dart';
import '../widgets/crm_drawer.dart';
import '../widgets/custom_back_button.dart';
import '../widgets/admin_profile_avatar.dart';
import '../widgets/car_image_preview_dialog.dart';
import 'add_car_screen.dart';

class CarsScreen extends StatefulWidget {
  final String title;
  final String endpoint;
  const CarsScreen({
    super.key,
    this.title = "Live Inventory",
    this.endpoint = ApiConfig.cars,
  });

  @override
  State<CarsScreen> createState() => _CarsScreenState();
}

class _CarsScreenState extends State<CarsScreen> {
  bool get _isDarkMode => context.watch<ThemeViewModel>().isDarkMode;
  String _activeTab = "All Cars"; // "All Cars", "New Cars", "Used Cars"
  final int _entriesPerPage = 10;
  String _searchQuery = "";
  final Set<String> _togglingFieldKeys = {};

  final TextEditingController _searchController = TextEditingController();

  late final PagingController<int, InventoryVehicle> _pagingController =
      PagingController(
    getNextPageKey: (state) {
      if (state.keys == null || state.keys!.isEmpty) return 1;
      final lastPage = state.pages?.last;
      if (lastPage == null || lastPage.length < _entriesPerPage) return null;
      return (state.keys!.last) + 1;
    },
    fetchPage: (pageKey) async {
      final vm = Provider.of<InventoryViewModel>(context, listen: false);
      return await vm.fetchVehiclesPage(
        pageKey: pageKey,
        pageSize: _entriesPerPage,
        activeTab: _activeTab,
        searchQuery: _searchQuery,
        endpoint: widget.endpoint,
      );
    },
  );

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        context.read<InventoryViewModel>().fetchStats();
      }
    });
  }

  @override
  void dispose() {
    _pagingController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  void showAddVehicleModal() {
    final inventoryVm = context.read<InventoryViewModel>();
    final uidCtrl = TextEditingController(
        text: "#CARUID0${970 + inventoryVm.vehicles.length}");
    final makeModelCtrl = TextEditingController();
    final subtitleCtrl = TextEditingController();
    final yearCtrl = TextEditingController();
    final phoneCtrl = TextEditingController();
    final locationCtrl = TextEditingController();
    final companyCtrl = TextEditingController();
    final agentCtrl = TextEditingController();
    String condition = "Used";
    String status = "Published";

    final formKey = GlobalKey<FormState>();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: _isDarkMode ? const Color(0xFF1E293B) : Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (modalCtx, setModalState) {
            return Padding(
              padding: EdgeInsets.only(
                left: 20,
                right: 20,
                top: 20,
                bottom: MediaQuery.of(modalCtx).viewInsets.bottom + 20,
              ),
              child: Form(
                key: formKey,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            "Add New Vehicle",
                            style: GoogleFonts.poppins(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: _isDarkMode
                                  ? Colors.white
                                  : const Color(0xFF0F172A),
                            ),
                          ),
                          IconButton(
                            icon: const Icon(Icons.close),
                            color:
                                _isDarkMode ? Colors.white70 : Colors.black54,
                            onPressed: () => Navigator.pop(ctx),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      _buildFormField(
                        label: "Vehicle Make & Model",
                        controller: makeModelCtrl,
                        hint: "e.g. TOYOTA | INNOVA CRYSTA",
                        validator: (val) => val == null || val.trim().isEmpty
                            ? "Required"
                            : null,
                      ),
                      const SizedBox(height: 12),
                      _buildFormField(
                        label: "Variant / Subtitle",
                        controller: subtitleCtrl,
                        hint: "e.g. 2.4 ZX 7 STR DIESEL",
                        validator: (val) => val == null || val.trim().isEmpty
                            ? "Required"
                            : null,
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: _buildFormField(
                              label: "Year",
                              controller: yearCtrl,
                              hint: "e.g. 2022",
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  "Condition",
                                  style: GoogleFonts.poppins(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: _isDarkMode
                                        ? Colors.white70
                                        : const Color(0xFF334155),
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 12),
                                  decoration: BoxDecoration(
                                    border: Border.all(
                                      color: _isDarkMode
                                          ? const Color(0xFF475569)
                                          : const Color(0xFFCBD5E1),
                                    ),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: DropdownButtonHideUnderline(
                                    child: DropdownButton<String>(
                                      value: condition,
                                      isExpanded: true,
                                      borderRadius: BorderRadius.circular(12),
                                      elevation: 6,
                                      dropdownColor: _isDarkMode
                                          ? const Color(0xFF1E293B)
                                          : Colors.white,
                                      icon: const Icon(
                                        Icons.keyboard_arrow_down_rounded,
                                        color: Color(0xFF64748B),
                                        size: 20,
                                      ),
                                      selectedItemBuilder: (context) {
                                        return ["Used", "New"].map((c) {
                                          return Align(
                                            alignment: Alignment.centerLeft,
                                            child: Text(
                                              c,
                                              overflow: TextOverflow.ellipsis,
                                              style: GoogleFonts.poppins(
                                                fontSize: 13,
                                                color: _isDarkMode
                                                    ? Colors.white
                                                    : Colors.black87,
                                              ),
                                            ),
                                          );
                                        }).toList();
                                      },
                                      items: ["Used", "New"].map((c) {
                                        final isSelected = c == condition;
                                        return DropdownMenuItem(
                                          value: c,
                                          child: Row(
                                            children: [
                                              Icon(
                                                c == "New"
                                                    ? Icons
                                                        .directions_car_filled_outlined
                                                    : Icons
                                                        .directions_car_outlined,
                                                size: 17,
                                                color: isSelected
                                                    ? AppColors.primary
                                                    : (_isDarkMode
                                                        ? Colors.white60
                                                        : const Color(
                                                            0xFF64748B)),
                                              ),
                                              const SizedBox(width: 8),
                                              Expanded(
                                                child: Text(
                                                  c,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  style: GoogleFonts.poppins(
                                                    fontSize: 13,
                                                    fontWeight: isSelected
                                                        ? FontWeight.w600
                                                        : FontWeight.w400,
                                                    color: isSelected
                                                        ? AppColors.primary
                                                        : (_isDarkMode
                                                            ? Colors.white
                                                            : Colors.black87),
                                                  ),
                                                ),
                                              ),
                                              if (isSelected)
                                                const Icon(
                                                  Icons.check_rounded,
                                                  size: 16,
                                                  color: AppColors.primary,
                                                ),
                                            ],
                                          ),
                                        );
                                      }).toList(),
                                      onChanged: (val) {
                                        if (val != null) {
                                          setModalState(() => condition = val);
                                        }
                                      },
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 24),
                        ],
                      ),
                      const SizedBox(height: 12),
                      _buildFormField(
                        label: "Company / Client",
                        controller: companyCtrl,
                        hint: "e.g. Find My Car",
                      ),
                      const SizedBox(height: 12),
                      _buildFormField(
                        label: "Agent",
                        controller: agentCtrl,
                        hint: "e.g. Auto Care Mohammad Sajid",
                      ),
                      const SizedBox(height: 12),
                      _buildFormField(
                        label: "Phone Number",
                        controller: phoneCtrl,
                        hint: "e.g. 9897323603",
                      ),
                      const SizedBox(height: 12),
                      _buildFormField(
                        label: "Location",
                        controller: locationCtrl,
                        hint: "e.g. Dehradun, Uttaranchal",
                      ),
                      const SizedBox(height: 18),
                      SizedBox(
                        width: double.infinity,
                        height: 46,
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primary,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                          ),
                          onPressed: () {
                            Navigator.pop(ctx);
                            Navigator.push<bool>(
                              context,
                              MaterialPageRoute(
                                  builder: (_) => const AddCarScreen()),
                            ).then((added) {
                              if (added == true && mounted) {
                                _pagingController.refresh();
                                context.read<InventoryViewModel>().fetchStats();
                              }
                            });
                          },
                          child: Text(
                            "Save Vehicle",
                            style: GoogleFonts.poppins(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildFormField({
    required String label,
    required TextEditingController controller,
    String? hint,
    String? Function(String?)? validator,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: GoogleFonts.poppins(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: _isDarkMode ? Colors.white70 : const Color(0xFF334155),
          ),
        ),
        const SizedBox(height: 6),
        TextFormField(
          controller: controller,
          validator: validator,
          style: GoogleFonts.poppins(
            fontSize: 13,
            color: _isDarkMode ? Colors.white : Colors.black87,
          ),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: GoogleFonts.poppins(
              fontSize: 13,
              color: _isDarkMode ? Colors.white38 : Colors.grey.shade400,
            ),
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: BorderSide(
                color: _isDarkMode
                    ? const Color(0xFF475569)
                    : const Color(0xFFCBD5E1),
              ),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: BorderSide(
                color: _isDarkMode
                    ? const Color(0xFF475569)
                    : const Color(0xFFCBD5E1),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Future<void> _exportToExcel() async {
    final inventoryVm = context.read<InventoryViewModel>();
    final selectedIds = inventoryVm.vehicles
        .where((v) => v.isSelected)
        .map((v) => v.id.trim())
        .where((id) => id.isNotEmpty)
        .toList();
    final selectedCount = selectedIds.length;
    final totalCount = inventoryVm.vehicles.length;
    final messenger = ScaffoldMessenger.of(context);

    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          selectedCount > 0
              ? "Exporting $selectedCount selected vehicles..."
              : "Exporting all $totalCount vehicles...",
          style: GoogleFonts.poppins(fontSize: 13),
        ),
        backgroundColor: AppColors.primary,
        duration: const Duration(seconds: 15),
      ),
    );

    try {
      final result = await inventoryVm.exportCars(
        ids: selectedIds,
        search: _searchController.text.trim(),
      );
      if (!mounted) return;
      messenger.hideCurrentSnackBar();

      if (result != null && result.startsWith('http')) {
        await DocumentViewerModal.openUrl(
          context,
          result,
          mode: LaunchMode.externalApplication,
        );
      }
    } catch (e) {
      if (!mounted) return;
      messenger.hideCurrentSnackBar();
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            e.toString().replaceFirst('Exception: ', ''),
            style: GoogleFonts.poppins(fontSize: 12.5),
          ),
          backgroundColor: Colors.redAccent,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final inventoryVm = context.watch<InventoryViewModel>();
    final selectedCount = inventoryVm.selectedCount;

    return Scaffold(
      backgroundColor:
          _isDarkMode ? const Color(0xFF0F172A) : AppColors.background,
      drawer: const CrmDrawer(),
      bottomNavigationBar: selectedCount > 0
          ? Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: _isDarkMode ? const Color(0xFF1E293B) : Colors.white,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black
                        .withValues(alpha: _isDarkMode ? 0.3 : 0.08),
                    blurRadius: 10,
                    offset: const Offset(0, -3),
                  ),
                ],
                border: Border(
                  top: BorderSide(
                    color: _isDarkMode
                        ? const Color(0xFF334155)
                        : const Color(0xFFE2E8F0),
                  ),
                ),
              ),
              child: SafeArea(
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    // Checkbox + "2 selected"
                    InkWell(
                      onTap: () {
                        final allSelected =
                            inventoryVm.vehicles.every((v) => v.isSelected);
                        for (var v in inventoryVm.vehicles) {
                          v.isSelected = !allSelected;
                        }
                        setState(() {});
                      },
                      child: Row(
                        children: [
                          SizedBox(
                            width: 22,
                            height: 22,
                            child: Checkbox(
                              value: inventoryVm.vehicles.isNotEmpty &&
                                  inventoryVm.vehicles
                                      .every((v) => v.isSelected),
                              activeColor: AppColors.primary,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(4),
                              ),
                              onChanged: (val) {
                                for (var v in inventoryVm.vehicles) {
                                  v.isSelected = val ?? false;
                                }
                                setState(() {});
                              },
                            ),
                          ),
                          const SizedBox(width: 10),
                          Text(
                            "$selectedCount selected",
                            style: GoogleFonts.poppins(
                              fontSize: 13.5,
                              fontWeight: FontWeight.bold,
                              color: _isDarkMode
                                  ? Colors.white
                                  : const Color(0xFF0F172A),
                            ),
                          ),
                          const SizedBox(width: 24),
                        ],
                      ),
                    ),

                    // "Export Selected" Green Button
                    ElevatedButton(
                      onPressed: _exportToExcel,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(
                            horizontal: 20, vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      child: Text(
                        "Export Selected",
                        style: GoogleFonts.poppins(
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            )
          : null,
      appBar: AppBar(
        backgroundColor: _isDarkMode ? const Color(0xFF1E293B) : Colors.white,
        elevation: 0.5,
        leading: CustomBackButton(isDarkMode: _isDarkMode),
        title: Text(
          widget.title,
          style: GoogleFonts.poppins(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: _isDarkMode ? Colors.white : const Color(0xFF0F172A),
          ),
        ),
        actions: const [
          AdminProfileAvatar(),
          SizedBox(width: 14),
        ],
      ),
      body: PagingListener<int, InventoryVehicle>(
        controller: _pagingController,
        builder: (context, state, fetchNextPage) => Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // 1. Top Buttons Row: "+ Add Vehicle" (Royal Blue) & "Export to Excel" (White with Blue Border)
                  Row(
                    children: [
                      const SizedBox(width: 16),
                      if (RbacHelper.hasActionAccess(context, 'cars', 'add',
                          listen: true)) ...[
                      SizedBox(
                        width: 135,
                        height: 42,
                        child: ElevatedButton.icon(
                          onPressed: () async {
                            final result = await Navigator.push<bool>(
                              context,
                              MaterialPageRoute(
                                  builder: (_) => const AddCarScreen()),
                            );
                            if (result == true && mounted) {
                              _pagingController.refresh();
                            }
                          },
                          icon: const Icon(Icons.add,
                              size: 16, color: Colors.white),
                          label: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              "Add Vehicle",
                              style: GoogleFonts.poppins(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: Colors.white,
                              ),
                            ),
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primary,
                            elevation: 0,
                            padding: const EdgeInsets.symmetric(horizontal: 10),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 24),
                      ],
                      SizedBox(
                        width: 135,
                        height: 42,
                        child: ElevatedButton.icon(
                          onPressed: _exportToExcel,
                          icon: const Icon(
                            Icons.file_download_outlined,
                            size: 16,
                            color: AppColors.primary,
                          ),
                          label: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              "Export to Excel",
                              style: GoogleFonts.poppins(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                                color: AppColors.primary,
                              ),
                            ),
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.white,
                            foregroundColor: AppColors.primary,
                            side: const BorderSide(
                              color: AppColors.primary,
                              width: 1.5,
                            ),
                            elevation: 0,
                            padding: const EdgeInsets.symmetric(horizontal: 10),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),

                  // 2. Tabs: All Cars | New Cars | Used Cars
                  Row(
                    children: [
                      _buildTab("All Cars"),
                      const SizedBox(width: 22),
                      _buildTab("New Cars"),
                      const SizedBox(width: 22),
                      _buildTab("Used Cars"),
                    ],
                  ),
                  Divider(
                    height: 1,
                    thickness: 1,
                    color: _isDarkMode
                        ? const Color(0xFF334155)
                        : const Color(0xFFE2E8F0),
                  ),
                  const SizedBox(height: 12),

                  // 3. Search Field (Full Width)
                  TextField(
                    controller: _searchController,
                    onChanged: (val) {
                      setState(() {
                        _searchQuery = val;
                      });
                      _pagingController.refresh();
                    },
                    style: GoogleFonts.poppins(
                      fontSize: 13,
                      color: _isDarkMode ? Colors.white : Colors.black87,
                    ),
                    decoration: InputDecoration(
                      hintText: "Search..",
                      hintStyle: GoogleFonts.poppins(
                        fontSize: 13,
                        color: const Color(0xFF94A3B8),
                      ),
                      prefixIcon: Icon(
                        Icons.search,
                        size: 20,
                        color: _isDarkMode
                            ? Colors.grey.shade400
                            : const Color(0xFF003366),
                      ),
                      suffixIcon: _searchController.text.isNotEmpty
                          ? IconButton(
                              icon: const Icon(Icons.clear, size: 18),
                              onPressed: () {
                                _searchController.clear();
                                setState(() {
                                  _searchQuery = "";
                                });
                                _pagingController.refresh();
                              },
                            )
                          : null,
                      filled: true,
                      fillColor: _isDarkMode
                          ? const Color(0xFF1E293B)
                          : const Color(0xFFF8FAFC),
                      contentPadding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 10),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: BorderSide(
                          color: _isDarkMode
                              ? const Color(0xFF334155)
                              : const Color(0xFFE2E8F0),
                        ),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: BorderSide(
                          color: _isDarkMode
                              ? const Color(0xFF334155)
                              : const Color(0xFFE2E8F0),
                        ),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: BorderSide(
                          color: _isDarkMode
                              ? const Color(0xFF00A3FF)
                              : const Color(0xFF003366),
                          width: 1.5,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                ],
              ),
            ),
            Expanded(
              child: RefreshIndicator(
                color: AppColors.primary,
                onRefresh: () async {
                  await Future.wait([
                    context.read<InventoryViewModel>().fetchStats(),
                    Future.sync(() => _pagingController.refresh()),
                  ]);
                },
                child: CustomScrollView(
                  slivers: [
                    SliverPadding(
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      sliver: PagedSliverList<int, InventoryVehicle>(
                        state: state,
                        fetchNextPage: fetchNextPage,
                        builderDelegate:
                            PagedChildBuilderDelegate<InventoryVehicle>(
                          itemBuilder: (context, vehicle, index) =>
                              _buildVehicleCard(vehicle, index),
                          noItemsFoundIndicatorBuilder: (context) =>
                              _buildNoItemsFound(),
                          firstPageProgressIndicatorBuilder: (context) =>
                              _buildLoadingIndicator(),
                          newPageProgressIndicatorBuilder: (context) =>
                              _buildLoadingIndicator(),
                          firstPageErrorIndicatorBuilder: (context) =>
                              _buildErrorIndicator(state.error),
                          newPageErrorIndicatorBuilder: (context) =>
                              _buildErrorIndicator(state.error),
                        ),
                      ),
                    ),
                    const SliverToBoxAdapter(
                      child: SizedBox(height: 20),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildVehicleCard(InventoryVehicle vehicle, int index) {
    final dividerColor =
        _isDarkMode ? const Color(0xFF334155) : const Color(0xFFF1F5F9);
    final isInactive = vehicle.status.trim().toLowerCase() == 'inactive';
    final strikeDecoration =
        isInactive ? TextDecoration.lineThrough : TextDecoration.none;
    final availLower = vehicle.availability.toLowerCase();
    final Color availBg;
    final Color availText;
    final Color availBorder;
    if (availLower == 'upcoming') {
      availBg = const Color(0xFFFFFBEB);
      availText = const Color(0xFFB45309);
      availBorder = const Color(0xFFFDE68A);
    } else if (availLower == 'sold') {
      availBg = const Color(0xFFFEF2F2);
      availText = const Color(0xFFDC2626);
      availBorder = const Color(0xFFFECACA);
    } else {
      availBg = AppColors.chipAvailableBg;
      availText = AppColors.chipAvailableText;
      availBorder = const Color(0xFFA7F3D0);
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: _isDarkMode ? const Color(0xFF1E293B) : Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color:
              _isDarkMode ? const Color(0xFF334155) : const Color(0xFFE2E8F0),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: _isDarkMode ? 0.2 : 0.03),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Top Header Row: Checkbox + UID + Year + Condition + Availability + #Index
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 8),
            child: Row(
              children: [
                SizedBox(
                  width: 20,
                  height: 20,
                  child: Checkbox(
                    value: vehicle.isSelected,
                    activeColor: AppColors.primary,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(4),
                    ),
                    side: BorderSide(
                      color: _isDarkMode
                          ? const Color(0xFF64748B)
                          : const Color(0xFFCBD5E1),
                      width: 1.5,
                    ),
                    onChanged: (val) {
                      setState(() {
                        vehicle.isSelected = val ?? false;
                      });
                    },
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  "${index + 1}",
                  style: GoogleFonts.poppins(
                    fontSize: 10.5,
                    fontWeight: FontWeight.bold,
                    color: _isDarkMode
                        ? Colors.grey.shade400
                        : const Color(0xFF64748B),
                  ),
                ),
                const SizedBox(width: 6),
                Text(
                  vehicle.id,
                  style: GoogleFonts.poppins(
                    fontSize: 11.5,
                    fontWeight: FontWeight.bold,
                    color: AppColors.primary,
                    decoration: strikeDecoration,
                    decorationColor: AppColors.primary,
                  ),
                ),
                if (vehicle.year.isNotEmpty) ...[
                  const SizedBox(width: 6),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: _isDarkMode
                          ? const Color(0xFF334155)
                          : const Color(0xFFF1F5F9),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      vehicle.year,
                      style: GoogleFonts.poppins(
                        fontSize: 9.5,
                        fontWeight: FontWeight.w600,
                        color: _isDarkMode
                            ? Colors.white70
                            : const Color(0xFF334155),
                      ),
                    ),
                  ),
                ],
                const Spacer(),
                if (vehicle.condition.isNotEmpty)
                  Builder(
                    builder: (_) {
                      final isNewCar =
                          vehicle.condition.trim().toLowerCase() == 'new';
                      final condBg = isNewCar
                          ? const Color(0xFFEFF6FF)
                          : const Color(0xFFFFFBEB);
                      final condBorder = isNewCar
                          ? const Color(0xFFBFDBFE)
                          : const Color(0xFFFDE68A);
                      final condText = isNewCar
                          ? const Color(0xFF1D4ED8)
                          : const Color(0xFFD97706);
                      return Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 7, vertical: 2),
                        decoration: BoxDecoration(
                          color: condBg,
                          borderRadius: BorderRadius.circular(5),
                          border: Border.all(color: condBorder),
                        ),
                        child: Text(
                          vehicle.condition,
                          style: GoogleFonts.poppins(
                            fontSize: 9.5,
                            fontWeight: FontWeight.w600,
                            color: condText,
                          ),
                        ),
                      );
                    },
                  ),
                if (vehicle.condition.isNotEmpty &&
                    vehicle.availability.isNotEmpty)
                  const SizedBox(width: 5),
                if (vehicle.availability.isNotEmpty)
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                    decoration: BoxDecoration(
                      color: availBg,
                      borderRadius: BorderRadius.circular(5),
                      border: Border.all(color: availBorder),
                    ),
                    child: Text(
                      vehicle.availability,
                      style: GoogleFonts.poppins(
                        fontSize: 9.5,
                        fontWeight: FontWeight.w600,
                        color: availText,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          Divider(height: 1, thickness: 1, color: dividerColor),

          // Middle Row: Car Thumbnail + Make/Model + Subtitle + Client
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                GestureDetector(
                  onTap: vehicle.image.startsWith('http')
                      ? () => showCarImagePreviewDialog(
                            context,
                            vehicle.images.isNotEmpty
                                ? vehicle.images
                                : [vehicle.image],
                          )
                      : null,
                  child: Container(
                    width: 104,
                    height: 70,
                    decoration: BoxDecoration(
                      color: _isDarkMode
                          ? const Color(0xFF334155)
                          : const Color(0xFFE2E8F0),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: vehicle.image.startsWith('http')
                        ? ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: Image.network(
                              vehicle.image,
                              width: 104,
                              height: 70,
                              fit: BoxFit.cover,
                              errorBuilder: (_, __, ___) => Icon(
                                Icons.directions_car_rounded,
                                size: 28,
                                color: _isDarkMode
                                    ? Colors.white60
                                    : const Color(0xFF546E7A),
                              ),
                            ),
                          )
                        : Icon(
                            Icons.directions_car_rounded,
                            size: 28,
                            color: _isDarkMode
                                ? Colors.white60
                                : const Color(0xFF546E7A),
                          ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        vehicle.makeModel,
                        style: GoogleFonts.poppins(
                          fontSize: 12.5,
                          fontWeight: FontWeight.bold,
                          color: _isDarkMode
                              ? Colors.white
                              : const Color(0xFF0F172A),
                          decoration: strikeDecoration,
                          decorationColor: _isDarkMode
                              ? Colors.white
                              : const Color(0xFF0F172A),
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      if (vehicle.subtitle.isNotEmpty &&
                          vehicle.subtitle.toLowerCase() !=
                              vehicle.makeModel.toLowerCase()) ...[
                        const SizedBox(height: 2),
                        Text(
                          vehicle.subtitle,
                          style: GoogleFonts.poppins(
                            fontSize: 10.5,
                            color: _isDarkMode
                                ? Colors.grey.shade400
                                : const Color(0xFF64748B),
                            decoration: strikeDecoration,
                            decorationColor: _isDarkMode
                                ? Colors.grey.shade400
                                : const Color(0xFF64748B),
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                      if (vehicle.company.isNotEmpty) ...[
                        const SizedBox(height: 5),
                        Row(
                          children: [
                            Icon(
                              Icons.badge_outlined,
                              size: 13,
                              color: _isDarkMode
                                  ? Colors.grey.shade400
                                  : const Color(0xFF94A3B8),
                            ),
                            const SizedBox(width: 4),
                            Text(
                              "C: ",
                              style: GoogleFonts.poppins(
                                fontSize: 10.5,
                                color: _isDarkMode
                                    ? Colors.grey.shade400
                                    : const Color(0xFF64748B),
                                decoration: strikeDecoration,
                                decorationColor: _isDarkMode
                                    ? Colors.grey.shade400
                                    : const Color(0xFF64748B),
                              ),
                            ),
                            Flexible(
                              child: Text(
                                vehicle.company,
                                style: GoogleFonts.poppins(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w600,
                                  color: _isDarkMode
                                      ? Colors.white
                                      : const Color(0xFF0F172A),
                                  decoration: strikeDecoration,
                                  decorationColor: _isDarkMode
                                      ? Colors.white
                                      : const Color(0xFF0F172A),
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
          Divider(height: 1, thickness: 1, color: dividerColor),

          // Agent + Phone + Location + Date Section
          if (vehicle.agent.isNotEmpty ||
              vehicle.phone.isNotEmpty ||
              vehicle.location.isNotEmpty ||
              vehicle.date.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (vehicle.agent.isNotEmpty) ...[
                    Row(
                      children: [
                        Icon(
                          Icons.person_outline,
                          size: 14,
                          color: _isDarkMode
                              ? Colors.grey.shade400
                              : const Color(0xFF94A3B8),
                        ),
                        const SizedBox(width: 5),
                        Text(
                          "A: ",
                          style: GoogleFonts.poppins(
                            fontSize: 11,
                            color: _isDarkMode
                                ? Colors.grey.shade400
                                : const Color(0xFF64748B),
                            decoration: strikeDecoration,
                            decorationColor: _isDarkMode
                                ? Colors.grey.shade400
                                : const Color(0xFF64748B),
                          ),
                        ),
                        Expanded(
                          child: Text(
                            vehicle.agent,
                            style: GoogleFonts.poppins(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: _isDarkMode
                                  ? Colors.white
                                  : const Color(0xFF0F172A),
                              decoration: strikeDecoration,
                              decorationColor: _isDarkMode
                                  ? Colors.white
                                  : const Color(0xFF0F172A),
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                    if (vehicle.phone.isNotEmpty ||
                        vehicle.location.isNotEmpty ||
                        vehicle.date.isNotEmpty)
                      const SizedBox(height: 5),
                  ],
                  if (vehicle.phone.isNotEmpty || vehicle.date.isNotEmpty) ...[
                    Row(
                      children: [
                        if (vehicle.phone.isNotEmpty) ...[
                          Icon(
                            Icons.phone_outlined,
                            size: 13,
                            color: _isDarkMode
                                ? Colors.grey.shade400
                                : const Color(0xFF94A3B8),
                          ),
                          const SizedBox(width: 5),
                          Text(
                            vehicle.phone,
                            style: GoogleFonts.poppins(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w500,
                              color: _isDarkMode
                                  ? Colors.grey.shade300
                                  : const Color(0xFF334155),
                              decoration: strikeDecoration,
                              decorationColor: _isDarkMode
                                  ? Colors.grey.shade300
                                  : const Color(0xFF334155),
                            ),
                          ),
                          const SizedBox(width: 24),
                        ],
                        const Spacer(),
                        if (vehicle.date.isNotEmpty) ...[
                          Icon(
                            Icons.calendar_today_outlined,
                            size: 12,
                            color: _isDarkMode
                                ? Colors.grey.shade400
                                : const Color(0xFF94A3B8),
                          ),
                          const SizedBox(width: 4),
                          Text(
                            vehicle.date,
                            style: GoogleFonts.poppins(
                              fontSize: 10.5,
                              color: _isDarkMode
                                  ? Colors.grey.shade400
                                  : const Color(0xFF64748B),
                              decoration: strikeDecoration,
                              decorationColor: _isDarkMode
                                  ? Colors.grey.shade400
                                  : const Color(0xFF64748B),
                            ),
                          ),
                          const SizedBox(width: 24),
                        ],
                      ],
                    ),
                    if (vehicle.location.isNotEmpty) const SizedBox(height: 5),
                  ],
                  if (vehicle.location.isNotEmpty)
                    Row(
                      children: [
                        Icon(
                          Icons.location_on_outlined,
                          size: 13,
                          color: _isDarkMode
                              ? Colors.grey.shade400
                              : const Color(0xFF94A3B8),
                        ),
                        const SizedBox(width: 5),
                        Expanded(
                          child: Text(
                            vehicle.location,
                            style: GoogleFonts.poppins(
                              fontSize: 10.5,
                              color: _isDarkMode
                                  ? Colors.grey.shade400
                                  : const Color(0xFF64748B),
                              decoration: strikeDecoration,
                              decorationColor: _isDarkMode
                                  ? Colors.grey.shade400
                                  : const Color(0xFF64748B),
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                ],
              ),
            ),
          Divider(height: 1, thickness: 1, color: dividerColor),

          // Bottom Row: Status Pills on Left + Action Icons on Right
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
            child: Row(
              children: [
                Expanded(
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                // Status 1: Inactive or Published (toggles via POST /cars/{id}/toggle-field)
                Builder(
                  builder: (_) {
                    final canToggleCarStatus = RbacHelper.hasActionAccess(
                        context, 'cars', 'car_status');
                    final targetId = _resolveTargetCarId(vehicle);
                    final isToggling =
                        _togglingFieldKeys.contains('status:$targetId');
                    final chipColor = isInactive
                        ? AppColors.chipInactiveText
                        : AppColors.chipPublishedText;
                    return InkWell(
                      onTap: (isToggling || !canToggleCarStatus)
                          ? null
                          : () => _toggleVehicleField(vehicle, field: 'status'),
                      borderRadius: BorderRadius.circular(5),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: isInactive
                              ? AppColors.chipInactiveBg
                              : AppColors.chipPublishedBg,
                          borderRadius: BorderRadius.circular(5),
                        ),
                        child: isToggling
                            ? SizedBox(
                                width: 11,
                                height: 11,
                                child: CircularProgressIndicator(
                                  strokeWidth: 1.6,
                                  color: chipColor,
                                ),
                              )
                            : Text(
                                vehicle.status,
                                style: GoogleFonts.poppins(
                                  fontSize: 9.5,
                                  fontWeight: FontWeight.bold,
                                  color: chipColor,
                                ),
                              ),
                      ),
                    );
                  },
                ),
                const SizedBox(width: 6),

                // Status 2: Public / Private (toggles via POST /cars/{id}/toggle-field)
                Builder(
                  builder: (_) {
                    final canToggleCarStatus = RbacHelper.hasActionAccess(
                        context, 'cars', 'car_status');
                    final targetId = _resolveTargetCarId(vehicle);
                    final isToggling =
                        _togglingFieldKeys.contains('visibility:$targetId');
                    final isPrivate =
                        vehicle.visibility.trim().toLowerCase() == 'private';
                    final visBg = isPrivate
                        ? (_isDarkMode
                            ? const Color(0xFF334155)
                            : const Color(0xFFE2E8F0))
                        : AppColors.chipPublicBg;
                    final visText = isPrivate
                        ? (_isDarkMode
                            ? const Color(0xFFCBD5E1)
                            : const Color(0xFF475569))
                        : AppColors.chipPublicText;
                    return InkWell(
                      onTap: (isToggling || !canToggleCarStatus)
                          ? null
                          : () => _toggleVehicleField(
                                vehicle,
                                field: 'visibility',
                              ),
                      borderRadius: BorderRadius.circular(5),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: visBg,
                          borderRadius: BorderRadius.circular(5),
                        ),
                        child: isToggling
                            ? SizedBox(
                                width: 11,
                                height: 11,
                                child: CircularProgressIndicator(
                                  strokeWidth: 1.6,
                                  color: visText,
                                ),
                              )
                            : Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    isPrivate
                                        ? Icons.lock_outline
                                        : Icons.home_outlined,
                                    size: 11,
                                    color: visText,
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    vehicle.visibility,
                                    style: GoogleFonts.poppins(
                                      fontSize: 9.5,
                                      fontWeight: FontWeight.bold,
                                      color: visText,
                                    ),
                                  ),
                                ],
                              ),
                      ),
                    );
                  },
                ),
                if (vehicle.availability.isNotEmpty) ...[
                  const SizedBox(width: 6),

                  // Status 3: Availability (Sold / Upcoming / Available via POST /cars/{id}/toggle-field)
                  Builder(
                    builder: (_) {
                      final canToggleCarStatus = RbacHelper.hasActionAccess(
                          context, 'cars', 'car_status');
                      final targetId = _resolveTargetCarId(vehicle);
                      final isToggling =
                          _togglingFieldKeys.contains('car_status:$targetId');
                      return InkWell(
                        onTap: (isToggling || !canToggleCarStatus)
                            ? null
                            : () => _toggleVehicleField(
                                  vehicle,
                                  field: 'car_status',
                                ),
                        borderRadius: BorderRadius.circular(5),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: availBg,
                            borderRadius: BorderRadius.circular(5),
                          ),
                          child: isToggling
                              ? SizedBox(
                                  width: 11,
                                  height: 11,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 1.6,
                                    color: availText,
                                  ),
                                )
                              : Text(
                                  vehicle.availability,
                                  style: GoogleFonts.poppins(
                                    fontSize: 9.5,
                                    fontWeight: FontWeight.bold,
                                    color: availText,
                                  ),
                                ),
                        ),
                      );
                    },
                  ),
                ],
                      ],
                    ),
                  ),
                ),

                const SizedBox(width: 8),

                // Action Icons: Assign, Edit, Delete, History
                if (RbacHelper.hasActionAccess(
                    context, 'cars', 'assigned_to')) ...[
                  InkWell(
                    onTap: () => _assignVehicle(vehicle),
                    child: Tooltip(
                      message: "Assign Staff / Dealer",
                      child: Padding(
                        padding: const EdgeInsets.all(4),
                        child: Icon(
                          Icons.person_add_alt_1_outlined,
                          size: 17,
                          color: _isDarkMode
                              ? Colors.grey.shade400
                              : const Color(0xFF64748B),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                ],
                if (RbacHelper.hasActionAccess(context, 'cars', 'edit')) ...[
                  InkWell(
                    onTap: () => _editVehicle(vehicle),
                    child: Padding(
                      padding: const EdgeInsets.all(4),
                      child: Icon(
                        Icons.edit_outlined,
                        size: 17,
                        color: _isDarkMode
                            ? Colors.grey.shade400
                            : const Color(0xFF64748B),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                ],
                if (RbacHelper.hasActionAccess(context, 'cars', 'delete')) ...[
                  InkWell(
                    onTap: () => _deleteVehicle(vehicle),
                    child: Padding(
                      padding: const EdgeInsets.all(4),
                      child: Icon(
                        Icons.delete_outline,
                        size: 17,
                        color: _isDarkMode
                            ? Colors.grey.shade400
                            : const Color(0xFF64748B),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                ],
                InkWell(
                  onTap: () => _viewVehicleLogs(vehicle),
                  child: Padding(
                    padding: const EdgeInsets.all(4),
                    child: Icon(
                      Icons.history,
                      size: 17,
                      color: _isDarkMode
                          ? Colors.grey.shade400
                          : const Color(0xFF64748B),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorIndicator(Object? error) {
    final msg = error?.toString().replaceFirst("Exception: ", "") ??
        "Failed to load vehicles";
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 32, horizontal: 16),
      child: Center(
        child: Column(
          children: [
            const Icon(
              Icons.error_outline_rounded,
              size: 40,
              color: AppColors.paletteRed,
            ),
            const SizedBox(height: 8),
            Text(
              msg,
              textAlign: TextAlign.center,
              style: GoogleFonts.poppins(
                fontSize: 12.5,
                color: _isDarkMode ? Colors.white70 : const Color(0xFF475569),
              ),
            ),
            const SizedBox(height: 10),
            OutlinedButton(
              onPressed: () => _pagingController.refresh(),
              style: OutlinedButton.styleFrom(
                side: const BorderSide(color: AppColors.primary),
                foregroundColor: AppColors.primary,
              ),
              child: Text(
                "Retry",
                style: GoogleFonts.poppins(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNoItemsFound() {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 40),
      child: Center(
        child: Column(
          children: [
            Icon(
              Icons.directions_car_outlined,
              size: 44,
              color: _isDarkMode ? Colors.grey.shade600 : Colors.grey.shade400,
            ),
            const SizedBox(height: 10),
            Text(
              "No entries found",
              style: GoogleFonts.poppins(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color:
                    _isDarkMode ? Colors.grey.shade400 : Colors.grey.shade600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLoadingIndicator() {
    return const Padding(
      padding: EdgeInsets.symmetric(vertical: 24),
      child: Center(
        child: SizedBox(
          width: 24,
          height: 24,
          child: CircularProgressIndicator(
            strokeWidth: 2,
            color: AppColors.primary,
          ),
        ),
      ),
    );
  }

  // Tab Item with Blue Indicator
  Widget _buildTab(String title) {
    final isActive = _activeTab == title;
    return InkWell(
      onTap: () {
        if (_activeTab != title) {
          setState(() {
            _activeTab = title;
          });
          _pagingController.refresh();
        }
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
        decoration: BoxDecoration(
          border: Border(
            bottom: BorderSide(
              color: isActive ? AppColors.primary : Colors.transparent,
              width: 2.2,
            ),
          ),
        ),
        child: Text(
          title,
          style: GoogleFonts.poppins(
            fontSize: 13,
            fontWeight: isActive ? FontWeight.w600 : FontWeight.w500,
            color: isActive
                ? AppColors.primary
                : (_isDarkMode
                    ? Colors.grey.shade400
                    : const Color(0xFF64748B)),
          ),
        ),
      ),
    );
  }

  String _resolveTargetCarId(InventoryVehicle v) {
    final rawApiId = (v.apiId ?? '').trim();
    if (rawApiId.isNotEmpty) return rawApiId;
    return v.id.replaceAll(RegExp(r'[^0-9]'), '');
  }

  Future<void> _toggleVehicleField(
    InventoryVehicle v, {
    required String field,
  }) async {
    final targetId = _resolveTargetCarId(v);
    if (targetId.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Vehicle ID missing for update."),
          backgroundColor: Color(0xFFEF4D56),
        ),
      );
      return;
    }

    final toggleKey = '$field:$targetId';
    final isVisibility = field == 'visibility';
    final isCarStatus = field == 'car_status';
    setState(() => _togglingFieldKeys.add(toggleKey));
    try {
      final vm = context.read<InventoryViewModel>();
      final updatedValue = await vm.toggleVehicleField(
        carId: targetId,
        field: field,
        currentValue: isVisibility
            ? v.visibility
            : (isCarStatus ? v.availability : v.status),
      );
      if (!mounted) return;
      if (updatedValue != null) {
        final pages = _pagingController.value.pages;
        if (pages != null) {
          _pagingController.value = _pagingController.value.copyWith(
            pages: pages
                .map(
                  (page) => page.map((item) {
                    if (_resolveTargetCarId(item) != targetId) return item;
                    if (isVisibility) {
                      return item.copyWith(visibility: updatedValue);
                    }
                    if (isCarStatus) {
                      return item.copyWith(availability: updatedValue);
                    }
                    return item.copyWith(status: updatedValue);
                  }).toList(),
                )
                .toList(),
          );
        }
        final valLower = updatedValue.toLowerCase();
        final snackColor = valLower == 'inactive' ||
                valLower == 'private' ||
                valLower == 'sold'
            ? const Color(0xFFEF4D56)
            : (valLower == 'upcoming'
                ? const Color(0xFFD97706)
                : const Color(0xFF10B981));
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text("${v.id} marked as $updatedValue"),
            backgroundColor: snackColor,
            duration: const Duration(seconds: 2),
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString().replaceFirst('Exception: ', '')),
          backgroundColor: const Color(0xFFEF4D56),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _togglingFieldKeys.remove(toggleKey));
      }
    }
  }

  Future<void> _assignVehicle(InventoryVehicle v) async {
    final targetId = _resolveTargetCarId(v);
    if (targetId.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Vehicle ID missing for assignment"),
          backgroundColor: Color(0xFFEF4D56),
        ),
      );
      return;
    }

    final adminsVm = context.read<AdministratorsViewModel>();
    if (adminsVm.administrators.isEmpty) {
      await adminsVm.fetchAdministrators();
    }
    if (!mounted) return;

    int? selectedAdminId;
    bool isSaving = false;
    String searchText = '';

    await showDialog(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setDlgState) {
            final filtered = adminsVm.administrators.where((a) {
              if (searchText.trim().isEmpty) return true;
              final q = searchText.trim().toLowerCase();
              return a.fullName.toLowerCase().contains(q) ||
                  (a.role?.name ?? '').toLowerCase().contains(q) ||
                  a.administratorId.toLowerCase().contains(q);
            }).toList();

            return AlertDialog(
              backgroundColor:
                  _isDarkMode ? const Color(0xFF1E293B) : Colors.white,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14)),
              title: Text(
                "Assign Vehicle (${v.id})",
                style: GoogleFonts.poppins(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: _isDarkMode ? Colors.white : const Color(0xFF0F172A),
                ),
              ),
              content: SizedBox(
                width: 340,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      onChanged: (val) => setDlgState(() => searchText = val),
                      decoration: InputDecoration(
                        hintText: "Search staff / dealer...",
                        prefixIcon: const Icon(Icons.search, size: 18),
                        isDense: true,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxHeight: 240),
                      child: filtered.isEmpty
                          ? Center(
                              child: Padding(
                                padding: const EdgeInsets.all(16),
                                child: Text(
                                  "No administrators found",
                                  style: GoogleFonts.poppins(fontSize: 12),
                                ),
                              ),
                            )
                          : ListView.builder(
                              shrinkWrap: true,
                              itemCount: filtered.length,
                              itemBuilder: (_, i) {
                                final admin = filtered[i];
                                final isSelected = selectedAdminId == admin.id;
                                return ListTile(
                                  dense: true,
                                  selected: isSelected,
                                  leading: Icon(
                                    isSelected
                                        ? Icons.radio_button_checked
                                        : Icons.radio_button_off,
                                    size: 18,
                                    color: isSelected
                                        ? const Color(0xFF0284C7)
                                        : Colors.grey,
                                  ),
                                  title: Text(
                                    admin.fullName,
                                    style: GoogleFonts.poppins(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  subtitle: Text(
                                    "${admin.administratorId} • ${admin.role?.name ?? 'Staff'}",
                                    style: GoogleFonts.poppins(fontSize: 11),
                                  ),
                                  onTap: isSaving
                                      ? null
                                      : () => setDlgState(
                                            () => selectedAdminId = admin.id,
                                          ),
                                );
                              },
                            ),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: isSaving ? null : () => Navigator.pop(ctx),
                  child: const Text("Cancel"),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF0284C7),
                    foregroundColor: Colors.white,
                  ),
                  onPressed: (isSaving || selectedAdminId == null)
                      ? null
                      : () async {
                          setDlgState(() => isSaving = true);
                          final ok = await this
                              .context
                              .read<InventoryViewModel>()
                              .assignCar(
                                carId: targetId,
                                assignedTo: selectedAdminId,
                              );
                          if (!ctx.mounted) return;
                          Navigator.pop(ctx);
                          if (ok) {
                            _pagingController.refresh();
                            ScaffoldMessenger.of(this.context).showSnackBar(
                              const SnackBar(
                                content: Text("Vehicle assigned successfully"),
                                backgroundColor: Color(0xFF10B981),
                              ),
                            );
                          } else {
                            ScaffoldMessenger.of(this.context).showSnackBar(
                              const SnackBar(
                                content: Text("Failed to assign vehicle"),
                                backgroundColor: Color(0xFFEF4D56),
                              ),
                            );
                          }
                        },
                  child: isSaving
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                              strokeWidth: 2, color: Colors.white),
                        )
                      : const Text("Assign"),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Future<void> _editVehicle(InventoryVehicle v) async {
    final result = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => AddCarScreen(
          carUid: v.id,
          carApiId: v.apiId,
          isEdit: true,
        ),
      ),
    );
    if (result == true && mounted) {
      _pagingController.refresh();
    }
  }

  void _deleteVehicle(InventoryVehicle v) {
    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: _isDarkMode ? const Color(0xFF1E293B) : Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
        ),
        clipBehavior: Clip.antiAlias,
        insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Header
            Container(
              color: const Color(0xFFEF4D56),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    "Confirm Delete?",
                    style: GoogleFonts.poppins(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  InkWell(
                    onTap: () => Navigator.pop(ctx),
                    child: const Icon(
                      Icons.close,
                      color: Colors.white,
                      size: 20,
                    ),
                  ),
                ],
              ),
            ),
            // Body Content
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 20, 16, 28),
              child: Text(
                "This action cannot be undone. Checks for dependencies will be performed.",
                style: GoogleFonts.poppins(
                  fontSize: 14,
                  color: _isDarkMode ? Colors.white70 : const Color(0xFF4A5568),
                  height: 1.4,
                ),
              ),
            ),
            // Actions
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF95A0C5),
                      foregroundColor: Colors.white,
                      elevation: 0,
                      minimumSize: const Size(74, 36),
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(6),
                      ),
                    ),
                    onPressed: () => Navigator.pop(ctx),
                    child: Text(
                      "Cancel",
                      style: GoogleFonts.poppins(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFEF4D56),
                      foregroundColor: Colors.white,
                      elevation: 0,
                      minimumSize: const Size(70, 36),
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(6),
                      ),
                    ),
                    onPressed: () async {
                      final messenger = ScaffoldMessenger.of(context);
                      final vm = context.read<InventoryViewModel>();
                      final rawApiId = (v.apiId ?? '').trim();
                      final targetId = rawApiId.isNotEmpty
                          ? rawApiId
                          : v.id.replaceAll(RegExp(r'[^0-9]'), '');
                      Navigator.pop(ctx);
                      if (targetId.isEmpty) {
                        messenger.showSnackBar(
                          const SnackBar(
                            content: Text("Vehicle ID missing for delete."),
                            backgroundColor: Color(0xFFEF4D56),
                          ),
                        );
                        return;
                      }
                      try {
                        final ok = await vm.deleteVehicleById(
                          targetId,
                          localId: v.id,
                        );
                        if (!mounted) return;
                        if (ok) {
                          _pagingController.refresh();
                          messenger.showSnackBar(
                            const SnackBar(
                              content: Text("Vehicle deleted successfully!"),
                              backgroundColor: Color(0xFFEF4D56),
                            ),
                          );
                        } else {
                          messenger.showSnackBar(
                            const SnackBar(
                              content: Text("Failed to delete vehicle."),
                              backgroundColor: Color(0xFFEF4D56),
                            ),
                          );
                        }
                      } catch (e) {
                        if (!mounted) return;
                        messenger.showSnackBar(
                          SnackBar(
                            content: Text(
                              e.toString().replaceFirst('Exception: ', ''),
                            ),
                            backgroundColor: const Color(0xFFEF4D56),
                          ),
                        );
                      }
                    },
                    child: Text(
                      "Delete",
                      style: GoogleFonts.poppins(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _viewVehicleLogs(InventoryVehicle v) {
    final carId = (v.apiId?.trim().isNotEmpty == true)
        ? v.apiId!.trim()
        : v.id.replaceAll(RegExp(r'[^0-9]'), '');
    final auditFuture =
        context.read<InventoryViewModel>().fetchCarAuditLogs(carId);

    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: _isDarkMode ? const Color(0xFF1E293B) : Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
        ),
        clipBehavior: Clip.antiAlias,
        insetPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 24),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(ctx).size.height * 0.85,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Dark Navy Header (matching Audit History format)
              Container(
                color: const Color(0xFF0F172A),
                padding: const EdgeInsets.fromLTRB(16, 12, 8, 12),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        "Audit History",
                        style: GoogleFonts.poppins(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: Colors.white,
                        ),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(
                        Icons.close,
                        size: 20,
                        color: Color(0xFF2DD4BF),
                      ),
                      onPressed: () => Navigator.pop(ctx),
                      padding: EdgeInsets.zero,
                      constraints:
                          const BoxConstraints(minWidth: 34, minHeight: 34),
                    ),
                  ],
                ),
              ),
              // Live Audit Logs from GET /api/admin/cars/{id}/audit
              Flexible(
                child: FutureBuilder<List<Map<String, dynamic>>>(
                  future: auditFuture,
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Padding(
                        padding: EdgeInsets.symmetric(vertical: 36),
                        child: Center(
                          child: SizedBox(
                            width: 26,
                            height: 26,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.4,
                              color: Color(0xFF14B8A6),
                            ),
                          ),
                        ),
                      );
                    }
                    if (snapshot.hasError) {
                      return Padding(
                        padding: const EdgeInsets.all(24),
                        child: Center(
                          child: Text(
                            "Failed to load audit logs",
                            style: GoogleFonts.poppins(
                              fontSize: 12.5,
                              color: Colors.redAccent,
                            ),
                          ),
                        ),
                      );
                    }
                    final logs = snapshot.data ?? const [];
                    if (logs.isEmpty) {
                      return Padding(
                        padding: const EdgeInsets.all(24),
                        child: Center(
                          child: Text(
                            "No audit logs found",
                            style: GoogleFonts.poppins(
                              fontSize: 12.5,
                              color: _isDarkMode
                                  ? Colors.white60
                                  : const Color(0xFF64748B),
                            ),
                          ),
                        ),
                      );
                    }

                    final resolvedActor = _pickAuditActor(logs.first);
                    final topActor = resolvedActor.isNotEmpty
                        ? resolvedActor
                        : 'Find My Car';
                    final topIp = _pickAuditField(logs.first, const [
                      'ip_address',
                      'ip',
                      'client_ip',
                      'user_ip',
                    ]);
                    final initials = _auditInitials(topActor);

                    // Group logs by date label preserving API order
                    final grouped = <String, List<Map<String, dynamic>>>{};
                    for (final log in logs) {
                      final rawTs = _pickAuditRawTimestamp(log);
                      final dateLabel = _formatAuditDateLabel(rawTs);
                      final key = dateLabel.isNotEmpty ? dateLabel : 'Recent';
                      grouped.putIfAbsent(key, () => []).add(log);
                    }

                    return Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (topActor.isNotEmpty || topIp.isNotEmpty)
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 16, vertical: 10),
                            decoration: BoxDecoration(
                              color: _isDarkMode
                                  ? const Color(0xFF1E293B)
                                  : Colors.white,
                              border: Border(
                                bottom: BorderSide(
                                  color: _isDarkMode
                                      ? const Color(0xFF334155)
                                      : const Color(0xFFE2E8F0),
                                ),
                              ),
                            ),
                            child: Row(
                              children: [
                                if (topActor.isNotEmpty) ...[
                                  CircleAvatar(
                                    radius: 13,
                                    backgroundColor: const Color(0xFF0F766E),
                                    child: Text(
                                      initials,
                                      style: GoogleFonts.poppins(
                                        fontSize: 10.5,
                                        fontWeight: FontWeight.w700,
                                        color: Colors.white,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      topActor,
                                      style: GoogleFonts.poppins(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w700,
                                        color: _isDarkMode
                                            ? Colors.white
                                            : const Color(0xFF0F172A),
                                      ),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ] else
                                  const Spacer(),
                                if (topIp.isNotEmpty)
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 8, vertical: 3),
                                    decoration: BoxDecoration(
                                      color: _isDarkMode
                                          ? const Color(0xFF0F172A)
                                          : const Color(0xFFF1F5F9),
                                      borderRadius: BorderRadius.circular(6),
                                      border: Border.all(
                                        color: _isDarkMode
                                            ? const Color(0xFF334155)
                                            : const Color(0xFFE2E8F0),
                                      ),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(
                                          Icons.lan_outlined,
                                          size: 12,
                                          color: _isDarkMode
                                              ? Colors.white60
                                              : const Color(0xFF475569),
                                        ),
                                        const SizedBox(width: 4),
                                        Text(
                                          "IP: $topIp",
                                          style: GoogleFonts.poppins(
                                            fontSize: 11,
                                            fontWeight: FontWeight.w600,
                                            color: _isDarkMode
                                                ? Colors.white70
                                                : const Color(0xFF334155),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        Flexible(
                          child: Container(
                            color: _isDarkMode
                                ? const Color(0xFF0F172A)
                                : const Color(0xFFF8FAFC),
                            child: SingleChildScrollView(
                              padding:
                                  const EdgeInsets.fromLTRB(16, 14, 16, 16),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: grouped.entries.map((entry) {
                                  return _buildAuditDateGroup(
                                    dateLabel: entry.key,
                                    items: entry.value,
                                    topActor: topActor,
                                    topIp: topIp,
                                  );
                                }).toList(),
                              ),
                            ),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 10),
                          decoration: BoxDecoration(
                            color: _isDarkMode
                                ? const Color(0xFF1E293B)
                                : Colors.white,
                            border: Border(
                              top: BorderSide(
                                color: _isDarkMode
                                    ? const Color(0xFF334155)
                                    : const Color(0xFFE2E8F0),
                              ),
                            ),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              ElevatedButton(
                                onPressed: () => Navigator.pop(ctx),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: const Color(0xFFCCFBF1),
                                  foregroundColor: const Color(0xFF0F766E),
                                  elevation: 0,
                                  side: const BorderSide(
                                      color: Color(0xFF99F6E4)),
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 18, vertical: 8),
                                  minimumSize: const Size(0, 34),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                ),
                                child: Text(
                                  "Close",
                                  style: GoogleFonts.poppins(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAuditDateGroup({
    required String dateLabel,
    required List<Map<String, dynamic>> items,
    required String topActor,
    required String topIp,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ...items.asMap().entries.map((e) {
          final isLast = e.key == items.length - 1;
          return _buildAuditTimelineEntry(
            log: e.value,
            dateLabel: dateLabel,
            isLastInGroup: isLast,
            topActor: topActor,
            topIp: topIp,
          );
        }),
      ],
    );
  }

  Widget _buildAuditTimelineEntry({
    required Map<String, dynamic> log,
    required String dateLabel,
    required bool isLastInGroup,
    required String topActor,
    required String topIp,
  }) {
    final action = _pickAuditField(
      log,
      const ['action', 'event', 'title', 'type'],
      fallback: 'UPDATE',
    ).toUpperCase();
    final rawTs = _pickAuditRawTimestamp(log);
    final timeLabel = _formatAuditTimeLabel(rawTs);
    final actor = _pickAuditActor(log);
    final ip = _pickAuditField(
      log,
      const ['ip_address', 'ip', 'client_ip', 'user_ip'],
    );
    final isInsert = action == 'INSERT' || action == 'CREATE';
    final insertSummary = isInsert
        ? _pickAuditField(log, const [
            'changes_text',
            'summary',
            'description',
            'message',
            'details',
            'remarks',
          ])
        : '';
    final diffs = isInsert
        ? (insertSummary.isNotEmpty
            ? <Map<String, String>>[
                {'plain': insertSummary}
              ]
            : const <Map<String, String>>[])
        : _extractAuditDiffs(log);
    final emptyText = isInsert ? 'New Record Created' : 'Empty update payload';

    final accentColor =
        isInsert ? const Color(0xFF10B981) : const Color(0xFF2563EB);
    final headerText = dateLabel.isNotEmpty && timeLabel.isNotEmpty
        ? '$dateLabel • $timeLabel'
        : (timeLabel.isNotEmpty ? timeLabel : action);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: _isDarkMode ? const Color(0xFF1E293B) : Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color:
              _isDarkMode ? const Color(0xFF334155) : const Color(0xFFE2E8F0),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: Container(
          decoration: BoxDecoration(
            border: Border(
              left: BorderSide(color: accentColor, width: 3.5),
            ),
          ),
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      headerText,
                      style: GoogleFonts.poppins(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: _isDarkMode
                            ? Colors.white
                            : const Color(0xFF0F172A),
                      ),
                    ),
                  ),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 2.5),
                    decoration: BoxDecoration(
                      color: isInsert
                          ? (_isDarkMode
                              ? const Color(0xFF059669).withValues(alpha: 0.2)
                              : const Color(0xFFECFDF5))
                          : (_isDarkMode
                              ? const Color(0xFF0284C7).withValues(alpha: 0.2)
                              : const Color(0xFFEFF6FF)),
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(
                            color: isInsert
                                ? const Color(0xFFA7F3D0)
                                : const Color(0xFFBFDBFE),
                          ),
                        ),
                        child: Text(
                          action,
                          style: GoogleFonts.poppins(
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            color: isInsert
                                ? const Color(0xFF059669)
                                : const Color(0xFF0284C7),
                            letterSpacing: 0.3,
                          ),
                        ),
                      ),
                    ],
                  ),
                  if ((actor.isNotEmpty && actor != topActor) ||
                      (ip.isNotEmpty && ip != topIp))
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Text(
                        [
                          if (actor.isNotEmpty && actor != topActor) actor,
                          if (ip.isNotEmpty && ip != topIp) 'IP: $ip',
                        ].join(' • '),
                        style: GoogleFonts.poppins(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w600,
                          color: _isDarkMode
                              ? Colors.white70
                              : const Color(0xFF475569),
                        ),
                      ),
                    ),
                  const SizedBox(height: 6),
                  if (diffs.isEmpty)
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 11, vertical: 8),
                      decoration: BoxDecoration(
                        color: isInsert
                            ? (_isDarkMode
                                ? const Color(0xFF065F46).withValues(alpha: 0.2)
                                : const Color(0xFFECFDF5))
                            : (_isDarkMode
                                ? const Color(0xFF1E293B)
                                : Colors.white),
                        borderRadius: BorderRadius.circular(9),
                        border: Border.all(
                          color: isInsert
                              ? const Color(0xFFA7F3D0)
                              : (_isDarkMode
                                  ? const Color(0xFF334155)
                                  : const Color(0xFFE2E8F0)),
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            isInsert
                                ? Icons.add_circle_outline_rounded
                                : Icons.info_outline_rounded,
                            size: 14,
                            color: isInsert
                                ? const Color(0xFF059669)
                                : const Color(0xFF64748B),
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              emptyText,
                              style: GoogleFonts.poppins(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w600,
                                color: isInsert
                                    ? const Color(0xFF059669)
                                    : (_isDarkMode
                                        ? Colors.white70
                                        : const Color(0xFF475569)),
                              ),
                            ),
                          ),
                          const SizedBox(width: 24),
                        ],
                      ),
                    )
                  else
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 9),
                      decoration: BoxDecoration(
                        color: _isDarkMode
                            ? const Color(0xFF1E293B)
                            : Colors.white,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: _isDarkMode
                              ? const Color(0xFF334155)
                              : const Color(0xFFE2E8F0),
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black
                                .withValues(alpha: _isDarkMode ? 0.15 : 0.025),
                            blurRadius: 6,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: diffs.map((d) {
                          if (d['plain'] != null) {
                            return Padding(
                              padding:
                                  const EdgeInsets.symmetric(vertical: 1.5),
                              child: Text(
                                d['plain']!,
                                style: GoogleFonts.poppins(
                                  fontSize: 11.5,
                                  color: _isDarkMode
                                      ? Colors.white70
                                      : const Color(0xFF1E293B),
                                ),
                              ),
                            );
                          }
                          final field = d['field'] ?? '';
                          final oldVal = d['old'] ?? '';
                          final newVal = d['new'] ?? '';
                          return Padding(
                            padding: const EdgeInsets.symmetric(vertical: 1.5),
                            child: Text.rich(
                              TextSpan(
                                style: GoogleFonts.poppins(fontSize: 11.5),
                                children: [
                                  if (field.isNotEmpty)
                                    TextSpan(
                                      text: "$field: ",
                                      style: TextStyle(
                                        fontWeight: FontWeight.w600,
                                        color: _isDarkMode
                                            ? Colors.white
                                            : const Color(0xFF0F172A),
                                      ),
                                    ),
                                  TextSpan(
                                    text:
                                        oldVal.isNotEmpty ? oldVal : '(empty)',
                                    style: TextStyle(
                                      color: const Color(0xFFB91C1C),
                                      fontStyle: oldVal.isEmpty
                                          ? FontStyle.italic
                                          : FontStyle.normal,
                                    ),
                                  ),
                                  const TextSpan(
                                    text: " → ",
                                    style: TextStyle(
                                      color: Color(0xFF475569),
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  TextSpan(
                                    text:
                                        newVal.isNotEmpty ? newVal : '(empty)',
                                    style: TextStyle(
                                      color: const Color(0xFF0F766E),
                                      fontStyle: newVal.isEmpty
                                          ? FontStyle.italic
                                          : FontStyle.normal,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                    ),
            ],
          ),
        ),
      ),
    );
  }

  String _pickAuditField(
    Map<String, dynamic> log,
    List<String> keys, {
    String fallback = '',
  }) {
    for (final k in keys) {
      final v = log[k];
      if (v != null) {
        final s = v.toString().trim();
        if (s.isNotEmpty && s.toLowerCase() != 'null') return s;
      }
    }
    return fallback;
  }

  String _pickAuditRawTimestamp(Map<String, dynamic> log) =>
      _pickAuditField(log, const [
        'created_at',
        'logged_at',
        'performed_at',
        'changed_at',
        'action_at',
        'audit_date',
        'date_time',
        'datetime',
        'date',
        'timestamp',
        'updated_at',
      ]);

  String _auditInitials(String name) {
    final parts =
        name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) {
      return parts.first
          .substring(0, parts.first.length >= 2 ? 2 : 1)
          .toUpperCase();
    }
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  String _pickAuditActor(Map<String, dynamic> log) {
    final resolved = log['_resolved_actor']?.toString().trim() ?? '';
    if (resolved.isNotEmpty && resolved.toLowerCase() != 'null') {
      return resolved;
    }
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
                nested['dealership_name'] ??
                nested['display_name'] ??
                nested['title'] ??
                nested['label'] ??
                nested['username'] ??
                nested['email'] ??
                '')
            .toString()
            .trim();
        if (name.isNotEmpty &&
            name.toLowerCase() != 'null' &&
            !RegExp(r'^\d+$').hasMatch(name)) {
          return name;
        }
      }
    }
    for (final key in const [
      'by',
      'by_name',
      'by_label',
      'performed_by_name',
      'changed_by_name',
      'created_by_name',
      'updated_by_name',
      'user_name',
      'user_full_name',
      'user_display',
      'display_name',
      'actor_name',
      'actor_label',
      'admin_name',
      'administrator_name',
      'causer_name',
      'staff_name',
      'author',
      'author_name',
      'done_by',
      'action_by_name',
      'logged_by_name',
      'performed_by',
      'changed_by',
      'actor',
      'created_by',
      'updated_by',
    ]) {
      final raw = log[key];
      if (raw != null && raw is! Map && raw is! List) {
        final s = raw.toString().trim();
        if (s.isNotEmpty &&
            s.toLowerCase() != 'null' &&
            !RegExp(r'^\d+$').hasMatch(s)) {
          return s;
        }
      }
    }
    return '';
  }

  String _formatAuditDateLabel(String raw) {
    if (raw.isEmpty) return '';
    final dt = DateTime.tryParse(raw);
    if (dt == null) return raw;
    final local = dt.toLocal();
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
    return '${months[local.month - 1]} ${local.day}, ${local.year}';
  }

  String _formatAuditTimeLabel(String raw) {
    if (raw.isEmpty) return '';
    final dt = DateTime.tryParse(raw);
    if (dt == null) return '';
    final local = dt.toLocal();
    final hour12 = local.hour % 12 == 0 ? 12 : local.hour % 12;
    final amPm = local.hour >= 12 ? 'PM' : 'AM';
    final min = local.minute.toString().padLeft(2, '0');
    final sec = local.second.toString().padLeft(2, '0');
    return '$hour12:$min:$sec $amPm';
  }

  String _humanizeAuditKey(String key) {
    final words = key
        .replaceAll('_', ' ')
        .trim()
        .split(RegExp(r'\s+'))
        .where((w) => w.isNotEmpty);
    return words.map((w) {
      final lower = w.toLowerCase();
      if (lower == 'seo' || lower == 'rto' || lower == 'ip' || lower == 'id') {
        return lower.toUpperCase();
      }
      return '${lower[0].toUpperCase()}${lower.substring(1)}';
    }).join(' ');
  }

  dynamic _decodeAuditJson(dynamic raw) {
    if (raw is String) {
      final trimmed = raw.trim();
      if (trimmed.startsWith('{') || trimmed.startsWith('[')) {
        try {
          return jsonDecode(trimmed);
        } catch (_) {}
      }
    }
    return raw;
  }

  String _stringifyAuditValue(dynamic raw) {
    if (raw == null) return '';
    if (raw is List || raw is Map) {
      try {
        return jsonEncode(raw);
      } catch (_) {}
    }
    final s = raw.toString().trim();
    return s.toLowerCase() == 'null' ? '' : s;
  }

  void _addMapDiffs(
    List<Map<String, String>> result,
    Map<dynamic, dynamic> rawMap,
  ) {
    rawMap.forEach((k, v) {
      final label = _humanizeAuditKey(k.toString());
      final decodedVal = _decodeAuditJson(v);
      if (decodedVal is Map) {
        final hasDiffKeys = decodedVal.containsKey('old') ||
            decodedVal.containsKey('old_value') ||
            decodedVal.containsKey('from') ||
            decodedVal.containsKey('before') ||
            decodedVal.containsKey('previous') ||
            decodedVal.containsKey('new') ||
            decodedVal.containsKey('new_value') ||
            decodedVal.containsKey('to') ||
            decodedVal.containsKey('after') ||
            decodedVal.containsKey('current');
        if (hasDiffKeys) {
          final oldStr = _stringifyAuditValue(decodedVal['old'] ??
              decodedVal['old_value'] ??
              decodedVal['from'] ??
              decodedVal['before'] ??
              decodedVal['previous']);
          final newStr = _stringifyAuditValue(decodedVal['new'] ??
              decodedVal['new_value'] ??
              decodedVal['to'] ??
              decodedVal['after'] ??
              decodedVal['current']);
          result.add({
            'field': label,
            'old': oldStr.isEmpty ? '(empty)' : oldStr,
            'new': newStr,
          });
          return;
        }
      } else if (decodedVal is List &&
          decodedVal.length == 2 &&
          decodedVal[0] is! Map &&
          decodedVal[1] is! Map) {
        final oldStr = _stringifyAuditValue(decodedVal[0]);
        final newStr = _stringifyAuditValue(decodedVal[1]);
        result.add({
          'field': label,
          'old': oldStr.isEmpty ? '(empty)' : oldStr,
          'new': newStr,
        });
        return;
      }
      final valStr = _stringifyAuditValue(v);
      if (valStr.isNotEmpty) {
        result.add({'plain': '$label: $valStr'});
      }
    });
  }

  List<Map<String, String>> _extractAuditDiffs(Map<String, dynamic> log) {
    final result = <Map<String, String>>[];

    final rawChanges = _decodeAuditJson(log['changes'] ??
        log['diff'] ??
        log['diffs'] ??
        log['field_changes'] ??
        log['modified_fields'] ??
        log['audit_changes'] ??
        log['changed_fields'] ??
        log['payload']);

    if (rawChanges is List && rawChanges.isNotEmpty) {
      for (final item in rawChanges) {
        if (item is Map) {
          final m = Map<String, dynamic>.from(item);
          final rawField = m['field'] ??
              m['key'] ??
              m['column'] ??
              m['attribute'] ??
              m['name'] ??
              m['label'];
          final hasDiffKeys = m.containsKey('old') ||
              m.containsKey('old_value') ||
              m.containsKey('from') ||
              m.containsKey('before') ||
              m.containsKey('previous') ||
              m.containsKey('new') ||
              m.containsKey('new_value') ||
              m.containsKey('to') ||
              m.containsKey('after') ||
              m.containsKey('current');
          if (rawField != null && hasDiffKeys) {
            final fieldLabel = _humanizeAuditKey(rawField.toString());
            final oldStr = _stringifyAuditValue(m['old'] ??
                m['old_value'] ??
                m['from'] ??
                m['before'] ??
                m['previous']);
            final newStr = _stringifyAuditValue(m['new'] ??
                m['new_value'] ??
                m['to'] ??
                m['after'] ??
                m['current']);
            result.add({
              'field': fieldLabel,
              'old': oldStr.isEmpty ? '(empty)' : oldStr,
              'new': newStr,
            });
          } else {
            final plain = _pickAuditField(
                m, const ['text', 'summary', 'description', 'message', 'line']);
            if (plain.isNotEmpty) {
              result.add({'plain': plain});
            } else {
              _addMapDiffs(result, m);
            }
          }
        } else if (item != null) {
          final t = item.toString().trim();
          if (t.isNotEmpty) result.add({'plain': t});
        }
      }
      if (result.isNotEmpty) return result;
    }

    if (rawChanges is Map && rawChanges.isNotEmpty) {
      _addMapDiffs(result, rawChanges);
      if (result.isNotEmpty) return result;
    }

    if (rawChanges is String && rawChanges.trim().isNotEmpty) {
      for (final line in rawChanges.trim().split('\n')) {
        final t = line.trim();
        if (t.isEmpty) continue;
        final arrowIdx = t.contains('→') ? t.indexOf('→') : t.indexOf('->');
        if (arrowIdx != -1) {
          final arrowLen = t.contains('→') ? 1 : 2;
          final left = t.substring(0, arrowIdx).trim();
          final right = t.substring(arrowIdx + arrowLen).trim();
          final colonIdx = left.indexOf(':');
          if (colonIdx != -1) {
            result.add({
              'field': left.substring(0, colonIdx).trim(),
              'old': left.substring(colonIdx + 1).trim(),
              'new': right,
            });
            continue;
          }
        }
        result.add({'plain': t});
      }
      if (result.isNotEmpty) return result;
    }

    final props = _decodeAuditJson(log['properties']);
    final propsMap = props is Map ? props : null;
    final oldVals = _decodeAuditJson(log['old_values'] ??
        log['old_data'] ??
        log['old'] ??
        log['previous_values'] ??
        log['before'] ??
        propsMap?['old']);
    final newVals = _decodeAuditJson(log['new_values'] ??
        log['new_data'] ??
        log['new'] ??
        log['current_values'] ??
        log['after'] ??
        propsMap?['attributes'] ??
        propsMap?['new']);
    if (newVals is Map || oldVals is Map) {
      final oldMap = oldVals is Map ? oldVals : const {};
      final newMap = newVals is Map ? newVals : const {};
      final allKeys = <dynamic>{...oldMap.keys, ...newMap.keys};
      for (final k in allKeys) {
        final oldStr = _stringifyAuditValue(oldMap[k]);
        final newStr = _stringifyAuditValue(newMap[k]);
        if (oldStr != newStr) {
          result.add({
            'field': _humanizeAuditKey(k.toString()),
            'old': oldStr.isEmpty ? '(empty)' : oldStr,
            'new': newStr,
          });
        }
      }
      if (result.isNotEmpty) return result;
    }

    // Single-row audit diff format (field + old_value/new_value at top level)
    final topField = _pickAuditField(
        log, const ['field', 'column', 'attribute', 'changed_field']);
    if (topField.isNotEmpty &&
        (log.containsKey('old_value') ||
            log.containsKey('new_value') ||
            log.containsKey('old') ||
            log.containsKey('new'))) {
      final oldStr = _stringifyAuditValue(
          log['old_value'] ?? log['old'] ?? log['from'] ?? log['before']);
      final newStr = _stringifyAuditValue(
          log['new_value'] ?? log['new'] ?? log['to'] ?? log['after']);
      result.add({
        'field': _humanizeAuditKey(topField),
        'old': oldStr.isEmpty ? '(empty)' : oldStr,
        'new': newStr,
      });
      return result;
    }

    final direct = _pickAuditField(log, const [
      'changes_text',
      'summary',
      'description',
      'message',
      'details',
      'remarks',
    ]);
    if (direct.isNotEmpty) {
      result.add({'plain': direct});
    }
    return result;
  }
}
