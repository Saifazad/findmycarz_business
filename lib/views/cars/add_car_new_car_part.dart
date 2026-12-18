part of 'add_car_screen.dart';

class _NewCarVariantRow {
  final TextEditingController nameCtrl;
  final TextEditingController priceCtrl;
  final TextEditingController insuranceCtrl;
  final TextEditingController tcsCtrl;

  _NewCarVariantRow({
    String name = '',
    String price = '',
    String insurance = '',
    String tcs = '',
  })  : nameCtrl = TextEditingController(text: name),
        priceCtrl = TextEditingController(text: price),
        insuranceCtrl = TextEditingController(text: insurance),
        tcsCtrl = TextEditingController(text: tcs);

  void dispose() {
    nameCtrl.dispose();
    priceCtrl.dispose();
    insuranceCtrl.dispose();
    tcsCtrl.dispose();
  }
}

extension _AddCarNewCarPart on _AddCarScreenState {
  Future<void> _loadCarsMetaOptions() async {
    try {
      final data =
          await context.read<InventoryViewModel>().fetchCarsMetaOptions();
      if (!mounted || data == null) return;

      final fuels = <Map<String, String>>[];
      final rawFuels = data['fuel_types'];
      if (rawFuels is List) {
        for (final item in rawFuels) {
          if (item is Map) {
            final id = (item['id'] ?? '').toString().trim();
            final name = (item['name'] ?? '').toString().trim();
            final trans = (item['transmission_type'] ?? '').toString().trim();
            final unit = (item['mileage_unit'] ?? 'Km/L').toString().trim();
            if (id.isNotEmpty && name.isNotEmpty) {
              final label = trans.isNotEmpty &&
                      !name.toLowerCase().contains(trans.toLowerCase())
                  ? '$name ($trans)'
                  : name;
              fuels.add({'id': id, 'name': label, 'mileage_unit': unit});
            }
          }
        }
      }

      final specs = <Map<String, String>>[];
      final rawSpecs = data['technical_specifications'] ?? data['specs'];
      if (rawSpecs is List) {
        for (final item in rawSpecs) {
          if (item is Map) {
            final id = (item['id'] ?? item['spec_id'] ?? '').toString().trim();
            final name = (item['name'] ?? item['label'] ?? '').toString().trim();
            if (id.isNotEmpty && name.isNotEmpty) {
              specs.add({'id': id, 'name': name});
            }
          }
        }
      }

      setState(() {
        if (fuels.isNotEmpty) {
          _newCarFuelMasters
            ..clear()
            ..addAll(fuels);
        }
        if (specs.isNotEmpty) {
          _newCarTechSpecMasters
            ..clear()
            ..addAll(specs);
        }
      });
    } catch (_) {}
  }

  void _toggleNewCarFuelMaster(String fuelId, bool selected) {
    setState(() {
      if (selected) {
        if (!_selectedNewCarFuelIds.contains(fuelId)) {
          _selectedNewCarFuelIds.add(fuelId);
        }
        _newCarFuelMileageCtrls.putIfAbsent(fuelId, () => TextEditingController());
        final rows = _newCarVariantsByFuel.putIfAbsent(fuelId, () => []);
        if (rows.isEmpty) {
          rows.add(_NewCarVariantRow());
        }
      } else {
        _selectedNewCarFuelIds.remove(fuelId);
      }
    });
  }

  void _addNewCarVariantRow(String fuelId) {
    setState(() {
      _newCarVariantsByFuel
          .putIfAbsent(fuelId, () => [])
          .add(_NewCarVariantRow());
    });
  }

