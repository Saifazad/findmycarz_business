part of 'add_car_screen.dart';

extension _AddCarFeaturesMediaSeoPart on _AddCarScreenState {
  // ================= FEATURES CARD (IMAGE 1) =================
  Widget _buildFeaturesCard() {
    final search = _featuresSearchCtrl.text.trim().toLowerCase();
    final filtered =
        _featuresList.where((f) => f.toLowerCase().contains(search)).toList();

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
                _featuresExpanded = !_featuresExpanded;
              });
            },
            onLongPress: _showFeaturesPicker,
            borderRadius: BorderRadius.circular(10),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
              child: Row(
                children: [
                  const Icon(
                    Icons.format_list_bulleted_rounded,
                    color: Color(0xFF10B981),
                    size: 20,
                  ),
                  const SizedBox(width: 12),
                  Text(
                    "Features",
                    style: GoogleFonts.poppins(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: context.textPrimary,
                    ),
                  ),
                  if (!_featuresExpanded && _selectedFeatures.isNotEmpty) ...[
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(
                        color: const Color(0xFFDCFCE7),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        "${_selectedFeatures.length} selected",
                        style: GoogleFonts.poppins(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: const Color(0xFF16A34A),
                        ),
                      ),
                    ),
                  ],
                  const Spacer(),
                  Icon(
                    _featuresExpanded
                        ? Icons.keyboard_arrow_down_rounded
                        : Icons.keyboard_arrow_up_rounded,
                    size: 22,
                    color: context.textMuted,
                  ),
                ],
              ),
            ),
          ),

          if (_featuresExpanded) ...[
            Divider(height: 1, thickness: 1, color: context.borderColor),

            // Search Bar: Find features...
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 8),
              child: TextField(
                controller: _featuresSearchCtrl,
                onChanged: (_) => setState(() {}),
                style: GoogleFonts.poppins(
                  fontSize: 13,
                  color: context.textPrimary,
                ),
                decoration: InputDecoration(
                  hintText: "Find features...",
                  hintStyle: GoogleFonts.poppins(
                    fontSize: 12.5,
                    color: context.textMuted,
                  ),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  filled: true,
                  fillColor: context.inputBg,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide: BorderSide(color: context.borderColor),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide: BorderSide(color: context.borderColor),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide: BorderSide(color: context.accentBlue),
                  ),
                  isDense: true,
                ),
              ),
            ),

            // List of Features
            Container(
              constraints: const BoxConstraints(maxHeight: 280),
              child: filtered.isEmpty
                  ? Padding(
                      padding: const EdgeInsets.all(20),
                      child: Center(
                        child: Text(
                          "No features found",
                          style: GoogleFonts.poppins(
                            fontSize: 13,
                            color: context.textMuted,
                          ),
                        ),
                      ),
                    )
                  : ListView.separated(
                      shrinkWrap: true,
                      padding: EdgeInsets.zero,
                      itemCount: filtered.length,
                      separatorBuilder: (_, __) => Divider(
                        height: 1,
                        thickness: 1,
                        color: context.borderColor,
                      ),
                      itemBuilder: (ctx, i) {
                        final feature = filtered[i];
                        final isSelected = _selectedFeatures.contains(feature);
                        return _buildFeatureRowItem(feature, isSelected);
                      },
                    ),
            ),

            Divider(height: 1, thickness: 1, color: context.borderColor),

            // Footer Button: + Add Entry
            InkWell(
              onTap: () {
                setState(() {
                  _isAddingFeature = !_isAddingFeature;
                });
              },
              borderRadius: _isAddingFeature
                  ? BorderRadius.zero
                  : const BorderRadius.vertical(bottom: Radius.circular(10)),
              child: Container(
                width: double.infinity,
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
                decoration: BoxDecoration(
                  color: context.surfaceBg,
                  borderRadius: _isAddingFeature
                      ? BorderRadius.zero
                      : const BorderRadius.vertical(
                          bottom: Radius.circular(10)),
                ),
                child: Text(
                  "+ Add Entry",
                  style: GoogleFonts.poppins(
                    fontSize: 13.5,
                    fontWeight: FontWeight.bold,
                    color: const Color(0xFF059669),
                  ),
                ),
              ),
            ),

            // Inline Add Feature Form (Image 2)
            if (_isAddingFeature) ...[
              Divider(height: 1, thickness: 1, color: context.borderColor),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          "Add Feature ",
                          style: GoogleFonts.poppins(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: context.textPrimary,
                          ),
                        ),
                        Text(
                          "Feature Name",
                          style: GoogleFonts.poppins(
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                            color: context.accentBlue,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),

                    // Feature Name input field (height 44px)
                    Container(
                      decoration: BoxDecoration(
                        color: context.inputBg,
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(color: context.borderColor),
                      ),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 11),
                            decoration: BoxDecoration(
                              color: context.surfaceBg,
                              borderRadius: const BorderRadius.horizontal(
                                  left: Radius.circular(5)),
                              border: Border(
                                right: BorderSide(color: context.borderColor),
                              ),
                            ),
                            child: Icon(
                              Icons.drive_file_rename_outline_rounded,
                              size: 18,
                              color: context.textMuted,
                            ),
                          ),
                          Expanded(
                            child: TextField(
                              controller: _newFeatureNameCtrl,
                              autofocus: true,
                              style: GoogleFonts.poppins(
                                fontSize: 13.5,
                                color: context.textPrimary,
                              ),
                              decoration: InputDecoration(
                                hintText: "Name",
                                hintStyle: GoogleFonts.poppins(
                                  fontSize: 13,
                                  color: context.textMuted,
                                ),
                                contentPadding: const EdgeInsets.symmetric(
                                    horizontal: 12, vertical: 10),
                                border: InputBorder.none,
                                isDense: true,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),

                    // Save and Cancel buttons
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        ElevatedButton(
                          onPressed: _saveNewFeature,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF14B8A6),
                            foregroundColor: Colors.white,
                            elevation: 0,
                            padding: const EdgeInsets.symmetric(
                                horizontal: 18, vertical: 8),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(6),
                            ),
                          ),
                          child: Text(
                            "Save",
                            style: GoogleFonts.poppins(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        ElevatedButton(
                          onPressed: () {
                            setState(() {
                              _isAddingFeature = false;
                              _newFeatureNameCtrl.clear();
                            });
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF818CF8),
                            foregroundColor: Colors.white,
                            elevation: 0,
                            padding: const EdgeInsets.symmetric(
                                horizontal: 16, vertical: 8),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(6),
                            ),
                          ),
                          child: Text(
                            "Cancel",
                            style: GoogleFonts.poppins(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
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

  Future<void> _saveNewFeature() async {
    final val = _newFeatureNameCtrl.text.trim();
    if (val.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Please enter Feature Name."),
          backgroundColor: Color(0xFFDC2626),
        ),
      );
      return;
    }

    final messenger = ScaffoldMessenger.of(context);
    final vm = context.read<InventoryViewModel>();
    try {
      final ok = await vm.createMasterFeature(name: val);
      if (!mounted) return;
      if (ok) {
        setState(() {
          if (!_featuresList.contains(val)) {
            _featuresList.insert(0, val);
          }
          if (!_selectedFeatures.contains(val)) {
            _selectedFeatures.add(val);
          }
          _isAddingFeature = false;
          _newFeatureNameCtrl.clear();
        });
        await _loadMasterFeatures();
        if (!mounted) return;
        messenger.showSnackBar(
          SnackBar(
            content: Text("Feature '$val' added successfully!"),
            backgroundColor: const Color(0xFF059669),
            behavior: SnackBarBehavior.floating,
          ),
        );
      } else {
        messenger.showSnackBar(
          const SnackBar(
            content: Text("Failed to add feature."),
            backgroundColor: Color(0xFFDC2626),
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;
      messenger.showSnackBar(
        SnackBar(
          content: Text(e.toString().replaceFirst('Exception: ', '')),
          backgroundColor: const Color(0xFFDC2626),
        ),
      );
    }
  }

  Widget _buildFeatureRowItem(
    String feature,
    bool isSelected, {
    VoidCallback? onTapOverride,
    VoidCallback? onStateChange,
  }) {
    final isHidden = _hiddenFeatures.contains(feature);
    return InkWell(
      onTap: onTapOverride ??
          () {
            setState(() {
              if (isSelected) {
                _selectedFeatures.remove(feature);
              } else {
                _selectedFeatures.add(feature);
              }
            });
            onStateChange?.call();
          },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        child: Row(
          children: [
            // Checkbox (Square matching Image 1)
            Container(
              width: 18,
              height: 18,
              decoration: BoxDecoration(
                color: isSelected ? const Color(0xFF10B981) : context.cardBg,
                borderRadius: BorderRadius.circular(4),
                border: Border.all(
                  color: isSelected
                      ? const Color(0xFF10B981)
                      : context.borderColor,
                  width: 1.5,
                ),
              ),
              child: isSelected
                  ? const Center(
                      child: Icon(
                        Icons.check_rounded,
                        size: 13,
                        color: Colors.white,
                      ),
                    )
                  : null,
            ),
            const SizedBox(width: 12),

            // Feature Name
            Expanded(
              child: Text(
                feature,
                style: GoogleFonts.poppins(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w500,
                  color: isHidden ? context.textMuted : context.textPrimary,
                  decoration: isHidden ? TextDecoration.lineThrough : null,
                  decorationColor: context.textMuted,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),

            // Action 1: Eye (Toggle Hide & Select checkbox)
            InkWell(
              onTap: () {
                setState(() {
                  // Toggle hide
                  if (_hiddenFeatures.contains(feature)) {
                    _hiddenFeatures.remove(feature);
                  } else {
                    _hiddenFeatures.add(feature);
                  }
                  // Auto-select checkbox
                  if (!_selectedFeatures.contains(feature)) {
                    _selectedFeatures.add(feature);
                  }
                });
                onStateChange?.call();
              },
              borderRadius: BorderRadius.circular(4),
              child: Padding(
                padding: const EdgeInsets.all(5),
                child: Icon(
                  isHidden
                      ? Icons.visibility_off_outlined
                      : Icons.visibility_outlined,
                  size: 19,
                  color: isHidden
                      ? const Color(0xFF94A3B8)
                      : const Color(0xFF14B8A6),
                ),
              ),
            ),
            const SizedBox(width: 4),

            // Action 2: Edit (Select checkbox & open edit dialog)
            InkWell(
              onTap: () {
                setState(() {
                  if (!_selectedFeatures.contains(feature)) {
                    _selectedFeatures.add(feature);
                  }
                });
                onStateChange?.call();
                _editFeatureCustomDialog(feature, onUpdated: onStateChange);
              },
              borderRadius: BorderRadius.circular(4),
              child: const Padding(
                padding: EdgeInsets.all(5),
                child: Icon(
                  Icons.edit_outlined,
                  size: 18,
                  color: Color(0xFF94A3B8),
                ),
              ),
            ),
            const SizedBox(width: 4),

            // Action 3: Delete
            InkWell(
              onTap: () =>
                  _deleteFeatureDialogDirect(feature, onDeleted: onStateChange),
              borderRadius: BorderRadius.circular(4),
              child: const Padding(
                padding: EdgeInsets.all(5),
                child: Icon(
                  Icons.delete_outline_rounded,
                  size: 19,
                  color: Color(0xFF94A3B8),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Edit Feature Dialog (Image 3)
  void _editFeatureCustomDialog(String feature, {VoidCallback? onUpdated}) {
    final editCtrl = TextEditingController(text: feature);

    showDialog(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setDState) {
            return Dialog(
              backgroundColor: ctx.cardBg,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
              insetPadding: const EdgeInsets.symmetric(horizontal: 20),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          "Edit Feature ",
                          style: GoogleFonts.poppins(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: ctx.textPrimary,
                          ),
                        ),
                        Text(
                          "Feature Name",
                          style: GoogleFonts.poppins(
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                            color: ctx.accentBlue,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),

                    // Feature Name input
                    Container(
                      decoration: BoxDecoration(
                        color: ctx.inputBg,
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(color: ctx.borderColor),
                      ),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 11),
                            decoration: BoxDecoration(
                              color: ctx.surfaceBg,
                              borderRadius: const BorderRadius.horizontal(
                                  left: Radius.circular(5)),
                              border: Border(
                                right: BorderSide(color: ctx.borderColor),
                              ),
                            ),
                            child: Icon(
                              Icons.drive_file_rename_outline_rounded,
                              size: 18,
                              color: ctx.textMuted,
                            ),
                          ),
                          Expanded(
                            child: TextField(
                              controller: editCtrl,
                              autofocus: true,
                              style: GoogleFonts.poppins(
                                fontSize: 13.5,
                                color: ctx.textPrimary,
                              ),
                              decoration: InputDecoration(
                                hintText: "Name",
                                hintStyle: GoogleFonts.poppins(
                                  fontSize: 13,
                                  color: ctx.textMuted,
                                ),
                                contentPadding: const EdgeInsets.symmetric(
                                    horizontal: 12, vertical: 10),
                                border: InputBorder.none,
                                isDense: true,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),

                    // Save and Cancel buttons
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        ElevatedButton(
                          onPressed: () async {
                            final val = editCtrl.text.trim();
                            final messenger = ScaffoldMessenger.of(context);
                            final vm = context.read<InventoryViewModel>();
                            if (val.isEmpty) {
                              messenger.showSnackBar(
                                const SnackBar(
                                  content: Text("Please enter Feature Name."),
                                  backgroundColor: Color(0xFFDC2626),
                                ),
                              );
                              return;
                            }
                            final id =
                                _featureIdsByName[feature.toLowerCase()] ?? '';
                            if (id.isEmpty) {
                              Navigator.pop(ctx);
                              messenger.showSnackBar(
                                const SnackBar(
                                  content: Text("Feature ID not found."),
                                  backgroundColor: Color(0xFFDC2626),
                                ),
                              );
                              return;
                            }
                            Navigator.pop(ctx);
                            try {
                              final ok = await vm.updateMasterFeature(
                                id: id,
                                name: val,
                              );
                              if (!mounted) return;
                              if (ok) {
                                setState(() {
                                  final idx = _featuresList.indexOf(feature);
                                  if (idx != -1) {
                                    _featuresList[idx] = val;
                                  }
                                  if (_selectedFeatures.contains(feature)) {
                                    _selectedFeatures.remove(feature);
                                    _selectedFeatures.add(val);
                                  }
                                  if (_hiddenFeatures.contains(feature)) {
                                    _hiddenFeatures.remove(feature);
                                    _hiddenFeatures.add(val);
                                  }
                                  _featureIdsByName
                                      .remove(feature.toLowerCase());
                                  _featureIdsByName[val.toLowerCase()] = id;
                                });
                                await _loadMasterFeatures();
                                onUpdated?.call();
                                messenger.showSnackBar(
                                  SnackBar(
                                    content: Text("Feature updated to '$val'!"),
                                    backgroundColor: const Color(0xFF008844),
                                  ),
                                );
                              } else {
                                messenger.showSnackBar(
                                  const SnackBar(
                                    content: Text("Failed to update feature."),
                                    backgroundColor: Color(0xFFDC2626),
                                  ),
                                );
                              }
                            } catch (e) {
                              if (!mounted) return;
                              messenger.showSnackBar(
                                SnackBar(
                                  content: Text(e
                                      .toString()
                                      .replaceFirst('Exception: ', '')),
                                  backgroundColor: const Color(0xFFDC2626),
                                ),
                              );
                            }
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF14B8A6),
                            foregroundColor: Colors.white,
                            elevation: 0,
                            padding: const EdgeInsets.symmetric(
                                horizontal: 18, vertical: 8),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(6),
                            ),
                          ),
                          child: Text(
                            "Save",
                            style: GoogleFonts.poppins(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        ElevatedButton(
                          onPressed: () => Navigator.pop(ctx),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF818CF8),
                            foregroundColor: Colors.white,
                            elevation: 0,
                            padding: const EdgeInsets.symmetric(
                                horizontal: 16, vertical: 8),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(6),
                            ),
                          ),
                          child: Text(
                            "Cancel",
                            style: GoogleFonts.poppins(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  void _deleteFeatureDialogDirect(String feature, {VoidCallback? onDeleted}) {
    showDialog(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          backgroundColor: ctx.cardBg,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          title: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: const Color(0xFFDC2626).withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: const Icon(Icons.delete_outline_rounded,
                    color: Color(0xFFDC2626), size: 18),
              ),
              const SizedBox(width: 10),
              Text(
                "Delete Feature",
                style: GoogleFonts.poppins(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: ctx.textPrimary,
                ),
              ),
            ],
          ),
          content: Text(
            "Are you sure you want to remove \"$feature\"? This action cannot be undone.",
            style: GoogleFonts.poppins(
              fontSize: 13,
              color: ctx.textSecondary,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(
                "Cancel",
                style: GoogleFonts.poppins(color: ctx.textMuted),
              ),
            ),
            ElevatedButton(
              onPressed: () async {
                final messenger = ScaffoldMessenger.of(context);
                final vm = context.read<InventoryViewModel>();
                final id = _featureIdsByName[feature.toLowerCase()] ?? '';
                if (id.isEmpty) {
                  Navigator.pop(ctx);
                  messenger.showSnackBar(
                    const SnackBar(
                      content: Text("Feature ID not found."),
                      backgroundColor: Color(0xFFDC2626),
                    ),
                  );
                  return;
                }
                Navigator.pop(ctx);
                try {
                  final ok = await vm.deleteMasterFeature(id);
                  if (!mounted) return;
                  if (ok) {
                    setState(() {
                      _featuresList.remove(feature);
                      _selectedFeatures.remove(feature);
                      _hiddenFeatures.remove(feature);
                    });
                    await _loadMasterFeatures();
                    onDeleted?.call();
                    messenger.showSnackBar(
                      SnackBar(
                        content:
                            Text("Feature '$feature' deleted successfully!"),
                        backgroundColor: const Color(0xFFDC2626),
                      ),
                    );
                  } else {
                    messenger.showSnackBar(
                      const SnackBar(
                        content: Text("Failed to delete feature."),
                        backgroundColor: Color(0xFFDC2626),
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
                      backgroundColor: const Color(0xFFDC2626),
                    ),
                  );
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFDC2626),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              child: Text(
                "Delete",
                style: GoogleFonts.poppins(fontWeight: FontWeight.w600),
              ),
            ),
          ],
        );
      },
    );
  }

  void _showFeaturesPicker() {
    List<String> tempSelected = List.from(_selectedFeatures);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: context.cardBg,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (modalCtx, setModalState) {
            return Container(
              height: MediaQuery.of(context).size.height * 0.78,
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            "Select Vehicle Features",
                            style: GoogleFonts.poppins(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: modalCtx.textPrimary,
                            ),
                          ),
                          Text(
                            "${tempSelected.length} features selected",
                            style: GoogleFonts.poppins(
                              fontSize: 12,
                              color: modalCtx.textMuted,
                            ),
                          ),
                        ],
                      ),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          OutlinedButton.icon(
                            onPressed: () => _addNewFeatureDialog(
                              modalCtx,
                              setModalState,
                              tempSelected,
                            ),
                            icon: const Icon(Icons.add, size: 14),
                            label: Text(
                              "Add",
                              style: GoogleFonts.poppins(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: modalCtx.accentBlue,
                              side: BorderSide(color: modalCtx.borderColor),
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 10, vertical: 6),
                              shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(8)),
                            ),
                          ),
                          const SizedBox(width: 8),
                          ElevatedButton(
                            onPressed: () {
                              setState(() {
                                _selectedFeatures = List.from(tempSelected);
                              });
                              Navigator.pop(ctx);
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF003366),
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 18, vertical: 8),
                              shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(8)),
                            ),
                            child: Text(
                              "Done",
                              style: GoogleFonts.poppins(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  const Divider(height: 1),
                  Expanded(
                    child: ListView.separated(
                      itemCount: _featuresList.length,
                      separatorBuilder: (_, __) => const Divider(height: 1),
                      itemBuilder: (ctx, i) {
                        final feature = _featuresList[i];
                        final isChecked = tempSelected.contains(feature);
                        return InkWell(
                          onTap: () {
                            setModalState(() {
                              if (isChecked) {
                                tempSelected.remove(feature);
                              } else {
                                tempSelected.add(feature);
                              }
                            });
                          },
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 4, vertical: 10),
                            child: Row(
                              children: [
                                SizedBox(
                                  width: 24,
                                  height: 24,
                                  child: Checkbox(
                                    value: isChecked,
                                    activeColor: const Color(0xFF003366),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                    side: const BorderSide(
                                      color: Color(0xFF94A3B8),
                                      width: 1.5,
                                    ),
                                    onChanged: (val) {
                                      setModalState(() {
                                        if (val == true) {
                                          tempSelected.add(feature);
                                        } else {
                                          tempSelected.remove(feature);
                                        }
                                      });
                                    },
                                  ),
                                ),
                                const SizedBox(width: 14),
                                Expanded(
                                  child: Text(
                                    feature,
                                    style: GoogleFonts.poppins(
                                      fontSize: 13,
                                      fontWeight: isChecked
                                          ? FontWeight.w600
                                          : FontWeight.normal,
                                      color: _hiddenFeatures.contains(feature)
                                          ? modalCtx.textMuted
                                          : modalCtx.textPrimary,
                                      decoration:
                                          _hiddenFeatures.contains(feature)
                                              ? TextDecoration.lineThrough
                                              : null,
                                      decorationColor: modalCtx.textMuted,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),

                                // Action Buttons: Eye, Edit, Delete
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    // 1. Eye (Toggle Hide & Select)
                                    InkWell(
                                      onTap: () {
                                        setState(() {
                                          if (_hiddenFeatures
                                              .contains(feature)) {
                                            _hiddenFeatures.remove(feature);
                                          } else {
                                            _hiddenFeatures.add(feature);
                                          }
                                          if (!_selectedFeatures
                                              .contains(feature)) {
                                            _selectedFeatures.add(feature);
                                          }
                                        });
                                        setModalState(() {
                                          if (!tempSelected.contains(feature)) {
                                            tempSelected.add(feature);
                                          }
                                        });
                                      },
                                      borderRadius: BorderRadius.circular(6),
                                      child: Container(
                                        padding: const EdgeInsets.all(6),
                                        decoration: BoxDecoration(
                                          color: const Color(0xFFF0FDFA),
                                          borderRadius:
                                              BorderRadius.circular(6),
                                        ),
                                        child: Icon(
                                          _hiddenFeatures.contains(feature)
                                              ? Icons.visibility_off_outlined
                                              : Icons.visibility_outlined,
                                          size: 16,
                                          color:
                                              _hiddenFeatures.contains(feature)
                                                  ? const Color(0xFF94A3B8)
                                                  : const Color(0xFF14B8A6),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 6),

                                    // 2. Edit
                                    InkWell(
                                      onTap: () {
                                        setState(() {
                                          if (!_selectedFeatures
                                              .contains(feature)) {
                                            _selectedFeatures.add(feature);
                                          }
                                        });
                                        setModalState(() {
                                          if (!tempSelected.contains(feature)) {
                                            tempSelected.add(feature);
                                          }
                                        });
                                        _editFeatureCustomDialog(
                                          feature,
                                          onUpdated: () => setModalState(() {}),
                                        );
                                      },
                                      borderRadius: BorderRadius.circular(6),
                                      child: Container(
                                        padding: const EdgeInsets.all(6),
                                        decoration: BoxDecoration(
                                          color: const Color(0xFFF8FAFC),
                                          borderRadius:
                                              BorderRadius.circular(6),
                                        ),
                                        child: const Icon(
                                          Icons.edit_outlined,
                                          size: 16,
                                          color: Color(0xFF94A3B8),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 6),

                                    // 3. Delete
                                    InkWell(
                                      onTap: () => _deleteFeatureDialogDirect(
                                        feature,
                                        onDeleted: () {
                                          setModalState(() {
                                            tempSelected.remove(feature);
                                          });
                                        },
                                      ),
                                      borderRadius: BorderRadius.circular(6),
                                      child: Container(
                                        padding: const EdgeInsets.all(6),
                                        decoration: BoxDecoration(
                                          color: const Color(0xFFFEF2F2),
                                          borderRadius:
                                              BorderRadius.circular(6),
                                        ),
                                        child: const Icon(
                                          Icons.delete_outline,
                                          size: 16,
                                          color: Color(0xFF94A3B8),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  void _addNewFeatureDialog(
    BuildContext modalCtx,
    StateSetter setModalState,
    List<String> tempSelected,
  ) {
    final newCtrl = TextEditingController();
    showDialog(
      context: context,
      builder: (dialogCtx) {
        return AlertDialog(
          backgroundColor: dialogCtx.cardBg,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          title: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: dialogCtx.accentBlue.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(Icons.add_circle_outline,
                    color: dialogCtx.accentBlue, size: 20),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  "Add New Feature",
                  style: GoogleFonts.poppins(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: dialogCtx.textPrimary,
                  ),
                ),
              ),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                "Feature Name",
                style: GoogleFonts.poppins(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: dialogCtx.textMuted,
                ),
              ),
              const SizedBox(height: 6),
              TextField(
                controller: newCtrl,
                autofocus: true,
                style: GoogleFonts.poppins(
                  fontSize: 13,
                  color: dialogCtx.textPrimary,
                ),
                decoration: InputDecoration(
                  hintText: "e.g. Panoramic Sunroof",
                  hintStyle: GoogleFonts.poppins(
                    fontSize: 12,
                    color: dialogCtx.textMuted,
                  ),
                  filled: true,
                  fillColor: dialogCtx.inputBg,
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide: BorderSide(color: dialogCtx.borderColor),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide: BorderSide(color: dialogCtx.borderColor),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide:
                        BorderSide(color: dialogCtx.accentBlue, width: 1.5),
                  ),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogCtx),
              child: Text(
                "Cancel",
                style: GoogleFonts.poppins(color: dialogCtx.textMuted),
              ),
            ),
            ElevatedButton(
              onPressed: () async {
                final name = newCtrl.text.trim();
                if (name.isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text("Please enter Feature Name."),
                      backgroundColor: Color(0xFFDC2626),
                    ),
                  );
                  return;
                }
                final messenger = ScaffoldMessenger.of(context);
                final vm = context.read<InventoryViewModel>();
                try {
                  final ok = await vm.createMasterFeature(name: name);
                  if (!mounted) return;
                  if (ok) {
                    if (dialogCtx.mounted) Navigator.pop(dialogCtx);
                    if (!_featuresList.contains(name)) {
                      setState(() {
                        _featuresList.insert(0, name);
                      });
                    }
                    setModalState(() {
                      if (!tempSelected.contains(name)) {
                        tempSelected.add(name);
                      }
                    });
                    await _loadMasterFeatures();
                    messenger.showSnackBar(
                      SnackBar(
                        content: Text("Feature '$name' added successfully!"),
                        backgroundColor: const Color(0xFF059669),
                      ),
                    );
                  } else {
                    messenger.showSnackBar(
                      const SnackBar(
                        content: Text("Failed to add feature."),
                        backgroundColor: Color(0xFFDC2626),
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
                      backgroundColor: const Color(0xFFDC2626),
                    ),
                  );
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF003366),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              child: Text("Add",
                  style: GoogleFonts.poppins(fontWeight: FontWeight.w600)),
            ),
          ],
        );
      },
    );
  }

  // ================= 3. IMAGE GALLERY CARD =================
  Widget _buildImageGalleryCard() {
    final hasPhotoError =
        _validatedSteps.contains(5) && _uploadedImages.isEmpty;

    return Container(
      decoration: BoxDecoration(
        color: context.cardBg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: hasPhotoError ? const Color(0xFFDC2626) : context.borderColor,
          width: hasPhotoError ? 1.5 : 1.0,
        ),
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
          // Header with Drag & sort toggle and 0/20 badge
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _buildLabel("Image gallery *"),
              Row(
                children: [
                  Switch(
                    value: _dragAndSortEnabled,
                    activeThumbColor: context.accentBlue,
                    onChanged: (val) {
                      setState(() => _dragAndSortEnabled = val);
                    },
                  ),
                  const SizedBox(width: 4),
                  Text(
                    "Drag & sort",
                    style: GoogleFonts.poppins(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: context.textSecondary,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: const Color(0xFF10B981),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      "${_uploadedImages.length}/20",
                      style: GoogleFonts.poppins(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 14),

          // Upload Box (Dashed / Bordered Area)
          InkWell(
            onTap: _pickGalleryImages,
            borderRadius: BorderRadius.circular(10),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 16),
              decoration: BoxDecoration(
                color: context.inputBg,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: context.borderColor,
                  style: BorderStyle.solid,
                ),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: context.isDark
                          ? const Color(0xFF0284C7).withValues(alpha: 0.2)
                          : const Color(0xFFE0F2FE),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.cloud_upload_outlined,
                      size: 28,
                      color: context.isDark
                          ? const Color(0xFF38BDF8)
                          : const Color(0xFF0284C7),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    "Drag & drop or click to upload",
                    style: GoogleFonts.poppins(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: context.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    "JPG, PNG or WebP Â· up to 20 photos",
                    style: GoogleFonts.poppins(
                      fontSize: 11,
                      color: context.textMuted,
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Display uploaded image thumbnails if any
          if (_uploadedImages.isNotEmpty) ...[
            const SizedBox(height: 14),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: List.generate(_uploadedImages.length, (idx) {
                final path = _uploadedImages[idx];
                const fallbackIcon =
                    Icon(Icons.image, color: Color(0xFF64748B), size: 28);
                return SizedBox(
                  width: 78,
                  height: 78,
                  child: Stack(
                    children: [
                      Positioned(
                        left: 0,
                        bottom: 0,
                        child: GestureDetector(
                          onTap: () => showCarImagePreviewDialog(
                            context,
                            _uploadedImages,
                            initialIndex: idx,
                          ),
                          child: Container(
                            width: 70,
                            height: 70,
                            decoration: BoxDecoration(
                              color: const Color(0xFFE2E8F0),
                              borderRadius: BorderRadius.circular(8),
                              border:
                                  Border.all(color: const Color(0xFFCBD5E1)),
                            ),
                            alignment: Alignment.center,
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(7),
                              child: path.startsWith('http')
                                  ? Image.network(
                                      path,
                                      width: 70,
                                      height: 70,
                                      fit: BoxFit.cover,
                                      errorBuilder: (_, __, ___) =>
                                          fallbackIcon,
                                    )
                                  : path.startsWith('assets/')
                                      ? Image.asset(
                                          path,
                                          width: 70,
                                          height: 70,
                                          fit: BoxFit.cover,
                                          errorBuilder: (_, __, ___) =>
                                              fallbackIcon,
                                        )
                                      : Image.file(
                                          File(path),
                                          width: 70,
                                          height: 70,
                                          fit: BoxFit.cover,
                                          errorBuilder: (_, __, ___) =>
                                              fallbackIcon,
                                        ),
                            ),
                          ),
                        ),
                      ),
                      Positioned(
                        top: 0,
                        right: 0,
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () {
                            setState(() {
                              _removeUploadedImageAt(idx);
                            });
                          },
                          child: Container(
                            width: 22,
                            height: 22,
                            decoration: const BoxDecoration(
                              color: Colors.red,
                              shape: BoxShape.circle,
                            ),
                            alignment: Alignment.center,
                            child: const Icon(Icons.close,
                                color: Colors.white, size: 13),
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              }),
            ),
          ],
        ],
      ),
    );
  }

  // ================= 3. SEO & METADATA CARD =================
  Widget _buildSeoMetadataCard() {
    return Container(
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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InkWell(
            onTap: () {
              setState(() {
                _seoMetadataExpanded = !_seoMetadataExpanded;
              });
            },
            borderRadius: BorderRadius.circular(12),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    "SEO & metadata",
                    style: GoogleFonts.poppins(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: context.textPrimary,
                    ),
                  ),
                  Icon(
                    _seoMetadataExpanded
                        ? Icons.keyboard_arrow_up_rounded
                        : Icons.keyboard_arrow_down_rounded,
                    color: context.textMuted,
                  ),
                ],
              ),
            ),
          ),
          if (_seoMetadataExpanded) ...[
            Divider(height: 1, thickness: 1, color: context.borderColor),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // 1. SEO meta title (Image 2)
                  _buildLabel("SEO meta title"),
                  const SizedBox(height: 6),
                  _buildTextField(
                    controller: _metaTitleCtrl,
                    hintText: "Enter SEO-friendly page title",
                  ),
                  const SizedBox(height: 14),

                  // 2. Permanent URL slug (Image 2)
                  _buildLabel("Permanent URL slug"),
                  const SizedBox(height: 6),
                  _buildTextField(
                    controller: _permanentUrlSlugCtrl,
                    hintText: "caruid979",
                  ),
                  const SizedBox(height: 14),

                  // 3. Keywords (Image 2)
                  _buildLabel("Keywords"),
                  const SizedBox(height: 6),
                  _buildTextField(
                    controller: _metaKeywordsCtrl,
                    hintText: "Type and press Enter...",
                  ),
                  const SizedBox(height: 14),

                  // 4. Meta description (Image 2)
                  _buildLabel("Meta description"),
                  const SizedBox(height: 6),
                  TextFormField(
                    controller: _metaDescriptionCtrl,
                    maxLines: 4,
                    style: GoogleFonts.poppins(
                      fontSize: 13,
                      color: context.textPrimary,
                    ),
                    decoration: InputDecoration(
                      hintText: "Enter meta description",
                      hintStyle: GoogleFonts.poppins(
                        fontSize: 12.5,
                        color: context.textMuted,
                      ),
                      filled: true,
                      fillColor: context.inputBg,
                      contentPadding: const EdgeInsets.all(12),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: BorderSide(color: context.borderColor),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: BorderSide(color: context.borderColor),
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
        ],
      ),
    );
  }

  // ================= HELPER UI BUILDERS =================
  Widget _buildResponsiveRow({required List<Widget> children}) {
    return LayoutBuilder(
      builder: (ctx, constraints) {
        if (constraints.maxWidth > 580) {
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: children
                .map((child) => Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        child: child,
                      ),
                    ))
                .toList(),
          );
        } else {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: children
                .map((child) => Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: child,
                    ))
                .toList(),
          );
        }
      },
    );
  }

  Widget _buildFlexibleField({
    required String label,
    required Widget child,
    Color? labelColor,
    int flex = 1,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildLabel(label, color: labelColor),
        const SizedBox(height: 6),
        child,
      ],
    );
  }

  Widget _buildLabel(String text, {Color? color}) {
    final isRequired = text.contains("*");
    final cleanText = text.replaceAll("*", "").trim();

    return RichText(
      text: TextSpan(
        children: [
          TextSpan(
            text: cleanText,
            style: GoogleFonts.poppins(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: color ?? context.textSecondary,
            ),
          ),
          if (isRequired)
            TextSpan(
              text: " *",
              style: GoogleFonts.poppins(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: Colors.red,
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String hintText,
    String? suffixText,
    TextInputType keyboardType = TextInputType.text,
    TextCapitalization textCapitalization = TextCapitalization.none,
    bool hasError = false,
    bool readOnly = false,
    List<TextInputFormatter>? inputFormatters,
    ValueChanged<String>? onChanged,
  }) {
    final borderColor =
        hasError ? const Color(0xFFDC2626) : context.borderColor;
    final borderWidth = hasError ? 1.5 : 1.0;

    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      textCapitalization: textCapitalization,
      readOnly: readOnly,
      inputFormatters: inputFormatters,
      onChanged: onChanged,
      style: GoogleFonts.poppins(
        fontSize: 13,
        color: context.textPrimary,
      ),
      decoration: InputDecoration(
        hintText: hintText,
        hintStyle: GoogleFonts.poppins(
          fontSize: 12,
          color: context.textMuted,
        ),
        suffixText: suffixText,
        suffixStyle: GoogleFonts.poppins(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: context.textMuted,
        ),
        filled: true,
        fillColor: context.inputBg,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: borderColor, width: borderWidth),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: borderColor, width: borderWidth),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(
            color: hasError ? const Color(0xFFDC2626) : context.accentBlue,
            width: 1.5,
          ),
        ),
      ),
    );
  }

  Widget _buildDateField({
    required TextEditingController controller,
    required String hintText,
  }) {
    return TextFormField(
      controller: controller,
      readOnly: true,
      onTap: () => _pickDate(controller),
      style: GoogleFonts.poppins(
        fontSize: 13,
        color: context.textPrimary,
      ),
      decoration: InputDecoration(
        hintText: hintText,
        hintStyle: GoogleFonts.poppins(
          fontSize: 12,
          color: context.textMuted,
        ),
        suffixIcon: Icon(
          Icons.calendar_today_outlined,
          size: 16,
          color: context.textMuted,
        ),
        filled: true,
        fillColor: context.inputBg,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: context.borderColor),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: context.borderColor),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: context.accentBlue, width: 1.5),
        ),
      ),
    );
  }

  Widget _buildDropdown({
    required String value,
    required List<String> items,
    required ValueChanged<String?> onChanged,
    bool hasError = false,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: context.inputBg,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: hasError ? const Color(0xFFDC2626) : context.borderColor,
          width: hasError ? 1.5 : 1.0,
        ),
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
              fontSize: 12.5,
              color: value.isEmpty || value.startsWith("Select")
                  ? context.textMuted
                  : context.textPrimary,
            ),
          ),
          isExpanded: true,
          borderRadius: BorderRadius.circular(12),
          elevation: 6,
          dropdownColor: context.cardBg,
          icon:
              Icon(Icons.keyboard_arrow_down_rounded, color: context.textMuted),
          style: GoogleFonts.poppins(
            fontSize: 12.5,
            color: context.textPrimary,
          ),
          selectedItemBuilder: (context) {
            return items.map((item) {
              return Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  item,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.poppins(
                    fontSize: 12.5,
                    color: item.startsWith("Select")
                        ? context.textMuted
                        : context.textPrimary,
                  ),
                ),
              );
            }).toList();
          },
          onChanged: onChanged,
          items: items.map((item) {
            final currentValue = items.contains(value) ? value : items.first;
            final isSelected = item == currentValue;
            final lower = item.toLowerCase();
            final IconData iconData;
            if (item.startsWith("Select")) {
              iconData = Icons.list_alt_rounded;
            } else if (lower.contains("yes") ||
                lower.contains("enable") ||
                lower.contains("active")) {
              iconData = Icons.check_circle_outline_rounded;
            } else if (lower.contains("no") ||
                lower.contains("disable") ||
                lower.contains("inactive")) {
              iconData = Icons.cancel_outlined;
            } else {
              iconData = Icons.label_outline_rounded;
            }

            return DropdownMenuItem<String>(
              value: item,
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
                      item,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.poppins(
                        fontSize: 12.5,
                        fontWeight:
                            isSelected ? FontWeight.w600 : FontWeight.w400,
                        color: isSelected
                            ? context.accentBlue
                            : (item.startsWith("Select")
                                ? context.textMuted
                                : context.textPrimary),
                      ),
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
        ),
      ),
    );
  }
}

class _DashedRectPainter extends CustomPainter {
  final Color color;
  final double strokeWidth;
  final double gap;
  final double dash;
  final double radius;

  _DashedRectPainter({
    this.color = const Color(0xFFCBD5E1),
    this.strokeWidth = 1.2,
    this.dash = 5,
    this.gap = 3,
    this.radius = 8,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final Paint paint = Paint()
      ..color = color
      ..strokeWidth = strokeWidth
      ..style = PaintingStyle.stroke;

    final RRect rrect = RRect.fromRectAndRadius(
      Rect.fromLTWH(strokeWidth / 2, strokeWidth / 2, size.width - strokeWidth,
          size.height - strokeWidth),
      Radius.circular(radius),
    );

    final Path path = Path()..addRRect(rrect);
    final Path dashPath = Path();

    for (final ui.PathMetric metric in path.computeMetrics()) {
      double distance = 0.0;
      while (distance < metric.length) {
        final double len =
            (distance + dash < metric.length) ? dash : metric.length - distance;
        dashPath.addPath(
          metric.extractPath(distance, distance + len),
          Offset.zero,
        );
        distance += dash + gap;
      }
    }

    canvas.drawPath(dashPath, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class CarIllustrationPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final strokePaint = Paint()
      ..color = const Color(0xFF0F172A)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.4
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final fillPaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.fill;

    final blackFill = Paint()
      ..color = const Color(0xFF0F172A)
      ..style = PaintingStyle.fill;

    final w = size.width;
    final h = size.height;

    final wheelRadius = h * 0.22;
    final wheelY = h * 0.78;
    final frontWheelX = w * 0.72;
    final rearWheelX = w * 0.28;

    final body = Path();
    body.moveTo(w * 0.12, wheelY);
    body.cubicTo(w * 0.08, h * 0.55, w * 0.16, h * 0.40, w * 0.32, h * 0.28);
    body.cubicTo(w * 0.42, h * 0.15, w * 0.58, h * 0.15, w * 0.70, h * 0.30);
    body.cubicTo(w * 0.82, h * 0.42, w * 0.94, h * 0.55, w * 0.90, wheelY);
    body.lineTo(frontWheelX + wheelRadius + 2, wheelY);
    body.arcToPoint(
      Offset(frontWheelX - wheelRadius - 2, wheelY),
      radius: Radius.circular(wheelRadius + 2),
      clockwise: false,
    );
    body.lineTo(rearWheelX + wheelRadius + 2, wheelY);
    body.arcToPoint(
      Offset(rearWheelX - wheelRadius - 2, wheelY),
      radius: Radius.circular(wheelRadius + 2),
      clockwise: false,
    );
    body.close();

    canvas.drawPath(body, fillPaint);
    canvas.drawPath(body, strokePaint);

    // Front window
    final frontWindow = Path();
    frontWindow.moveTo(w * 0.52, h * 0.24);
    frontWindow.lineTo(w * 0.65, h * 0.34);
    frontWindow.cubicTo(
        w * 0.68, h * 0.48, w * 0.64, h * 0.50, w * 0.52, h * 0.50);
    frontWindow.close();
    canvas.drawPath(frontWindow, blackFill);

    // Rear window
    final rearWindow = Path();
    rearWindow.moveTo(w * 0.48, h * 0.24);
    rearWindow.cubicTo(
        w * 0.36, h * 0.30, w * 0.30, h * 0.42, w * 0.32, h * 0.50);
    rearWindow.lineTo(w * 0.48, h * 0.50);
    rearWindow.close();
    canvas.drawPath(rearWindow, blackFill);

    // Door handle
    final handlePaint = Paint()
      ..color = const Color(0xFF0F172A)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
            center: Offset(w * 0.50, h * 0.57), width: 10, height: 4),
        const Radius.circular(2),
      ),
      handlePaint,
    );

    // Headlight detail
    canvas.drawArc(
      Rect.fromCenter(
          center: Offset(w * 0.83, h * 0.54), width: 10, height: 14),
      -1.5,
      3.0,
      false,
      strokePaint,
    );

    // Wheels
    for (final wx in [rearWheelX, frontWheelX]) {
      canvas.drawCircle(Offset(wx, wheelY), wheelRadius, blackFill);
      canvas.drawCircle(Offset(wx, wheelY), wheelRadius * 0.45, fillPaint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
