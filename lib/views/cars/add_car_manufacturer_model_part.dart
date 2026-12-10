part of 'add_car_screen.dart';

extension _AddCarManufacturerModelPart on _AddCarScreenState {
  // ================= MANUFACTURER CARD (IMAGE 2) =================
  Widget _buildManufacturerCard() {
    final search = _manufacturerSearchCtrl.text.trim().toLowerCase();
    final filtered =
        _manufacturers.where((m) => m.toLowerCase().contains(search)).toList();

    final hasMfgError = _validatedSteps.contains(3) &&
        (_selectedManufacturer.trim().isEmpty ||
            _selectedManufacturer == "Select");

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: context.cardBg,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color:
              hasMfgError ? const Color(0xFFDC2626) : context.borderColor,
          width: hasMfgError ? 1.5 : 1.0,
        ),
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
                _manufacturerExpanded = !_manufacturerExpanded;
              });
            },
            onLongPress: _showManufacturerPicker,
            borderRadius: BorderRadius.circular(10),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
              child: Row(
                children: [
                  const Icon(
                    Icons.copyright_rounded,
                    color: Color(0xFFF97316),
                    size: 20,
                  ),
                  const SizedBox(width: 12),
                  RichText(
                    text: TextSpan(
                      children: [
                        TextSpan(
                          text: "Manufacturer",
                          style: GoogleFonts.poppins(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            color: context.textPrimary,
                          ),
                        ),
                        TextSpan(
                          text: " *",
                          style: GoogleFonts.poppins(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            color: Colors.red,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Spacer(),
                  Icon(
                    _manufacturerExpanded
                        ? Icons.keyboard_arrow_down_rounded
                        : Icons.keyboard_arrow_up_rounded,
                    size: 22,
                    color: context.textMuted,
                  ),
                ],
              ),
            ),
          ),

          if (_manufacturerExpanded) ...[
            Divider(height: 1, thickness: 1, color: context.borderColor),

            // Search Bar: Find manufacturer...
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 8),
              child: TextField(
                controller: _manufacturerSearchCtrl,
                onChanged: (_) => setState(() {}),
                style: GoogleFonts.poppins(
                  fontSize: 13,
                  color: context.textPrimary,
                ),
                decoration: InputDecoration(
                  hintText: "Find manufacturer...",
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

            // Manufacturer List
            Container(
              constraints: const BoxConstraints(maxHeight: 280),
              child: filtered.isEmpty
                  ? Padding(
                      padding: const EdgeInsets.all(20),
                      child: Center(
                        child: Text(
                          "No manufacturer found",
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
                        final mfg = filtered[i];
                        final isSelected = _selectedManufacturer == mfg;
                        return _buildManufacturerRowItem(mfg, isSelected);
                      },
                    ),
            ),

            Divider(height: 1, thickness: 1, color: context.borderColor),

            // Footer Button: + Add Manufacturer
            InkWell(
              onTap: () {
                setState(() {
                  _isAddingManufacturer = !_isAddingManufacturer;
                });
              },
              onLongPress: _showAddManufacturerDialog,
              borderRadius: _isAddingManufacturer
                  ? BorderRadius.zero
                  : const BorderRadius.vertical(bottom: Radius.circular(10)),
              child: Container(
                width: double.infinity,
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
                decoration: BoxDecoration(
                  color: context.surfaceBg,
                  borderRadius: _isAddingManufacturer
                      ? BorderRadius.zero
                      : const BorderRadius.vertical(
                          bottom: Radius.circular(10)),
                ),
                child: Text(
                  "+ Add Manufacturer",
                  style: GoogleFonts.poppins(
                    fontSize: 13.5,
                    fontWeight: FontWeight.bold,
                    color: const Color(0xFF059669),
                  ),
                ),
              ),
            ),

            // Inline Add Manufacturer Form (Matching Image: media_1795244877941_05819741.png)
            if (_isAddingManufacturer) ...[
              Divider(height: 1, thickness: 1, color: context.borderColor),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          "Add Manufacturer ",
                          style: GoogleFonts.poppins(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: context.textPrimary,
                          ),
                        ),
                        Text(
                          "Manufacturer Image",
                          style: GoogleFonts.poppins(
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                            color: context.accentBlue,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),

                    // Dashed border container for image
                    _buildDashedBorderContainer(
                      onTap: () async {
                        if (_newManufacturerImageMock != null) {
                          setState(() => _newManufacturerImageMock = null);
                          return;
                        }
                        final picked = await ImagePicker().pickImage(
                          source: ImageSource.gallery,
                        );
                        if (picked != null && mounted) {
                          setState(() => _newManufacturerImageMock = picked.path);
                        }
                      },
                      child: _newManufacturerImageMock == null
                          ? const Icon(
                              Icons.image_outlined,
                              size: 32,
                              color: Color(0xFF818CF8),
                            )
                          : Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(6),
                                  child: Image.file(
                                    File(_newManufacturerImageMock!),
                                    width: 38,
                                    height: 38,
                                    fit: BoxFit.cover,
                                    errorBuilder: (_, __, ___) => const Icon(
                                      Icons.check_circle_rounded,
                                      color: Color(0xFF14B8A6),
                                      size: 20,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Text(
                                  "Image selected",
                                  style: GoogleFonts.poppins(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w600,
                                    color: context.textPrimary,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Icon(
                                  Icons.close_rounded,
                                  size: 16,
                                  color: context.textMuted,
                                ),
                              ],
                            ),
                    ),

                    const SizedBox(height: 14),

                    Text(
                      "Manufacturer Name",
                      style: GoogleFonts.poppins(
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                        color: context.accentBlue,
                      ),
                    ),
                    const SizedBox(height: 8),

                    Container(
                      height: 44,
                      decoration: BoxDecoration(
                        color: context.inputBg,
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(color: context.borderColor),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 44,
                            height: double.infinity,
                            decoration: BoxDecoration(
                              border: Border(
                                right: BorderSide(color: context.borderColor),
                              ),
                            ),
                            alignment: Alignment.center,
                            child: Icon(
                              Icons.drive_file_rename_outline_rounded,
                              size: 18,
                              color: context.textMuted,
                            ),
                          ),
                          Expanded(
                            child: TextField(
                              controller: _newManufacturerNameCtrl,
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
                                  horizontal: 12,
                                  vertical: 10,
                                ),
                                border: InputBorder.none,
                                isDense: true,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 14),

                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        ElevatedButton(
                          onPressed: _saveNewManufacturer,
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
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        ElevatedButton(
                          onPressed: () {
                            setState(() {
                              _isAddingManufacturer = false;
                              _newManufacturerNameCtrl.clear();
                              _newManufacturerImageMock = null;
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
                              fontWeight: FontWeight.bold,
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

  Widget _buildManufacturerRowItem(
    String mfg,
    bool isSelected, {
    VoidCallback? onTapOverride,
    VoidCallback? onStateChange,
  }) {
    final isHidden = _hiddenManufacturers.contains(mfg);
    return InkWell(
      onTap: onTapOverride ??
          () {
            setState(() {
              _selectedManufacturer = mfg;
              if (_selectedModel == "Select manufacturer first") {
                _selectedModel = "Select model";
              }
            });
            _loadModelsForBrand(mfg);
            onStateChange?.call();
          },
      child: Container(
        decoration: isSelected
            ? const BoxDecoration(
                border: Border(
                  left: BorderSide(color: Color(0xFF2563EB), width: 3.5),
                ),
              )
            : null,
        padding: EdgeInsets.symmetric(
            horizontal: isSelected ? 10.5 : 14, vertical: 10),
        child: Row(
          children: [
            // Radio button
            Icon(
              isSelected
                  ? Icons.radio_button_checked
                  : Icons.radio_button_unchecked,
              size: 20,
              color: isSelected
                  ? const Color(0xFF10B981)
                  : const Color(0xFFCBD5E1),
            ),
            const SizedBox(width: 12),

            // Brand Logo container
            _buildBrandLogoWidget(mfg),
            const SizedBox(width: 12),

            // Manufacturer Name
            Expanded(
              child: Text(
                mfg,
                style: GoogleFonts.poppins(
                  fontSize: 13.5,
                  fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                  color: isHidden
                      ? context.textMuted
                      : context.textPrimary,
                  decoration: isHidden ? TextDecoration.lineThrough : null,
                  decorationColor: context.textMuted,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),

            // Action 1: Eye (Toggle Hide & Select)
            InkWell(
              onTap: () {
                setState(() {
                  _selectedManufacturer = mfg;
                  if (_selectedModel == "Select manufacturer first") {
                    _selectedModel = "Select model";
                  }
                  if (_hiddenManufacturers.contains(mfg)) {
                    _hiddenManufacturers.remove(mfg);
                  } else {
                    _hiddenManufacturers.add(mfg);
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

            // Action 2: Edit
            InkWell(
              onTap: () {
                setState(() {
                  _selectedManufacturer = mfg;
                  if (_selectedModel == "Select manufacturer first") {
                    _selectedModel = "Select model";
                  }
                });
                onStateChange?.call();
                _editManufacturerDialog(mfg, onUpdated: onStateChange);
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
                  _deleteManufacturerDialog(mfg, onDeleted: onStateChange),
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

  Widget _buildBrandLogoWidget(String mfg) {
    final logoUrl = _brandImagesByName[mfg.toLowerCase()] ?? '';
    final fallback = Text(
      mfg.isNotEmpty ? mfg.substring(0, 1).toUpperCase() : "M",
      style: GoogleFonts.poppins(
        fontSize: 11,
        fontWeight: FontWeight.bold,
        color: const Color(0xFF003366),
      ),
    );

    return Container(
      width: 38,
      height: 26,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: context.borderColor),
      ),
      clipBehavior: Clip.antiAlias,
      child: Center(
        child: logoUrl.isNotEmpty
            ? Padding(
                padding: const EdgeInsets.all(2),
                child: Image.network(
                  logoUrl,
                  fit: BoxFit.contain,
                  errorBuilder: (_, __, ___) => fallback,
                ),
              )
            : fallback,
      ),
    );
  }

  Widget _buildBrandLogoDetailed(String mfg) {
    final logoUrl = _brandImagesByName[mfg.toLowerCase()] ?? '';
    final fallback = Column(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: const Color(0xFFEFF6FF),
            border: Border.all(color: const Color(0xFF3B82F6), width: 1.5),
          ),
          alignment: Alignment.center,
          child: Text(
            mfg.isNotEmpty ? mfg.substring(0, 1).toUpperCase() : "M",
            style: GoogleFonts.poppins(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: const Color(0xFF1D4ED8),
            ),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          mfg,
          style: GoogleFonts.poppins(
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
            color: context.textPrimary,
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ],
    );

    if (logoUrl.isNotEmpty) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          SizedBox(
            height: 44,
            child: Image.network(
              logoUrl,
              fit: BoxFit.contain,
              errorBuilder: (_, __, ___) => fallback,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            mfg,
            style: GoogleFonts.poppins(
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: const Color(0xFF0F172A),
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      );
    }
    return fallback;
  }

  void _editManufacturerDialog(String mfg, {VoidCallback? onUpdated}) {
    final editCtrl = TextEditingController(text: mfg);
    bool hasLogo = true;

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
                          "Edit Brand ",
                          style: GoogleFonts.poppins(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: ctx.textPrimary,
                          ),
                        ),
                        Text(
                          "Manufacturer Logo",
                          style: GoogleFonts.poppins(
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                            color: ctx.accentBlue,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),

                    // Dashed border container with logo or upload placeholder
                    _buildDashedBorderContainer(
                      height: 88,
                      onTap: () {
                        setDState(() {
                          hasLogo = !hasLogo;
                        });
                      },
                      child: hasLogo
                          ? Stack(
                              children: [
                                Center(
                                  child: _buildBrandLogoDetailed(mfg),
                                ),
                                Positioned(
                                  top: 6,
                                  right: 6,
                                  child: GestureDetector(
                                    onTap: () {
                                      setDState(() {
                                        hasLogo = false;
                                      });
                                    },
                                    child: Container(
                                      width: 18,
                                      height: 18,
                                      decoration: const BoxDecoration(
                                        color: Color(0xFFEF4444),
                                        shape: BoxShape.circle,
                                      ),
                                      alignment: Alignment.center,
                                      child: const Icon(
                                        Icons.close_rounded,
                                        size: 13,
                                        color: Colors.white,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            )
                          : Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const Icon(
                                  Icons.image_outlined,
                                  size: 30,
                                  color: Color(0xFF818CF8),
                                ),
                                const SizedBox(height: 6),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 10, vertical: 3),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFF1E293B),
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                  child: Text(
                                    "No file chosen",
                                    style: GoogleFonts.poppins(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w500,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                    ),

                    const SizedBox(height: 14),

                    Text(
                      "Manufacturer Name",
                      style: GoogleFonts.poppins(
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                        color: ctx.accentBlue,
                      ),
                    ),
                    const SizedBox(height: 8),

                    Container(
                      height: 44,
                      decoration: BoxDecoration(
                        color: ctx.inputBg,
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(color: ctx.borderColor),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 44,
                            height: double.infinity,
                            decoration: BoxDecoration(
                              border: Border(
                                right: BorderSide(color: ctx.borderColor),
                              ),
                            ),
                            alignment: Alignment.center,
                            child: Icon(
                              Icons.drive_file_rename_outline_rounded,
                              size: 18,
                              color: ctx.textMuted,
                            ),
                          ),
                          Expanded(
                            child: TextField(
                              controller: editCtrl,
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
                                  horizontal: 12,
                                  vertical: 10,
                                ),
                                border: InputBorder.none,
                                isDense: true,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 16),

                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        ElevatedButton(
                          onPressed: () async {
                            final newName = editCtrl.text.trim();
                            final messenger = ScaffoldMessenger.of(context);
                            final vm = context.read<InventoryViewModel>();
                            if (newName.isEmpty) {
                              messenger.showSnackBar(
                                const SnackBar(
                                  content: Text("Please enter Manufacturer Name."),
                                  backgroundColor: Color(0xFFDC2626),
                                ),
                              );
                              return;
                            }
                            final id =
                                _brandIdsByName[mfg.toLowerCase()] ?? '';
                            if (id.isEmpty) {
                              Navigator.pop(ctx);
                              messenger.showSnackBar(
                                const SnackBar(
                                  content: Text("Manufacturer ID not found."),
                                  backgroundColor: Color(0xFFDC2626),
                                ),
                              );
                              return;
                            }
                            Navigator.pop(ctx);
                            try {
                              final ok = await vm.updateMasterBrand(
                                id: id,
                                name: newName,
                              );
                              if (!mounted) return;
                              if (ok) {
                                setState(() {
                                  final idx = _manufacturers.indexOf(mfg);
                                  if (idx != -1) {
                                    _manufacturers[idx] = newName;
                                  }
                                  if (_selectedManufacturer == mfg) {
                                    _selectedManufacturer = newName;
                                  }
                                  if (_hiddenManufacturers.contains(mfg)) {
                                    _hiddenManufacturers.remove(mfg);
                                    _hiddenManufacturers.add(newName);
                                  }
                                  if (_modelsByManufacturer.containsKey(mfg)) {
                                    final models =
                                        _modelsByManufacturer.remove(mfg)!;
                                    _modelsByManufacturer[newName] = models;
                                  }
                                  _brandIdsByName.remove(mfg.toLowerCase());
                                  _brandIdsByName[newName.toLowerCase()] = id;
                                });
                                await _loadMasterBrands();
                                onUpdated?.call();
                                messenger.showSnackBar(
                                  SnackBar(
                                    content: Text(
                                        "Manufacturer updated to '$newName'!"),
                                    backgroundColor: const Color(0xFF008844),
                                  ),
                                );
                              } else {
                                messenger.showSnackBar(
                                  const SnackBar(
                                    content:
                                        Text("Failed to update manufacturer."),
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
                              fontWeight: FontWeight.bold,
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
                              fontWeight: FontWeight.bold,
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

  void _deleteManufacturerDialog(String mfg, {VoidCallback? onDeleted}) {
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
                "Delete Manufacturer",
                style: GoogleFonts.poppins(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: ctx.textPrimary,
                ),
              ),
            ],
          ),
          content: Text(
            "Are you sure you want to remove \"$mfg\"? This action cannot be undone.",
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
                final id = _brandIdsByName[mfg.toLowerCase()] ?? '';
                if (id.isEmpty) {
                  Navigator.pop(ctx);
                  messenger.showSnackBar(
                    const SnackBar(
                      content: Text("Manufacturer ID not found."),
                      backgroundColor: Color(0xFFDC2626),
                    ),
                  );
                  return;
                }
                Navigator.pop(ctx);
                try {
                  final ok = await vm.deleteMasterBrand(id);
                  if (!mounted) return;
                  if (ok) {
                    setState(() {
                      _manufacturers.remove(mfg);
                      if (_selectedManufacturer == mfg) {
                        _selectedManufacturer = "Select";
                        _selectedModel = "Select manufacturer first";
                      }
                    });
                    await _loadMasterBrands();
                    onDeleted?.call();
                    messenger.showSnackBar(
                      SnackBar(
                        content: Text("Manufacturer '$mfg' deleted successfully!"),
                        backgroundColor: const Color(0xFFDC2626),
                      ),
                    );
                  } else {
                    messenger.showSnackBar(
                      const SnackBar(
                        content: Text("Failed to delete manufacturer."),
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
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFDC2626),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8)),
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

  Future<void> _saveNewManufacturer() async {
    final name = _newManufacturerNameCtrl.text.trim();
    if (name.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Please enter Manufacturer Name."),
          backgroundColor: Color(0xFFDC2626),
        ),
      );
      return;
    }

    final messenger = ScaffoldMessenger.of(context);
    final vm = context.read<InventoryViewModel>();
    try {
      final ok = await vm.createMasterBrand(
        name: name,
        imagePath: _newManufacturerImageMock,
      );
      if (!mounted) return;
      if (ok) {
        setState(() {
          if (!_manufacturers.contains(name)) {
            _manufacturers.insert(0, name);
          }
          _selectedManufacturer = name;
          if (_selectedModel == "Select manufacturer first") {
            _selectedModel = "Select model";
          }
          _isAddingManufacturer = false;
          _newManufacturerNameCtrl.clear();
          _newManufacturerImageMock = null;
        });
        await _loadMasterBrands();
        if (!mounted) return;
        messenger.showSnackBar(
          SnackBar(
            content: Text("Manufacturer '$name' added successfully!"),
            backgroundColor: const Color(0xFF059669),
            behavior: SnackBarBehavior.floating,
          ),
        );
      } else {
        messenger.showSnackBar(
          const SnackBar(
            content: Text("Failed to add manufacturer."),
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

  void _showAddManufacturerDialog({VoidCallback? onAdded}) {
    final addCtrl = TextEditingController();
    String? mockImg;
    showDialog(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (dCtx, setDState) {
            return Dialog(
              backgroundColor: dCtx.cardBg,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              insetPadding:
                  const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          "Add Manufacturer ",
                          style: GoogleFonts.poppins(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: dCtx.textPrimary,
                          ),
                        ),
                        Text(
                          "Manufacturer Image",
                          style: GoogleFonts.poppins(
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                            color: dCtx.accentBlue,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    _buildDashedBorderContainer(
                      onTap: () async {
                        if (mockImg != null) {
                          setDState(() => mockImg = null);
                          return;
                        }
                        final picked = await ImagePicker().pickImage(
                          source: ImageSource.gallery,
                        );
                        if (picked != null) {
                          setDState(() => mockImg = picked.path);
                        }
                      },
                      child: mockImg == null
                          ? const Icon(
                              Icons.image_outlined,
                              size: 32,
                              color: Color(0xFF818CF8),
                            )
                          : Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(6),
                                  child: Image.file(
                                    File(mockImg!),
                                    width: 38,
                                    height: 38,
                                    fit: BoxFit.cover,
                                    errorBuilder: (_, __, ___) => const Icon(
                                      Icons.check_circle_rounded,
                                      color: Color(0xFF14B8A6),
                                      size: 20,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Text(
                                  "Image selected",
                                  style: GoogleFonts.poppins(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w600,
                                    color: dCtx.textPrimary,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Icon(
                                  Icons.close_rounded,
                                  size: 16,
                                  color: dCtx.textMuted,
                                ),
                              ],
                            ),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      "Manufacturer Name",
                      style: GoogleFonts.poppins(
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                        color: dCtx.accentBlue,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Container(
                      height: 44,
                      decoration: BoxDecoration(
                        color: dCtx.inputBg,
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(color: dCtx.borderColor),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 44,
                            height: double.infinity,
                            decoration: BoxDecoration(
                              border: Border(
                                right: BorderSide(color: dCtx.borderColor),
                              ),
                            ),
                            alignment: Alignment.center,
                            child: Icon(
                              Icons.drive_file_rename_outline_rounded,
                              size: 18,
                              color: dCtx.textMuted,
                            ),
                          ),
                          Expanded(
                            child: TextField(
                              controller: addCtrl,
                              style: GoogleFonts.poppins(
                                fontSize: 13.5,
                                color: dCtx.textPrimary,
                              ),
                              decoration: InputDecoration(
                                hintText: "Name",
                                hintStyle: GoogleFonts.poppins(
                                  fontSize: 13,
                                  color: dCtx.textMuted,
                                ),
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 10,
                                ),
                                border: InputBorder.none,
                                isDense: true,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        ElevatedButton(
                          onPressed: () async {
                            final val = addCtrl.text.trim();
                            if (val.isEmpty) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content:
                                      Text("Please enter Manufacturer Name."),
                                  backgroundColor: Color(0xFFDC2626),
                                ),
                              );
                              return;
                            }
                            final messenger = ScaffoldMessenger.of(context);
                            final vm = context.read<InventoryViewModel>();
                            try {
                              final ok = await vm.createMasterBrand(
                                name: val,
                                imagePath: mockImg,
                              );
                              if (!mounted) return;
                              if (ok) {
                                if (ctx.mounted) Navigator.pop(ctx);
                                setState(() {
                                  if (!_manufacturers.contains(val)) {
                                    _manufacturers.insert(0, val);
                                  }
                                  _selectedManufacturer = val;
                                  if (_selectedModel ==
                                      "Select manufacturer first") {
                                    _selectedModel = "Select model";
                                  }
                                });
                                await _loadMasterBrands();
                                onAdded?.call();
                                messenger.showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      "Manufacturer '$val' added successfully!",
                                    ),
                                    backgroundColor: const Color(0xFF059669),
                                  ),
                                );
                              } else {
                                messenger.showSnackBar(
                                  const SnackBar(
                                    content:
                                        Text("Failed to add manufacturer."),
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
                              fontWeight: FontWeight.bold,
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
                              fontWeight: FontWeight.bold,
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

  Widget _buildDashedBorderContainer({
    required Widget child,
    double height = 76,
    double radius = 8,
    Color borderColor = const Color(0xFFCBD5E1),
    VoidCallback? onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(radius),
      child: CustomPaint(
        painter: _DashedRectPainter(
          color: borderColor,
          strokeWidth: 1.2,
          dash: 5,
          gap: 3,
          radius: radius,
        ),
        child: Container(
          width: double.infinity,
          height: height,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: const Color(0xFFFAFAFA),
            borderRadius: BorderRadius.circular(radius),
          ),
          child: child,
        ),
      ),
    );
  }

  // ================= MODEL CARD (IMAGE 2) =================
  Widget _buildModelCard() {
    final hasMfg =
        _selectedManufacturer.isNotEmpty && _selectedManufacturer != "Select";
    final models = hasMfg
        ? (_modelsByManufacturer[_selectedManufacturer] ??
            (_loadedModelBrands.contains(_selectedManufacturer.toLowerCase())
                ? const <String>[]
                : (_modelsByManufacturer["Hyundai"] ?? const <String>[])))
        : (_isEditMode ? (_modelsByManufacturer["Hyundai"] ?? []) : <String>[]);
    final search = _modelSearchCtrl.text.trim().toLowerCase();
    final filtered =
        models.where((m) => m.toLowerCase().contains(search)).toList();

    final hasModelError = _validatedSteps.contains(3) &&
        (_selectedModel.trim().isEmpty ||
            _selectedModel.startsWith("Select"));

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: context.cardBg,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: hasModelError
              ? const Color(0xFFDC2626)
              : context.borderColor,
          width: hasModelError ? 1.5 : 1.0,
        ),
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
                _modelExpanded = !_modelExpanded;
              });
            },
            onLongPress: _showModelPicker,
            borderRadius: BorderRadius.circular(10),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
              child: Row(
                children: [
                  const Icon(
                    Icons.directions_car_filled_rounded,
                    color: Color(0xFF06B6D4),
                    size: 20,
                  ),
                  const SizedBox(width: 12),
                  RichText(
                    text: TextSpan(
                      children: [
                        TextSpan(
                          text: "Model",
                          style: GoogleFonts.poppins(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            color: context.textPrimary,
                          ),
                        ),
                        TextSpan(
                          text: " *",
                          style: GoogleFonts.poppins(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            color: Colors.red,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Spacer(),
                  Icon(
                    _modelExpanded
                        ? Icons.keyboard_arrow_down_rounded
                        : Icons.keyboard_arrow_up_rounded,
                    size: 22,
                    color: context.textMuted,
                  ),
                ],
              ),
            ),
          ),

          if (_modelExpanded) ...[
            Divider(height: 1, thickness: 1, color: context.borderColor),

            // Search Bar: Find model...
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 8),
              child: TextField(
                controller: _modelSearchCtrl,
                onChanged: (_) => setState(() {}),
                style: GoogleFonts.poppins(
                  fontSize: 13,
                  color: context.textPrimary,
                ),
                decoration: InputDecoration(
                  hintText: "Find models...",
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

            // Body
            if (!hasMfg)
              Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 24),
                child: Center(
                  child: Text(
                    "Select Manufacturer First",
                    style: GoogleFonts.poppins(
                      fontSize: 13,
                      color: context.textMuted,
                    ),
                  ),
                ),
              )
            else
              Container(
                constraints: const BoxConstraints(maxHeight: 280),
                child: filtered.isEmpty
                    ? Padding(
                        padding: const EdgeInsets.all(20),
                        child: Center(
                          child: Text(
                            "No model found for $_selectedManufacturer",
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
                          final mod = filtered[i];
                          final isSelected = _selectedModel == mod;
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _buildModelRowItem(mod, isSelected),
                              if (_editingModel == mod) ...[
                                _buildInlineEditModelForm(mod),
                              ],
                            ],
                          );
                        },
                      ),
              ),

            Divider(height: 1, thickness: 1, color: context.borderColor),

            // Footer Button: + Add Model
            InkWell(
              onTap: () {
                setState(() {
                  _isAddingModel = !_isAddingModel;
                });
              },
              onLongPress: _showAddModelDialog,
              borderRadius: _isAddingModel
                  ? BorderRadius.zero
                  : const BorderRadius.vertical(bottom: Radius.circular(10)),
              child: Container(
                width: double.infinity,
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
                decoration: BoxDecoration(
                  color: context.surfaceBg,
                  borderRadius: _isAddingModel
                      ? BorderRadius.zero
                      : const BorderRadius.vertical(
                          bottom: Radius.circular(10)),
                ),
                child: Text(
                  "+ Add Model",
                  style: GoogleFonts.poppins(
                    fontSize: 13.5,
                    fontWeight: FontWeight.bold,
                    color: const Color(0xFF059669),
                  ),
                ),
              ),
            ),

            // Inline Add Model Form (Matching Image: media_1795243797134_c5c8999b.png)
            if (_isAddingModel) ...[
              Divider(height: 1, thickness: 1, color: context.borderColor),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          "Add Model ",
                          style: GoogleFonts.poppins(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                            color: context.textPrimary,
                          ),
                        ),
                        Text(
                          "Model Name",
                          style: GoogleFonts.poppins(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                            color: context.accentBlue,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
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
                                horizontal: 10, vertical: 10),
                            decoration: BoxDecoration(
                              color: context.surfaceBg,
                              borderRadius: const BorderRadius.horizontal(
                                  left: Radius.circular(5)),
                              border: Border(
                                right: BorderSide(color: context.borderColor),
                              ),
                            ),
                            child: Icon(
                              Icons.edit_note_rounded,
                              size: 19,
                              color: context.textMuted,
                            ),
                          ),
                          Expanded(
                            child: TextField(
                              controller: _newModelNameCtrl,
                              autofocus: true,
                              style: GoogleFonts.poppins(
                                fontSize: 13,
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
                              onSubmitted: (_) => _saveNewModel(),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        ElevatedButton(
                          onPressed: _saveNewModel,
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
                              _isAddingModel = false;
                              _newModelNameCtrl.clear();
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

  Future<bool> _submitCreateMasterModel({
    required String targetMfg,
    required String modelName,
  }) async {
    final cleanName = modelName.trim();
    final messenger = ScaffoldMessenger.of(context);
    if (cleanName.isEmpty) {
      messenger.showSnackBar(
        const SnackBar(
          content: Text("Please enter Model Name."),
          backgroundColor: Color(0xFFDC2626),
        ),
      );
      return false;
    }
    final brandId = _brandIdsByName[targetMfg.trim().toLowerCase()] ?? '';
    if (brandId.isEmpty) {
      messenger.showSnackBar(
        const SnackBar(
          content: Text("Please select a valid manufacturer first."),
          backgroundColor: Color(0xFFDC2626),
        ),
      );
      return false;
    }
    final vm = context.read<InventoryViewModel>();
    try {
      final ok = await vm.createMasterModel(
        brandId: brandId,
        name: cleanName,
      );
      if (!mounted) return false;
      if (ok) {
        setState(() {
          if (!_modelsByManufacturer.containsKey(targetMfg)) {
            _modelsByManufacturer[targetMfg] = [];
          }
          if (!_modelsByManufacturer[targetMfg]!.contains(cleanName)) {
            _modelsByManufacturer[targetMfg]!.insert(0, cleanName);
          }
          if (_selectedManufacturer == targetMfg) {
            _selectedModel = cleanName;
            if (_carNameCtrl.text.isEmpty) {
              _carNameCtrl.text = "$targetMfg $cleanName";
            }
          }
        });
        await _loadModelsForBrand(targetMfg, explicitBrandId: brandId);
        messenger.showSnackBar(
          SnackBar(
            content: Text("Model '$cleanName' added successfully!"),
            backgroundColor: const Color(0xFF059669),
          ),
        );
        return true;
      } else {
        messenger.showSnackBar(
          const SnackBar(
            content: Text("Failed to add model."),
            backgroundColor: Color(0xFFDC2626),
          ),
        );
      }
    } catch (e) {
      if (!mounted) return false;
      messenger.showSnackBar(
        SnackBar(
          content: Text(e.toString().replaceFirst('Exception: ', '')),
          backgroundColor: const Color(0xFFDC2626),
        ),
      );
    }
    return false;
  }

  Future<void> _saveNewModel() async {
    final val = _newModelNameCtrl.text.trim();
    final targetMfg = _selectedManufacturer != "Select"
        ? _selectedManufacturer
        : (_manufacturers.isNotEmpty ? _manufacturers.first : "Maruti Suzuki");
    final ok = await _submitCreateMasterModel(
      targetMfg: targetMfg,
      modelName: val,
    );
    if (ok && mounted) {
      setState(() {
        _isAddingModel = false;
        _newModelNameCtrl.clear();
      });
    }
  }

  Widget _buildModelRowItem(
    String mod,
    bool isSelected, {
    VoidCallback? onTapOverride,
    VoidCallback? onStateChange,
  }) {
    final isHidden = _hiddenModels.contains(mod);
    return InkWell(
      onTap: onTapOverride ??
          () {
            setState(() {
              if (_hiddenModels.contains(mod)) {
                _hiddenModels.remove(mod);
              }
              _selectedModel = mod;
              if (_carNameCtrl.text.isEmpty) {
                _carNameCtrl.text = _selectedManufacturer != "Select"
                    ? "$_selectedManufacturer $mod"
                    : mod;
              }
            });
            onStateChange?.call();
          },
      child: Container(
        decoration: (isSelected && !isHidden)
            ? BoxDecoration(
                color: context.isDark
                    ? const Color(0xFF1E3A8A).withValues(alpha: 0.25)
                    : const Color(0xFFEFF6FF),
                border: const Border(
                  left: BorderSide(color: Color(0xFF2563EB), width: 3.5),
                ),
              )
            : null,
        padding: EdgeInsets.symmetric(
            horizontal: (isSelected && !isHidden) ? 12.5 : 16, vertical: 12),
        child: Row(
          children: [
            // Model name (Blue when selected, strikethrough when hidden)
            Expanded(
              child: Text(
                mod,
                style: GoogleFonts.poppins(
                  fontSize: 13.5,
                  fontWeight: (isSelected && !isHidden)
                      ? FontWeight.w600
                      : FontWeight.w500,
                  color: isHidden
                      ? context.textMuted
                      : (isSelected
                          ? context.accentBlue
                          : context.textPrimary),
                  decoration: isHidden ? TextDecoration.lineThrough : null,
                  decorationColor: context.textMuted,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),

            // Action 1: Eye (Toggle Hide & Select)
            InkWell(
              onTap: () {
                setState(() {
                  if (_hiddenModels.contains(mod)) {
                    _hiddenModels.remove(mod);
                    _selectedModel = mod;
                  } else {
                    _hiddenModels.add(mod);
                    if (_selectedModel == mod) {
                      _selectedModel = "";
                    }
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

            // Action 2: Edit
            InkWell(
              onTap: () {
                setState(() {
                  _selectedModel = mod;
                  if (_editingModel == mod) {
                    _editingModel = null;
                  } else {
                    _editingModel = mod;
                    _editModelNameCtrl.text = mod;
                    _isAddingModel = false;
                  }
                  if (_carNameCtrl.text.isEmpty) {
                    _carNameCtrl.text = _selectedManufacturer != "Select"
                        ? "$_selectedManufacturer $mod"
                        : mod;
                  }
                });
                onStateChange?.call();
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
              onTap: () => _deleteModelDialog(mod, onDeleted: onStateChange),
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

  Widget _buildInlineEditModelForm(String mod, {VoidCallback? onStateChange}) {
    return Container(
      decoration: BoxDecoration(
        color: context.surfaceBg,
        border: Border(
          top: BorderSide(color: context.borderColor),
        ),
      ),
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                "Edit Model ",
                style: GoogleFonts.poppins(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                  color: context.textPrimary,
                ),
              ),
              Text(
                "Model Name",
                style: GoogleFonts.poppins(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                  color: context.accentBlue,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Container(
            decoration: BoxDecoration(
              color: context.inputBg,
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: context.borderColor),
            ),
            child: Row(
              children: [
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                  decoration: BoxDecoration(
                    color: context.surfaceBg,
                    borderRadius:
                        const BorderRadius.horizontal(left: Radius.circular(5)),
                    border: Border(
                      right: BorderSide(color: context.borderColor),
                    ),
                  ),
                  child: Icon(
                    Icons.edit_note_rounded,
                    size: 19,
                    color: context.textMuted,
                  ),
                ),
                Expanded(
                  child: TextField(
                    controller: _editModelNameCtrl,
                    autofocus: true,
                    style: GoogleFonts.poppins(
                      fontSize: 13,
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
                    onSubmitted: (_) {
                      _saveEditedModel(mod);
                      onStateChange?.call();
                    },
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              ElevatedButton(
                onPressed: () {
                  _saveEditedModel(mod);
                  onStateChange?.call();
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF14B8A6),
                  foregroundColor: Colors.white,
                  elevation: 0,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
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
                    _editingModel = null;
                  });
                  onStateChange?.call();
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF818CF8),
                  foregroundColor: Colors.white,
                  elevation: 0,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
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
    );
  }

  void _saveEditedModel(String mod) {
    final newName = _editModelNameCtrl.text.trim();
    if (newName.isNotEmpty && newName != mod) {
      setState(() {
        for (var entry in _modelsByManufacturer.entries) {
          final idx = entry.value.indexOf(mod);
          if (idx != -1) {
            entry.value[idx] = newName;
          }
        }
        if (_selectedModel == mod) {
          _selectedModel = newName;
        }
        if (_carNameCtrl.text.contains(mod)) {
          _carNameCtrl.text = _carNameCtrl.text.replaceAll(mod, newName);
        }
        if (_hiddenModels.contains(mod)) {
          _hiddenModels.remove(mod);
          _hiddenModels.add(newName);
        }
        _editingModel = null;
      });
    } else {
      setState(() {
        _editingModel = null;
      });
    }
  }

  void _deleteModelDialog(String mod, {VoidCallback? onDeleted}) {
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
                "Delete Model",
                style: GoogleFonts.poppins(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: ctx.textPrimary,
                ),
              ),
            ],
          ),
          content: Text(
            "Are you sure you want to remove \"$mod\"? This action cannot be undone.",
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
                final brandKey = _selectedManufacturer.trim().toLowerCase();
                final modKey = mod.trim().toLowerCase();
                final id = _modelIdsByName['$brandKey::$modKey'] ??
                    _modelIdsByName[modKey] ??
                    '';
                if (id.isEmpty) {
                  Navigator.pop(ctx);
                  messenger.showSnackBar(
                    const SnackBar(
                      content: Text("Model ID not found."),
                      backgroundColor: Color(0xFFDC2626),
                    ),
                  );
                  return;
                }
                Navigator.pop(ctx);
                try {
                  final ok = await vm.deleteMasterModel(id);
                  if (!mounted) return;
                  if (ok) {
                    setState(() {
                      for (var entry in _modelsByManufacturer.entries) {
                        entry.value.remove(mod);
                      }
                      if (_selectedModel == mod) {
                        _selectedModel = "Select model";
                      }
                      _modelIdsByName.remove('$brandKey::$modKey');
                      _modelIdsByName.remove(modKey);
                    });
                    await _loadModelsForBrand(_selectedManufacturer);
                    onDeleted?.call();
                    messenger.showSnackBar(
                      SnackBar(
                        content: Text("Model '$mod' deleted successfully!"),
                        backgroundColor: const Color(0xFFDC2626),
                      ),
                    );
                  } else {
                    messenger.showSnackBar(
                      const SnackBar(
                        content: Text("Failed to delete model."),
                        backgroundColor: Color(0xFFDC2626),
                      ),
                    );
                  }
                } catch (e) {
                  if (!mounted) return;
                  messenger.showSnackBar(
                    SnackBar(
                      content:
                          Text(e.toString().replaceFirst('Exception: ', '')),
                      backgroundColor: const Color(0xFFDC2626),
                    ),
                  );
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFDC2626),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8)),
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

  void _showAddModelDialog({VoidCallback? onAdded}) {
    final addCtrl = TextEditingController();
    String targetMfg = _selectedManufacturer != "Select"
        ? _selectedManufacturer
        : (_manufacturers.isNotEmpty ? _manufacturers.first : "Maruti Suzuki");

    showDialog(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (dialogCtx, setDialogState) {
            return AlertDialog(
              backgroundColor: dialogCtx.cardBg,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14)),
              title: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: const Color(0xFF059669).withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: const Icon(Icons.add_rounded,
                        color: Color(0xFF059669), size: 20),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    "Add Model",
                    style: GoogleFonts.poppins(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: dialogCtx.textPrimary,
                    ),
                  ),
                ],
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    "Manufacturer",
                    style: GoogleFonts.poppins(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: dialogCtx.textMuted,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    decoration: BoxDecoration(
                      color: dialogCtx.inputBg,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: dialogCtx.borderColor),
                    ),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<String>(
                        value: targetMfg,
                        isExpanded: true,
                        borderRadius: BorderRadius.circular(12),
                        elevation: 6,
                        dropdownColor: dialogCtx.cardBg,
                        icon: Icon(
                          Icons.keyboard_arrow_down_rounded,
                          color: dialogCtx.textMuted,
                        ),
                        selectedItemBuilder: (context) {
                          return _manufacturers.map((m) {
                            return Align(
                              alignment: Alignment.centerLeft,
                              child: Text(
                                m,
                                overflow: TextOverflow.ellipsis,
                                style: GoogleFonts.poppins(
                                  fontSize: 13,
                                  color: dialogCtx.textPrimary,
                                ),
                              ),
                            );
                          }).toList();
                        },
                        items: _manufacturers.map((m) {
                          final isSelected = m == targetMfg;
                          return DropdownMenuItem(
                            value: m,
                            child: Row(
                              children: [
                                Icon(
                                  Icons.directions_car_outlined,
                                  size: 17,
                                  color: isSelected
                                      ? dialogCtx.accentBlue
                                      : dialogCtx.textMuted,
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    m,
                                    overflow: TextOverflow.ellipsis,
                                    style: GoogleFonts.poppins(
                                      fontSize: 13,
                                      fontWeight: isSelected
                                          ? FontWeight.w600
                                          : FontWeight.w400,
                                      color: isSelected
                                          ? dialogCtx.accentBlue
                                          : dialogCtx.textPrimary,
                                    ),
                                  ),
                                ),
                                if (isSelected)
                                  Icon(
                                    Icons.check_rounded,
                                    size: 16,
                                    color: dialogCtx.accentBlue,
                                  ),
                              ],
                            ),
                          );
                        }).toList(),
                        onChanged: (val) {
                          if (val != null) {
                            setDialogState(() => targetMfg = val);
                          }
                        },
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    "Model Name *",
                    style: GoogleFonts.poppins(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: dialogCtx.textMuted,
                    ),
                  ),
                  const SizedBox(height: 6),
                  TextField(
                    controller: addCtrl,
                    autofocus: true,
                    style: GoogleFonts.poppins(
                      fontSize: 13.5,
                      color: dialogCtx.textPrimary,
                    ),
                    decoration: InputDecoration(
                      hintText: "e.g. Slavia, Fronx, Elevate...",
                      hintStyle: GoogleFonts.poppins(
                        fontSize: 12.5,
                        color: dialogCtx.textMuted,
                      ),
                      filled: true,
                      fillColor: dialogCtx.inputBg,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: BorderSide(color: dialogCtx.borderColor),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: BorderSide(color: dialogCtx.borderColor),
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 11),
                    ),
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: Text(
                    "Cancel",
                    style: GoogleFonts.poppins(color: dialogCtx.textMuted),
                  ),
                ),
                ElevatedButton(
                  onPressed: () async {
                    final val = addCtrl.text.trim();
                    final ok = await _submitCreateMasterModel(
                      targetMfg: targetMfg,
                      modelName: val,
                    );
                    if (ok) {
                      onAdded?.call();
                      if (ctx.mounted) Navigator.pop(ctx);
                    }
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF059669),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8)),
                  ),
                  child: Text(
                    "Save",
                    style: GoogleFonts.poppins(fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }
}
