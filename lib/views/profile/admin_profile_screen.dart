import 'dart:io';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_colors.dart';
import '../../models/admin_profile_model.dart';
import '../../viewmodels/administrators_viewmodel.dart';
import '../../viewmodels/auth_viewmodel.dart';
import '../../viewmodels/profile_viewmodel.dart';
import '../../viewmodels/theme_viewmodel.dart';
import '../widgets/app_date_picker_theme.dart';
import '../widgets/custom_back_button.dart';

class AdminProfileScreen extends StatefulWidget {
  const AdminProfileScreen({super.key});

  @override
  State<AdminProfileScreen> createState() => _AdminProfileScreenState();
}

class _AdminProfileScreenState extends State<AdminProfileScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  // Edit Profile Form Controllers
  final _editFormKey = GlobalKey<FormState>();
  late TextEditingController _nameController;
  late TextEditingController _phoneController;
  late TextEditingController _altPhoneController;
  late TextEditingController _dobController;
  String _selectedGender = "Male";
  String? _selectedImagePath;

  // Change Password Form Controllers
  final _passwordFormKey = GlobalKey<FormState>();
  late TextEditingController _currentPassController;
  late TextEditingController _newPassController;
  late TextEditingController _confirmPassController;
  bool _obscureCurrent = true;
  bool _obscureNew = true;
  bool _obscureConfirm = true;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);

    _nameController = TextEditingController();
    _phoneController = TextEditingController();
    _altPhoneController = TextEditingController();
    _dobController = TextEditingController();

    _currentPassController = TextEditingController();
    _newPassController = TextEditingController();
    _confirmPassController = TextEditingController();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadData();
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    _nameController.dispose();
    _phoneController.dispose();
    _altPhoneController.dispose();
    _dobController.dispose();
    _currentPassController.dispose();
    _newPassController.dispose();
    _confirmPassController.dispose();
    super.dispose();
  }

  void _loadData() async {
    final profileVM = context.read<ProfileViewModel>();
    final authVM = context.read<AuthViewModel>();
    final success = await profileVM.fetchProfile();
    if (!mounted) return;
    if (success && profileVM.profile != null) {
      _populateEditForm(profileVM.profile!);
      if (profileVM.profile!.image != null &&
          profileVM.profile!.image!.trim().isNotEmpty) {
        await authVM.updateLocalProfile(avatarUrl: profileVM.profile!.image);
      }
    } else {
      // Fallback with AuthViewModel data if any
      _nameController.text = authVM.userName ?? "";
      _phoneController.text = authVM.userPhone ?? "";
    }
  }

  Future<void> _refreshProfileAndAvatar() async {
    final profileVM = context.read<ProfileViewModel>();
    final authVM = context.read<AuthViewModel>();
    await Future.wait([
      profileVM.fetchProfile(),
      authVM.fetchMe(),
    ]);
    if (!mounted) return;
    if (profileVM.profile != null) {
      _populateEditForm(profileVM.profile!);
      if (profileVM.profile!.image != null &&
          profileVM.profile!.image!.trim().isNotEmpty) {
        await authVM.updateLocalProfile(avatarUrl: profileVM.profile!.image);
      }
    }
  }

  String _formatDob(String? raw) {
    if (raw == null || raw.trim().isEmpty || raw == "null") {
      return "Not specified";
    }
    try {
      final parsed = DateTime.tryParse(raw);
      if (parsed != null) {
        return DateFormat("dd MMM yyyy").format(parsed.toLocal());
      }
    } catch (_) {}
    if (raw.contains('T')) {
      return raw.split('T').first;
    }
    return raw;
  }

  void _populateEditForm(AdminProfileModel profile) {
    _nameController.text = profile.fullName ?? profile.username ?? "";
    _phoneController.text = profile.phone ?? "";
    _altPhoneController.text = profile.altPhone ?? "";
    
    if (profile.dob != null && profile.dob!.isNotEmpty && profile.dob != "null") {
      try {
        final parsed = DateTime.tryParse(profile.dob!);
        if (parsed != null) {
          final local = parsed.toLocal();
          _dobController.text =
              "${local.year}-${local.month.toString().padLeft(2, '0')}-${local.day.toString().padLeft(2, '0')}";
        } else {
          _dobController.text = profile.dob!.contains('T')
              ? profile.dob!.split('T').first
              : profile.dob!;
        }
      } catch (_) {
        _dobController.text = profile.dob!;
      }
    } else {
      _dobController.text = "";
    }

    if (profile.gender != null &&
        (profile.gender == "Male" || profile.gender == "Female" || profile.gender == "Other")) {
      _selectedGender = profile.gender!;
    }
  }

  Future<void> _pickGalleryProfilePhoto() async {
    final picked = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      imageQuality: 85,
    );
    if (picked != null && mounted) {
      setState(() => _selectedImagePath = picked.path);
    }
  }

  void _saveProfile() async {
    if (!_editFormKey.currentState!.validate()) return;

    final profileVM = context.read<ProfileViewModel>();
    final authVM = context.read<AuthViewModel>();

    final success = await profileVM.updateProfile(
      fullName: _nameController.text.trim(),
      phone: _phoneController.text.trim(),
      altPhone: _altPhoneController.text.trim(),
      gender: _selectedGender,
      dob: _dobController.text.trim(),
      imagePath: _selectedImagePath,
    );

    if (!mounted) return;

    if (success) {
      setState(() {
        _selectedImagePath = null;
      });
      // Sync local AuthViewModel
      await authVM.updateLocalProfile(
        name: _nameController.text.trim(),
        phone: _phoneController.text.trim(),
        avatarUrl: profileVM.profile?.image,
      );
      await authVM.fetchMe();

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            profileVM.successMessage ?? "Profile updated successfully!",
            style: GoogleFonts.poppins(),
          ),
          backgroundColor: const Color(0xFF10B981),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            profileVM.errorMessage ?? "Failed to update profile.",
            style: GoogleFonts.poppins(),
          ),
          backgroundColor: Colors.redAccent,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  void _changePassword() async {
    if (!_passwordFormKey.currentState!.validate()) return;

    final profileVM = context.read<ProfileViewModel>();

    final success = await profileVM.changePassword(
      currentPassword: _currentPassController.text,
      newPassword: _newPassController.text,
      newPasswordConfirmation: _confirmPassController.text,
    );

    if (!mounted) return;

    if (success) {
      _currentPassController.clear();
      _newPassController.clear();
      _confirmPassController.clear();

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            profileVM.successMessage ?? "Password changed successfully!",
            style: GoogleFonts.poppins(),
          ),
          backgroundColor: const Color(0xFF10B981),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            profileVM.errorMessage ?? "Failed to change password.",
            style: GoogleFonts.poppins(),
          ),
          backgroundColor: Colors.redAccent,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Future<void> _pickDate() async {
    DateTime initial = DateTime(1995, 1, 1);
    if (_dobController.text.isNotEmpty) {
      try {
        final parsed = DateTime.tryParse(_dobController.text);
        if (parsed != null && parsed.isBefore(DateTime.now())) {
          initial = parsed;
        }
      } catch (_) {}
    }

    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(1950),
      lastDate: DateTime.now(),
      builder: buildAppDatePickerTheme,
    );

    if (picked != null) {
      setState(() {
        _dobController.text =
            "${picked.year}-${picked.month.toString().padLeft(2, '0')}-${picked.day.toString().padLeft(2, '0')}";
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    context.watch<ThemeViewModel>();
    final profileVM = context.watch<ProfileViewModel>();
    final authVM = context.watch<AuthViewModel>();
    final profile = profileVM.profile;

    return Scaffold(
      backgroundColor: context.scaffoldBg,
      appBar: AppBar(
        title: Text(
          "Admin Profile & Security",
          style: GoogleFonts.poppins(
            fontWeight: FontWeight.w700,
            fontSize: 18,
            color: context.textPrimary,
          ),
        ),
        leading: const CustomBackButton(),
        backgroundColor: context.appBarBg,
        elevation: 0.5,
        actions: [
          IconButton(
            tooltip: "Refresh Profile",
            icon: Icon(Icons.refresh, color: context.accentBlue),
            onPressed: _refreshProfileAndAvatar,
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          labelColor: context.accentBlue,
          unselectedLabelColor: context.textMuted,
          indicatorColor: context.accentBlue,
          indicatorWeight: 3,
          labelStyle: GoogleFonts.poppins(
            fontWeight: FontWeight.w600,
            fontSize: 13,
          ),
          tabs: const [
            Tab(icon: Icon(Icons.person_outline, size: 20), text: "Overview"),
            Tab(icon: Icon(Icons.edit_outlined, size: 20), text: "Edit Profile"),
            Tab(icon: Icon(Icons.lock_reset, size: 20), text: "Security"),
          ],
        ),
      ),
      body: profileVM.isLoading
          ? const Center(
              child: CircularProgressIndicator(color: Color(0xFF003366)),
            )
          : RefreshIndicator(
              color: const Color(0xFF003366),
              onRefresh: _refreshProfileAndAvatar,
              child: TabBarView(
                controller: _tabController,
                children: [
                  _buildOverviewTab(profile, authVM),
                  _buildEditProfileTab(profileVM),
                  _buildSecurityTab(profileVM),
                ],
              ),
            ),
    );
  }

  // TAB 1: OVERVIEW & DETAILS
  Widget _buildOverviewTab(AdminProfileModel? profile, AuthViewModel authVM) {
    final displayName = profile?.fullName ?? authVM.userName ?? "Admin User";
    final email = profile?.email ?? authVM.userEmail ?? "admin@gmail.com";
    final phone = profile?.phone ?? authVM.userPhone ?? "Not specified";
    final roleName = profile?.role?.name ?? authVM.roleName ?? "Super Admin";
    final initial = displayName.isNotEmpty ? displayName[0].toUpperCase() : "A";
    final imageUrl = profile != null ? profile.image : authVM.avatarUrl;

    return SingleChildScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Hero Profile Banner
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF003366), Color(0xFF0055AA)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF003366).withOpacity(0.18),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 36,
                  backgroundColor: Colors.white,
                  backgroundImage:
                      imageUrl != null && imageUrl.startsWith('http')
                          ? NetworkImage(imageUrl)
                          : null,
                  onBackgroundImageError:
                      imageUrl != null && imageUrl.startsWith('http')
                          ? (_, __) {}
                          : null,
                  child: (imageUrl == null || !imageUrl.startsWith('http'))
                      ? Text(
                          initial,
                          style: GoogleFonts.poppins(
                            fontSize: 30,
                            fontWeight: FontWeight.bold,
                            color: const Color(0xFF003366),
                          ),
                        )
                      : null,
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        displayName,
                        style: GoogleFonts.poppins(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        email,
                        style: GoogleFonts.poppins(
                          fontSize: 12,
                          color: Colors.white.withOpacity(0.85),
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 3),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.2),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          roleName,
                          style: GoogleFonts.poppins(
                            fontSize: 11,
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
          const SizedBox(height: 20),

          // Details List
          Text(
            "Account Information",
            style: GoogleFonts.poppins(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: context.textPrimary,
            ),
          ),
          const SizedBox(height: 10),
          Container(
            decoration: BoxDecoration(
              color: context.cardBg,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: context.borderColor),
            ),
            child: Column(
              children: [
                _buildInfoTile(
                    Icons.badge_outlined, "Username", profile?.username ?? "N/A"),
                Divider(height: 1, indent: 56, color: context.borderColor),
                _buildInfoTile(
                    Icons.email_outlined, "Email Address", email),
                Divider(height: 1, indent: 56, color: context.borderColor),
                _buildInfoTile(
                    Icons.phone_outlined, "Phone Number", phone),
                Divider(height: 1, indent: 56, color: context.borderColor),
                _buildInfoTile(
                    Icons.phone_iphone, "Alt Phone", profile?.altPhone ?? "None"),
                Divider(height: 1, indent: 56, color: context.borderColor),
                _buildInfoTile(
                    Icons.person_pin_outlined, "Gender", profile?.gender ?? "Not specified"),
                Divider(height: 1, indent: 56, color: context.borderColor),
                _buildInfoTile(
                    Icons.cake_outlined, "Date of Birth", _formatDob(profile?.dob)),
                Divider(height: 1, indent: 56, color: context.borderColor),
                _buildInfoTile(
                    Icons.security, "Role Code", profile?.role?.code ?? "SA"),
              ],
            ),
          ),
          const SizedBox(height: 20),
        ],
      ),
    );
  }

  Widget _buildInfoTile(IconData icon, String title, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          Icon(icon, size: 20, color: context.accentBlue),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: GoogleFonts.poppins(
                    fontSize: 11,
                    color: context.textMuted,
                  ),
                ),
                Text(
                  value,
                  style: GoogleFonts.poppins(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: context.textPrimary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // TAB 2: EDIT PROFILE FORM (POST /profile/update)
  Widget _buildEditProfileTab(ProfileViewModel profileVM) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Form(
        key: _editFormKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: context.cardBg,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: context.borderColor),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    "Update Personal Details",
                    style: GoogleFonts.poppins(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: context.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    "Edit your basic info below. All changes will be updated live on the server via multipart sync.",
                    style: GoogleFonts.poppins(
                      fontSize: 12,
                      color: context.textMuted,
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Profile Photo Picker Row
                  Builder(
                    builder: (ctx) {
                      final currentImage = profileVM.profile != null
                          ? profileVM.profile!.image
                          : context.read<AuthViewModel>().avatarUrl;
                      final hasLocal = _selectedImagePath != null &&
                          _selectedImagePath!.isNotEmpty;
                      final hasRemote = !hasLocal &&
                          currentImage != null &&
                          currentImage.startsWith('http');
                      final displayName = _nameController.text.trim();
                      final initial = displayName.isNotEmpty
                          ? displayName[0].toUpperCase()
                          : "A";
                      return Center(
                        child: GestureDetector(
                            onTap: _pickGalleryProfilePhoto,
                            child: Stack(
                              children: [
                                ClipOval(
                                  child: Transform.scale(
                                    scale: (hasLocal || hasRemote) ? 1.35 : 1.0,
                                    child: CircleAvatar(
                                      radius: 44,
                                      backgroundColor: const Color(0xFF003366),
                                      backgroundImage: hasLocal
                                          ? FileImage(File(_selectedImagePath!))
                                          : (hasRemote
                                              ? NetworkImage(currentImage)
                                                  as ImageProvider
                                              : null),
                                      child: (!hasLocal && !hasRemote)
                                          ? Text(
                                              initial,
                                              style: GoogleFonts.poppins(
                                                fontSize: 24,
                                                fontWeight: FontWeight.bold,
                                                color: Colors.white,
                                              ),
                                            )
                                          : null,
                                    ),
                                  ),
                                ),
                                Positioned(
                                  right: 0,
                                  bottom: 0,
                                  child: Container(
                                    padding: const EdgeInsets.all(4),
                                    decoration: BoxDecoration(
                                      color: Colors.white,
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                        color: const Color(0xFF003366),
                                        width: 1.2,
                                      ),
                                    ),
                                    child: const Icon(
                                      Icons.camera_alt,
                                      size: 11,
                                      color: Color(0xFF003366),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                      );
                    },
                  ),
                  const SizedBox(height: 18),

                  // Full Name
                  Text(
                    "Full Name *",
                    style: GoogleFonts.poppins(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: context.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  TextFormField(
                    controller: _nameController,
                    style: GoogleFonts.poppins(fontSize: 13, color: context.textPrimary),
                    decoration: _inputDecoration(
                      hint: "Enter your full name",
                      icon: Icons.person_outline,
                    ),
                    validator: (v) =>
                        v == null || v.trim().isEmpty ? "Full name is required" : null,
                  ),
                  const SizedBox(height: 14),

                  // User Name (Read-only)
                  Text(
                    "User Name",
                    style: GoogleFonts.poppins(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: context.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Builder(
                    builder: (ctx) {
                      final adminVm = ctx.watch<AdministratorsViewModel>();
                      final uname = adminVm.isImpersonating
                          ? (adminVm.impersonatedAdmin?.username ?? '')
                          : (ctx.read<AuthViewModel>().userName ?? '');
                      return TextFormField(
                        key: ValueKey('uname_$uname'),
                        initialValue: uname,
                        readOnly: true,
                        enabled: false,
                        style: GoogleFonts.poppins(
                            fontSize: 13, color: context.textPrimary),
                        decoration: _inputDecoration(
                          hint: "User Name",
                          icon: Icons.alternate_email_rounded,
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 14),

                  // Phone Number
                  Text(
                    "Phone Number *",
                    style: GoogleFonts.poppins(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: context.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  TextFormField(
                    controller: _phoneController,
                    keyboardType: TextInputType.phone,
                    style: GoogleFonts.poppins(fontSize: 13, color: context.textPrimary),
                    decoration: _inputDecoration(
                      hint: "Enter phone number",
                      icon: Icons.phone_outlined,
                    ),
                    validator: (v) =>
                        v == null || v.trim().isEmpty ? "Phone number is required" : null,
                  ),
                  const SizedBox(height: 14),

                  // Alternate Phone
                  Text(
                    "Alternate Phone",
                    style: GoogleFonts.poppins(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: context.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  TextFormField(
                    controller: _altPhoneController,
                    keyboardType: TextInputType.phone,
                    style: GoogleFonts.poppins(fontSize: 13, color: context.textPrimary),
                    decoration: _inputDecoration(
                      hint: "Enter alternate phone (optional)",
                      icon: Icons.phone_iphone,
                    ),
                  ),
                  const SizedBox(height: 14),

                  // Gender Selection
                  Text(
                    "Gender",
                    style: GoogleFonts.poppins(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: context.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  DropdownButtonFormField<String>(
                    initialValue: _selectedGender,
                    dropdownColor: context.cardBg,
                    style: GoogleFonts.poppins(fontSize: 13, color: context.textPrimary),
                    decoration: _inputDecoration(
                      hint: "Select Gender",
                      icon: Icons.wc,
                    ),
                    items: ["Male", "Female", "Other"]
                        .map((g) => DropdownMenuItem(value: g, child: Text(g)))
                        .toList(),
                    onChanged: (val) {
                      if (val != null) setState(() => _selectedGender = val);
                    },
                  ),
                  const SizedBox(height: 14),

                  // Date of Birth
                  Text(
                    "Date of Birth (YYYY-MM-DD)",
                    style: GoogleFonts.poppins(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: context.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  TextFormField(
                    controller: _dobController,
                    readOnly: true,
                    onTap: _pickDate,
                    style: GoogleFonts.poppins(fontSize: 13, color: context.textPrimary),
                    decoration: _inputDecoration(
                      hint: "Select DOB",
                      icon: Icons.calendar_today_outlined,
                    ),
                  ),
                  const SizedBox(height: 24),

                  // Save Profile Button
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: ElevatedButton(
                      onPressed: profileVM.isUpdating ? null : _saveProfile,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF003366),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                        elevation: 1,
                      ),
                      child: profileVM.isUpdating
                          ? const SizedBox(
                              height: 20,
                              width: 20,
                              child: CircularProgressIndicator(
                                color: Colors.white,
                                strokeWidth: 2,
                              ),
                            )
                          : Text(
                              "Save Profile Changes",
                              style: GoogleFonts.poppins(
                                fontWeight: FontWeight.w600,
                                fontSize: 14,
                                color: Colors.white,
                              ),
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

  // TAB 3: SECURITY / CHANGE PASSWORD (POST /profile/change-password)
  Widget _buildSecurityTab(ProfileViewModel profileVM) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Form(
        key: _passwordFormKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: context.cardBg,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: context.borderColor),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.shield_outlined,
                          color: context.accentBlue, size: 22),
                      const SizedBox(width: 8),
                      Text(
                        "Change Admin Password",
                        style: GoogleFonts.poppins(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: context.textPrimary,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    "Your new password must be at least 6 characters long and match confirmation.",
                    style: GoogleFonts.poppins(
                      fontSize: 12,
                      color: context.textMuted,
                    ),
                  ),
                  const SizedBox(height: 20),

                  // Current Password
                  Text(
                    "Current Password *",
                    style: GoogleFonts.poppins(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: context.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  TextFormField(
                    controller: _currentPassController,
                    obscureText: _obscureCurrent,
                    style: GoogleFonts.poppins(fontSize: 13, color: context.textPrimary),
                    decoration: _passwordInputDecoration(
                      hint: "Enter your existing password",
                      isObscured: _obscureCurrent,
                      onToggle: () =>
                          setState(() => _obscureCurrent = !_obscureCurrent),
                    ),
                    validator: (v) => v == null || v.isEmpty
                        ? "Current password is required"
                        : null,
                  ),
                  const SizedBox(height: 14),

                  // New Password
                  Text(
                    "New Password *",
                    style: GoogleFonts.poppins(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: context.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  TextFormField(
                    controller: _newPassController,
                    obscureText: _obscureNew,
                    style: GoogleFonts.poppins(fontSize: 13, color: context.textPrimary),
                    decoration: _passwordInputDecoration(
                      hint: "Enter new password (min 6 chars)",
                      isObscured: _obscureNew,
                      onToggle: () => setState(() => _obscureNew = !_obscureNew),
                    ),
                    validator: (v) {
                      if (v == null || v.isEmpty) {
                        return "New password is required";
                      }
                      if (v.length < 6) {
                        return "Password must be at least 6 characters";
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 14),

                  // Confirm New Password
                  Text(
                    "Confirm New Password *",
                    style: GoogleFonts.poppins(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: context.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  TextFormField(
                    controller: _confirmPassController,
                    obscureText: _obscureConfirm,
                    style: GoogleFonts.poppins(fontSize: 13, color: context.textPrimary),
                    decoration: _passwordInputDecoration(
                      hint: "Re-enter new password",
                      isObscured: _obscureConfirm,
                      onToggle: () =>
                          setState(() => _obscureConfirm = !_obscureConfirm),
                    ),
                    validator: (v) {
                      if (v == null || v.isEmpty) {
                        return "Confirmation is required";
                      }
                      if (v != _newPassController.text) {
                        return "Passwords do not match";
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 24),

                  // Submit Button
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: ElevatedButton(
                      onPressed:
                          profileVM.isChangingPassword ? null : _changePassword,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF003366),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                        elevation: 1,
                      ),
                      child: profileVM.isChangingPassword
                          ? const SizedBox(
                              height: 20,
                              width: 20,
                              child: CircularProgressIndicator(
                                color: Colors.white,
                                strokeWidth: 2,
                              ),
                            )
                          : Text(
                              "Update Password",
                              style: GoogleFonts.poppins(
                                fontWeight: FontWeight.w600,
                                fontSize: 14,
                                color: Colors.white,
                              ),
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

  InputDecoration _inputDecoration({required String hint, required IconData icon}) {
    return InputDecoration(
      hintText: hint,
      hintStyle: GoogleFonts.poppins(fontSize: 13, color: context.textMuted),
      prefixIcon: Icon(icon, color: context.accentBlue, size: 20),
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

  InputDecoration _passwordInputDecoration({
    required String hint,
    required bool isObscured,
    required VoidCallback onToggle,
  }) {
    return InputDecoration(
      hintText: hint,
      hintStyle: GoogleFonts.poppins(fontSize: 13, color: context.textMuted),
      prefixIcon: Icon(Icons.lock_outline, color: context.accentBlue, size: 20),
      suffixIcon: IconButton(
        icon: Icon(
          isObscured ? Icons.visibility_off : Icons.visibility,
          color: context.textMuted,
          size: 20,
        ),
        onPressed: onToggle,
      ),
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
}