  void _removeNewCarVariantRow(String fuelId, int index) {
    final rows = _newCarVariantsByFuel[fuelId];
    if (rows == null || index < 0 || index >= rows.length) return;
    if (rows.length == 1) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("At least one variant row is required per fuel type."),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }
    setState(() {
      final removed = rows.removeAt(index);
      removed.dispose();
    });
  }

  void _recalculateVariantTcs(_NewCarVariantRow row) {
    final price =
        double.tryParse(row.priceCtrl.text.replaceAll(',', '').trim()) ?? 0;
    if (price <= 0) {
      row.tcsCtrl.text = '';
      return;
    }

    double pct = 0;
    final sorted = List<Map<String, dynamic>>.from(_tcsRulesList)
      ..sort((a, b) {
        final aMax =
            double.tryParse((a['abovePrice'] ?? '0').toString()) ?? 0;
        final bMax =
            double.tryParse((b['abovePrice'] ?? '0').toString()) ?? 0;
        return bMax.compareTo(aMax);
      });

    for (final rule in sorted) {
      final threshold =
          double.tryParse((rule['abovePrice'] ?? '0').toString()) ?? 0;
      if (price > threshold) {
        pct = double.tryParse((rule['percentage'] ?? '0').toString()) ?? 0;
        break;
      }
    }

    final tcs = (price * pct) / 100.0;
    row.tcsCtrl.text = tcs > 0 ? tcs.toStringAsFixed(2) : '0.00';
  }

  void _toggleNewCarSpec(String specId, bool selected) {
    setState(() {
      if (selected) {
        if (!_selectedNewCarSpecIds.contains(specId)) {
          _selectedNewCarSpecIds.add(specId);
        }
        _newCarSpecValueCtrls.putIfAbsent(specId, () => TextEditingController());
      } else {
        _selectedNewCarSpecIds.remove(specId);
      }
    });
  }

  String? _getNewCarFuelVariantsError() {
    if (_selectedNewCarFuelIds.isEmpty) {
      return "Please select at least 1 Fuel Type.";
    }
    for (final ftId in _selectedNewCarFuelIds) {
      final fuelName = _newCarFuelMasters.firstWhere(
            (f) => f['id'] == ftId,
            orElse: () => {'name': 'Fuel #$ftId'},
          )['name'] ??
          'Fuel';
      final rows = _newCarVariantsByFuel[ftId];
      if (rows == null || rows.isEmpty) {
        return "Add at least 1 variant for $fuelName.";
      }
      for (int i = 0; i < rows.length; i++) {
        final row = rows[i];
        if (row.nameCtrl.text.trim().isEmpty) {
          return "Enter Variant Name for $fuelName (Variant ${i + 1}).";
        }
        final price =
            double.tryParse(row.priceCtrl.text.replaceAll(',', '').trim()) ?? 0;
        if (price <= 0) {
          return "Enter valid numeric Ex-Showroom Price (> 0) for $fuelName (Variant ${i + 1}).";
        }
      }
    }
    return null;
  }

  Widget _buildNewCarFuelVariantsCard() {
    final fuelSearch = _newCarFuelSearchCtrl.text.trim().toLowerCase();
    final filteredFuels = _newCarFuelMasters.where((f) {
      if (fuelSearch.isEmpty) return true;
      return (f['name'] ?? '').toLowerCase().contains(fuelSearch);
    }).toList();

    final showStepError = _validatedSteps.contains(1);
    final hasValidVariant = _hasValidNewCarFuelVariants();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildStepCard(
          title: "Fuel Master *",
          subtitle: "Select one or more fuel options for this new car",
          icon: Icons.local_gas_station_rounded,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildTextField(
                controller: _newCarFuelSearchCtrl,
                hintText: "Search fuel type...",
                onChanged: (_) => setState(() {}),
              ),
              const SizedBox(height: 10),
              if (_newCarFuelMasters.isEmpty)
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: context.inputBg,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: context.borderColor),
                  ),
                  child: Row(
                    children: [
                      const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                      const SizedBox(width: 10),
                      Text(
                        "Loading fuel types from server...",
                        style: GoogleFonts.poppins(
                            fontSize: 12, color: context.textMuted),
                      ),
                    ],
                  ),
                )
              else
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: filteredFuels.map((fuel) {
                    final fId = fuel['id'] ?? '';
                    final fName = fuel['name'] ?? 'Fuel';
                    final isSelected = _selectedNewCarFuelIds.contains(fId);
                    return FilterChip(
                      selected: isSelected,
                      label: Text(
                        fName,
                        style: GoogleFonts.poppins(
                          fontSize: 12,
                          fontWeight:
                              isSelected ? FontWeight.w600 : FontWeight.w500,
                          color: isSelected
                              ? Colors.white
                              : context.textPrimary,
                        ),
                      ),
                      selectedColor: const Color(0xFF00A3FF),
                      checkmarkColor: Colors.white,
                      backgroundColor: context.inputBg,
                      side: BorderSide(
                        color: isSelected
                            ? const Color(0xFF00A3FF)
                            : context.borderColor,
                      ),
                      onSelected: (val) => _toggleNewCarFuelMaster(fId, val),
                    );
                  }).toList(),
                ),
              if (showStepError && !hasValidVariant)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(
                    _getNewCarFuelVariantsError() ??
                        "Please select at least 1 fuel type and enter variant name & numeric price.",
                    style: GoogleFonts.poppins(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: const Color(0xFFDC2626),
                    ),
                  ),
                ),
            ],
          ),
        ),
        if (_selectedNewCarFuelIds.isNotEmpty)
          _buildStepCard(
            title: "Fuel Variants & Ex-Showroom Pricing *",
            subtitle:
                "Add variants, mileage, ex-showroom price, insurance & auto TCS",
            icon: Icons.layers_outlined,
            child: Column(
              children: _selectedNewCarFuelIds.map((ftId) {
                final fuel = _newCarFuelMasters.firstWhere(
                  (f) => f['id'] == ftId,
                  orElse: () => {
                    'id': ftId,
                    'name': 'Fuel #$ftId',
                    'mileage_unit': 'Km/L',
                  },
                );
                final fuelName = fuel['name'] ?? 'Fuel';
                final unit = fuel['mileage_unit'] ?? 'Km/L';
                final mileageCtrl = _newCarFuelMileageCtrls.putIfAbsent(
                    ftId, () => TextEditingController());
                final rows = _newCarVariantsByFuel.putIfAbsent(
                    ftId, () => [_NewCarVariantRow()]);

                return Container(
                  margin: const EdgeInsets.only(bottom: 14),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: context.inputBg,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: context.borderColor),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: const Color(0xFF00A3FF)
                                  .withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              fuelName,
                              style: GoogleFonts.poppins(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                                color: const Color(0xFF0284C7),
                              ),
                            ),
                          ),
                          const Spacer(),
                          TextButton.icon(
                            onPressed: () => _addNewCarVariantRow(ftId),
                            icon: const Icon(Icons.add_circle_outline,
                                size: 16),
                            label: Text(
                              "Add Variant",
                              style: GoogleFonts.poppins(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      _buildLabel("Mileage ($unit)"),
                      const SizedBox(height: 4),
                      _buildTextField(
                        controller: mileageCtrl,
                        hintText: "e.g. 20.5",
                        suffixText: unit,
                        keyboardType: const TextInputType.numberWithOptions(
                            decimal: true),
                        inputFormatters: [
                          FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
                        ],
                      ),
                      const SizedBox(height: 12),
                      ...List.generate(rows.length, (idx) {
                        final row = rows[idx];
                        return Container(
                          margin: const EdgeInsets.only(bottom: 10),
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: context.cardBg,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: context.borderColor),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Text(
                                    "Variant ${idx + 1}",
                                    style: GoogleFonts.poppins(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w700,
                                      color: context.textSecondary,
                                    ),
                                  ),
                                  const Spacer(),
                                  if (rows.length > 1)
                                    InkWell(
                                      onTap: () =>
                                          _removeNewCarVariantRow(ftId, idx),
                                      child: const Icon(
                                        Icons.delete_outline_rounded,
                                        size: 18,
                                        color: Color(0xFFEF4444),
                                      ),
                                    ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              _buildLabel("Variant Name *"),
                              const SizedBox(height: 4),
                              _buildTextField(
                                controller: row.nameCtrl,
                                hintText: "e.g. LXi, VXi, ZXi+",
                                hasError: showStepError &&
                                    row.nameCtrl.text.trim().isEmpty,
                                onChanged: (_) {
                                  if (showStepError) setState(() {});
                                },
                              ),
                              const SizedBox(height: 10),
                              Row(
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        _buildLabel("Ex-Showroom Price (₹) *"),
                                        const SizedBox(height: 4),
                                        _buildTextField(
                                          controller: row.priceCtrl,
                                          hintText: "e.g. 850000",
                                          keyboardType: const TextInputType
                                              .numberWithOptions(
                                              decimal: true),
                                          inputFormatters: [
                                            FilteringTextInputFormatter.allow(
                                                RegExp(r'[0-9.]')),
                                          ],
                                          hasError: showStepError &&
                                              (double.tryParse(row
                                                          .priceCtrl.text
                                                          .replaceAll(',', '')
                                                          .trim()) ??
                                                      0) <=
                                                  0,
                                          onChanged: (_) {
                                            _recalculateVariantTcs(row);
                                            if (showStepError) setState(() {});
                                          },
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        _buildLabel("Insurance (₹)"),
                                        const SizedBox(height: 4),
                                        _buildTextField(
                                          controller: row.insuranceCtrl,
                                          hintText: "e.g. 35000",
                                          keyboardType: const TextInputType
                                              .numberWithOptions(
                                              decimal: true),
                                          inputFormatters: [
                                            FilteringTextInputFormatter.allow(
                                                RegExp(r'[0-9.]')),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 10),
                              _buildLabel("TCS Amount (₹ Auto)"),
                              const SizedBox(height: 4),
                              _buildTextField(
                                controller: row.tcsCtrl,
                                hintText: "Auto-calculated if applicable",
                                readOnly: true,
                              ),
                            ],
                          ),
                        );
                      }),
                    ],
                  ),
                );
              }).toList(),
            ),
          ),
      ],
    );
  }

  Widget _buildNewCarTechSpecsCard() {
    final specSearch = _newCarSpecSearchCtrl.text.trim().toLowerCase();
    final filteredSpecs = _newCarTechSpecMasters.where((s) {
      if (specSearch.isEmpty) return true;
      return (s['name'] ?? '').toLowerCase().contains(specSearch);
    }).toList();

    return _buildStepCard(
      title: "Technical Specifications",
      subtitle: "Select specs and fill their exact values for New Car",
      icon: Icons.miscellaneous_services_outlined,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildTextField(
            controller: _newCarSpecSearchCtrl,
            hintText: "Search technical specification...",
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 10),
          if (_newCarTechSpecMasters.isEmpty)
            Text(
              "No technical specifications configured.",
              style:
                  GoogleFonts.poppins(fontSize: 12, color: context.textMuted),
            )
          else
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: filteredSpecs.map((spec) {
                final sId = spec['id'] ?? '';
                final sName = spec['name'] ?? 'Spec';
                final isSelected = _selectedNewCarSpecIds.contains(sId);
                return FilterChip(
                  selected: isSelected,
                  label: Text(
                    sName,
                    style: GoogleFonts.poppins(
                      fontSize: 11.5,
                      fontWeight:
                          isSelected ? FontWeight.w600 : FontWeight.w500,
                      color: isSelected ? Colors.white : context.textPrimary,
                    ),
                  ),
                  selectedColor: const Color(0xFF10B981),
                  checkmarkColor: Colors.white,
                  backgroundColor: context.inputBg,
                  side: BorderSide(
                    color: isSelected
                        ? const Color(0xFF10B981)
                        : context.borderColor,
                  ),
                  onSelected: (val) => _toggleNewCarSpec(sId, val),
                );
              }).toList(),
            ),
          if (_selectedNewCarSpecIds.isNotEmpty) ...[
            const SizedBox(height: 14),
            Divider(color: context.borderColor),
            const SizedBox(height: 10),
            ..._selectedNewCarSpecIds.map((specId) {
              final spec = _newCarTechSpecMasters.firstWhere(
                (s) => s['id'] == specId,
                orElse: () => {'id': specId, 'name': 'Spec #$specId'},
              );
              final ctrl = _newCarSpecValueCtrls.putIfAbsent(
                  specId, () => TextEditingController());
              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildLabel(spec['name'] ?? 'Spec'),
                    const SizedBox(height: 4),
                    _buildTextField(
                      controller: ctrl,
                      hintText: "Enter ${spec['name'] ?? 'value'}...",
                    ),
                  ],
                ),
              );
            }),
          ],
        ],
      ),
    );
  }

  Widget _buildNewCarVariantsSummaryCard() {
    int totalVariants = 0;
    for (final ftId in _selectedNewCarFuelIds) {
      totalVariants += _newCarVariantsByFuel[ftId]?.length ?? 0;
    }
    return _buildStepCard(
      title: "New Car Fuel Variants Summary",
      subtitle:
          "${_selectedNewCarFuelIds.length} Fuel Type(s) • $totalVariants Variant(s) configured",
      icon: Icons.currency_rupee_rounded,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (totalVariants == 0)
            Text(
              "No fuel variants added yet. Go to Step 2 (Variants) to configure pricing.",
              style: GoogleFonts.poppins(
                fontSize: 12,
                color: const Color(0xFFDC2626),
              ),
            )
          else
            ..._selectedNewCarFuelIds.map((ftId) {
              final fuel = _newCarFuelMasters.firstWhere(
                (f) => f['id'] == ftId,
                orElse: () => {'name': 'Fuel #$ftId'},
              );
              final rows = _newCarVariantsByFuel[ftId] ?? const [];
              return Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: rows.map((r) {
                    final nm = r.nameCtrl.text.trim().isEmpty
                        ? 'Unnamed'
                        : r.nameCtrl.text.trim();
                    final pr = r.priceCtrl.text.trim();
                    return Chip(
                      label: Text(
                        "${fuel['name']} • $nm (₹$pr)",
                        style: GoogleFonts.poppins(fontSize: 11.5),
                      ),
                    );
                  }).toList(),
                ),
              );
            }),
          const SizedBox(height: 6),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton.icon(
              onPressed: () {
                setState(() => _currentStep = 1);
                _scrollToTop();
              },
              icon: const Icon(Icons.edit_outlined, size: 15),
              label: const Text("Edit Variants"),
            ),
          ),
        ],
      ),
    );
  }
}
