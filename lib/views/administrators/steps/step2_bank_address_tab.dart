import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../core/theme/app_colors.dart';
import '../../../models/administrator_meta_model.dart';
import '../components/admin_card_wrapper.dart';

class Step2BankAddressTab extends StatelessWidget {
  final TextEditingController ifscController;
  final bool ifscVerified;
  final void Function(String ifsc) onIfscChanged;
  final TextEditingController bankNameController;
  final TextEditingController branchController;
  final TextEditingController accountNumberController;

  final TextEditingController pincodeController;
  final void Function(String pincode) onPincodeChanged;
  final List<MetaStateOption> states;
  final MetaStateOption? selectedState;
  final void Function(MetaStateOption? state) onStateChanged;
  final TextEditingController cityController;
  final TextEditingController addressController;

  const Step2BankAddressTab({
    super.key,
    required this.ifscController,
    required this.ifscVerified,
    required this.onIfscChanged,
    required this.bankNameController,
    required this.branchController,
    required this.accountNumberController,
    required this.pincodeController,
    required this.onPincodeChanged,
    required this.states,
    required this.selectedState,
    required this.onStateChanged,
    required this.cityController,
    required this.addressController,
  });

  InputDecoration _inputDecoration(
      BuildContext context, String hint, IconData icon) {
    return InputDecoration(
      hintText: hint,
      hintStyle: GoogleFonts.poppins(fontSize: 12, color: context.textMuted),
      prefixIcon: Icon(icon, color: context.accentBlue, size: 18),
      filled: true,
      fillColor: context.inputBg,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(color: context.borderColor),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(color: context.borderColor),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(color: context.accentBlue, width: 1.5),
      ),
    );
  }

  Widget _buildFieldLabel(BuildContext context, String label) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Text(
        label,
        style: GoogleFonts.poppins(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: context.textSecondary,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          // Bank Details
          AdminCardWrapper(
            title: "Bank Details",
            subtitle: "Commission and disbursement bank account info",
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _buildFieldLabel(context, "IFSC Code"),
                  if (ifscVerified)
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                          color: context.isDark
                              ? const Color(0xFF064E3B).withValues(alpha: 0.45)
                              : const Color(0xFFECFDF5),
                          borderRadius: BorderRadius.circular(4)),
                      child: Row(
                        children: [
                          const Icon(Icons.check_circle,
                              size: 12, color: Color(0xFF10B981)),
                          const SizedBox(width: 4),
                          Text(
                            "Verified",
                            style: GoogleFonts.poppins(
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                              color: context.isDark
                                  ? const Color(0xFF6EE7B7)
                                  : const Color(0xFF065F46),
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
              TextFormField(
                controller: ifscController,
                textCapitalization: TextCapitalization.characters,
                onChanged: onIfscChanged,
                decoration:
                    _inputDecoration(context, "E.G. SBIN0001234", Icons.tag),
              ),
              const SizedBox(height: 12),
              _buildFieldLabel(context, "Bank Name"),
              TextFormField(
                controller: bankNameController,
                decoration: _inputDecoration(
                    context, "Bank Name", Icons.account_balance_outlined),
              ),
              const SizedBox(height: 12),
              _buildFieldLabel(context, "Branch Name"),
              TextFormField(
                controller: branchController,
                decoration: _inputDecoration(context, "Branch Name",
                    Icons.store_mall_directory_outlined),
              ),
              const SizedBox(height: 12),
              _buildFieldLabel(context, "Account Number"),
              TextFormField(
                controller: accountNumberController,
                keyboardType: TextInputType.number,
                decoration:
                    _inputDecoration(context, "Account Number", Icons.numbers),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Address Details
          AdminCardWrapper(
            title: "Address Details",
            subtitle: "State, city and street address",
            children: [
              _buildFieldLabel(context, "Pincode"),
              TextFormField(
                controller: pincodeController,
                keyboardType: TextInputType.number,
                onChanged: onPincodeChanged,
                decoration: _inputDecoration(
                    context, "e.g. 110001", Icons.pin_drop_outlined),
              ),
              const SizedBox(height: 12),
              _buildFieldLabel(context, "State"),
              DropdownButtonFormField<int?>(
                initialValue: (selectedState != null &&
                        states.any((s) => s.id == selectedState!.id))
                    ? selectedState!.id
                    : null,
                isExpanded: true,
                decoration: _inputDecoration(
                    context, "Select State", Icons.map_outlined),
                items: [
                  const DropdownMenuItem<int?>(
                    value: null,
                    child: Text("Select State",
                        style: TextStyle(color: Colors.grey),
                        overflow: TextOverflow.ellipsis),
                  ),
                  ...states.map((s) {
                    return DropdownMenuItem<int?>(
                      value: s.id,
                      child: Text(s.stateName,
                          overflow: TextOverflow.ellipsis, maxLines: 1),
                    );
                  }),
                ],
                onChanged: (val) {
                  if (val == null) {
                    onStateChanged(null);
                  } else {
                    try {
                      final found = states.firstWhere((s) => s.id == val);
                      onStateChanged(found);
                    } catch (_) {
                      onStateChanged(null);
                    }
                  }
                },
              ),
              const SizedBox(height: 12),
              _buildFieldLabel(context, "City / District"),
              TextFormField(
                controller: cityController,
                decoration: _inputDecoration(context, "Select or type City",
                    Icons.location_city_outlined),
              ),
              const SizedBox(height: 12),
              _buildFieldLabel(context, "Full Address"),
              TextFormField(
                controller: addressController,
                maxLines: 2,
                decoration: _inputDecoration(
                    context, "Enter full address", Icons.home_outlined),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
