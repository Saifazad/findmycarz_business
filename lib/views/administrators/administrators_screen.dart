import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/rbac_helper.dart';
import '../../models/administrator_model.dart';
import '../../viewmodels/admin_dashboard_viewmodel.dart';
import '../../viewmodels/administrators_viewmodel.dart';
import '../../viewmodels/theme_viewmodel.dart';
import '../widgets/crm_drawer.dart';
import '../widgets/custom_back_button.dart';
import '../dashboard/administrator_dashboard_screen.dart';
import 'add_administrator_screen.dart';

class AdministratorsScreen extends StatefulWidget {
  const AdministratorsScreen({super.key});

  @override
  State<AdministratorsScreen> createState() => _AdministratorsScreenState();
}

class _AdministratorsScreenState extends State<AdministratorsScreen> {
  final TextEditingController _searchController = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final vm = context.read<AdministratorsViewModel>();
      vm.fetchAdministrators();
      vm.fetchMetaOptions();
    });
  }

  void _onScroll() {
    if (_scrollController.hasClients) {
      final maxScroll = _scrollController.position.maxScrollExtent;
      final currentScroll = _scrollController.position.pixels;
      if (currentScroll >= maxScroll - 200) {
        context.read<AdministratorsViewModel>().loadNextPage();
      }
    }
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    context.watch<ThemeViewModel>();
    final vm = context.watch<AdministratorsViewModel>();
    final admins = vm.filteredAdministrators;

    return Scaffold(
      backgroundColor: context.scaffoldBg,
      appBar: AppBar(
        title: Text(
          "Administrators & Roles",
          style: GoogleFonts.poppins(
            fontWeight: FontWeight.w700,
            fontSize: 18,
            color: context.textPrimary,
          ),
        ),
        leading: const CustomBackButton(),
        backgroundColor: context.appBarBg,
        elevation: 0.5,
      ),
      drawer: const CrmDrawer(),
      body: RefreshIndicator(
        color: context.accentBlue,
        onRefresh: () async {
          await vm.fetchAdministrators(page: vm.currentPage);
          await vm.fetchMetaOptions();
        },
        child: Column(
          children: [
            // 0. Active Impersonation Ribbon (if Auto Login is active)
            if (vm.impersonatedAdmin != null)
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                color: const Color(0xFF0284C7),
                child: Row(
                  children: [
                    const Icon(Icons.vpn_key_rounded,
                        size: 16, color: Colors.white),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        "Logged in as @${vm.impersonatedAdmin!.username} (${vm.impersonatedAdmin!.role?.name ?? 'Staff'})",
                        style: GoogleFonts.poppins(
                            color: Colors.white,
                            fontSize: 11,
                            fontWeight: FontWeight.w600),
                      ),
                    ),
                    InkWell(
                      onTap: () {
                        vm.exitAutoLogin();
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                                "Exited auto-login mode. Returned to Super Admin view.",
                                style: GoogleFonts.poppins()),
                            backgroundColor: const Color(0xFF003366),
                            behavior: SnackBarBehavior.floating,
                          ),
                        );
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          "Exit Session",
                          style: GoogleFonts.poppins(
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                              color: const Color(0xFF0284C7)),
                        ),
                      ),
                    ),
                  ],
                ),
              ),

            // 1. Web CRM Mirror: Segmented "Approved" vs "UnApproved" Tabs
            Container(
              color: context.appBarBg,
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
              child: Container(
                decoration: BoxDecoration(
                  color: context.surfaceBg,
                  borderRadius: BorderRadius.circular(10),
                ),
                padding: const EdgeInsets.all(4),
                child: Row(
                  children: [
                    Expanded(
                      child: InkWell(
                        onTap: () {
                          vm.setMainTab("Approved");
                          vm.setStatusFilter("All");
                          if (_scrollController.hasClients) {
                            _scrollController.jumpTo(0);
                          }
                        },
                        borderRadius: BorderRadius.circular(8),
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          decoration: BoxDecoration(
                            color: vm.mainTab == "Approved"
                                ? context.cardBg
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(8),
                            boxShadow: vm.mainTab == "Approved"
                                ? [
                                    BoxShadow(
                                      color: Colors.black.withValues(
                                          alpha: context.isDark ? 0.25 : 0.06),
                                      blurRadius: 4,
                                      offset: const Offset(0, 1),
                                    ),
                                  ]
                                : null,
                          ),
                          child: Center(
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text(
                                    "Approved",
                                    style: GoogleFonts.poppins(
                                      fontSize: 13,
                                      fontWeight: vm.mainTab == "Approved"
                                          ? FontWeight.w700
                                          : FontWeight.w500,
                                      color: vm.mainTab == "Approved"
                                          ? context.accentBlue
                                          : context.textMuted,
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 6, vertical: 1),
                                    decoration: BoxDecoration(
                                      color: vm.mainTab == "Approved"
                                          ? (context.isDark
                                              ? const Color(0xFF3B82F6)
                                                  .withValues(alpha: 0.2)
                                              : const Color(0xFF003366)
                                                  .withValues(alpha: 0.1))
                                          : Colors.grey.withValues(alpha: 0.15),
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: Text(
                                      "${vm.approvedCount}",
                                      style: GoogleFonts.poppins(
                                        fontSize: 11,
                                        fontWeight: FontWeight.bold,
                                        color: vm.mainTab == "Approved"
                                            ? context.accentBlue
                                            : context.textMuted,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    Expanded(
                      child: InkWell(
                        onTap: () {
                          vm.setMainTab("UnApproved");
                          if (_scrollController.hasClients) {
                            _scrollController.jumpTo(0);
                          }
                        },
                        borderRadius: BorderRadius.circular(8),
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          decoration: BoxDecoration(
                            color: vm.mainTab == "UnApproved"
                                ? context.cardBg
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(8),
                            boxShadow: vm.mainTab == "UnApproved"
                                ? [
                                    BoxShadow(
                                      color: Colors.black.withValues(
                                          alpha: context.isDark ? 0.25 : 0.06),
                                      blurRadius: 4,
                                      offset: const Offset(0, 1),
                                    ),
                                  ]
                                : null,
                          ),
                          child: Center(
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text(
                                    "UnApproved",
                                    style: GoogleFonts.poppins(
                                      fontSize: 13,
                                      fontWeight: vm.mainTab == "UnApproved"
                                          ? FontWeight.w700
                                          : FontWeight.w500,
                                      color: vm.mainTab == "UnApproved"
                                          ? Colors.redAccent
                                          : context.textMuted,
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 6, vertical: 1),
                                    decoration: BoxDecoration(
                                      color: vm.mainTab == "UnApproved"
                                          ? Colors.redAccent
                                              .withValues(alpha: 0.15)
                                          : Colors.grey.withValues(alpha: 0.15),
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: Text(
                                      "${vm.unapprovedCount}",
                                      style: GoogleFonts.poppins(
                                        fontSize: 11,
                                        fontWeight: FontWeight.bold,
                                        color: vm.mainTab == "UnApproved"
                                            ? Colors.redAccent
                                            : context.textMuted,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // 2. Pending Notice (only for UnApproved Tab)
            if (vm.mainTab == "UnApproved")
              Container(
                color: context.appBarBg,
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: context.isDark
                        ? Colors.red.withValues(alpha: 0.14)
                        : const Color(0xFFFEF2F2),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: context.isDark
                          ? Colors.redAccent.withValues(alpha: 0.4)
                          : const Color(0xFFFCA5A5),
                    ),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.pending_actions_rounded,
                          size: 16, color: Color(0xFFDC2626)),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          "${vm.unapprovedCount} staff member(s) pending approval. Tap 'Approve' to activate CRM access.",
                          style: GoogleFonts.poppins(
                            fontSize: 11,
                            color: context.isDark
                                ? Colors.red.shade200
                                : const Color(0xFF991B1B),
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

            // 3. Search Field
            Container(
              color: context.appBarBg,
              padding: const EdgeInsets.fromLTRB(16, 6, 16, 12),
              child: TextField(
                controller: _searchController,
                onChanged: (val) => vm.setSearchQuery(val),
                onSubmitted: (_) => vm.fetchAdministrators(page: 1),
                style: GoogleFonts.poppins(
                    fontSize: 13, color: context.textPrimary),
                decoration: InputDecoration(
                  hintText: "Search staff by name, email, role or ID...",
                  hintStyle: GoogleFonts.poppins(
                      fontSize: 13, color: context.textMuted),
                  prefixIcon:
                      Icon(Icons.search, size: 20, color: context.accentBlue),
                  suffixIcon: _searchController.text.isNotEmpty
                      ? IconButton(
                          icon: Icon(Icons.clear,
                              size: 18, color: context.textMuted),
                          onPressed: () {
                            _searchController.clear();
                            vm.setSearchQuery("");
                          },
                        )
                      : null,
                  filled: true,
                  fillColor: context.inputBg,
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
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
                    borderSide:
                        BorderSide(color: context.accentBlue, width: 1.5),
                  ),
                ),
              ),
            ),
            Divider(height: 1, color: context.borderColor),

            // 3. Body List
            Expanded(
              child: vm.isLoading
                  ? Center(
                      child:
                          CircularProgressIndicator(color: context.accentBlue),
                    )
                  : admins.isEmpty
                      ? Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.person_off_outlined,
                                  size: 48, color: context.textMuted),
                              const SizedBox(height: 12),
                              Text(
                                "No administrators found",
                                style: GoogleFonts.poppins(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w600,
                                  color: context.textMuted,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                "Try adjusting your search or filters.",
                                style: GoogleFonts.poppins(
                                    fontSize: 12, color: context.textMuted),
                              ),
                            ],
                          ),
                        )
                      : ListView.separated(
                          controller: _scrollController,
                          padding: const EdgeInsets.fromLTRB(16, 16, 16, 80),
                          itemCount: admins.length + (vm.isLoadingMore ? 1 : 0),
                          separatorBuilder: (_, __) =>
                              const SizedBox(height: 12),
                          itemBuilder: (context, index) {
                            if (index == admins.length) {
                              return Padding(
                                padding:
                                    const EdgeInsets.symmetric(vertical: 20),
                                child: Center(
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const SizedBox(
                                        width: 18,
                                        height: 18,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          color: Color(0xFF003366),
                                        ),
                                      ),
                                      const SizedBox(width: 10),
                                      Text(
                                        "Loading more staff...",
                                        style: GoogleFonts.poppins(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w500,
                                          color: const Color(0xFF64748B),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            }
                            final admin = admins[index];
                            return _buildAdminCard(admin, index + 1);
                          },
                        ),
            ),
          ],
        ),
      ),
      floatingActionButton: RbacHelper.hasActionAccess(
              context, 'administrator', 'add',
              listen: true)
          ? FloatingActionButton.extended(
              backgroundColor: const Color(0xFF003366),
              icon: const Icon(Icons.person_add_alt_1_rounded,
                  color: Colors.white),
              label: Text(
                "Add Administrator",
                style: GoogleFonts.poppins(
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                  color: Colors.white,
                ),
              ),
              onPressed: () async {
                final res = await Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const AddAdministratorScreen(),
                  ),
                );
                if (res == true && context.mounted) {
                  context
                      .read<AdministratorsViewModel>()
                      .fetchAdministrators();
                }
              },
            )
          : null,
    );
  }

  Widget _buildAdminCard(AdministratorItem admin, int serialNumber) {
    final initial =
        admin.fullName.isNotEmpty ? admin.fullName[0].toUpperCase() : "A";
    final isUnapproved = admin.status == 2;
    final isActive = admin.status == 1;

    final Color badgeBg = isActive
        ? const Color(0xFF10B981).withValues(alpha: 0.12)
        : isUnapproved
            ? const Color(0xFFF59E0B).withValues(alpha: 0.15)
            : Colors.redAccent.withValues(alpha: 0.12);
    final Color badgeText = isActive
        ? const Color(0xFF059669)
        : isUnapproved
            ? const Color(0xFFD97706)
            : Colors.redAccent;
    final String badgeLabel = isUnapproved
        ? "UnApproved"
        : isActive
            ? "Active"
            : "Inactive";

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: context.cardBg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isUnapproved
              ? const Color(0xFFF59E0B).withValues(alpha: 0.4)
              : context.borderColor,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: context.isDark ? 0.22 : 0.02),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header Row
          Row(
            children: [
              Builder(
                builder: (_) {
                  final hasImage = admin.imageUrl != null &&
                      admin.imageUrl!.startsWith('http') &&
                      !admin.imageUrl!.contains('dummy-profile');
                  final bg = isUnapproved
                      ? const Color(0xFFD97706)
                      : const Color(0xFF003366);
                  final fallback = Container(
                    width: 44,
                    height: 44,
                    decoration:
                        BoxDecoration(color: bg, shape: BoxShape.circle),
                    alignment: Alignment.center,
                    child: Text(
                      initial,
                      style: GoogleFonts.poppins(
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                        fontSize: 16,
                      ),
                    ),
                  );
                  if (!hasImage) return fallback;
                  return ClipOval(
                    child: Image.network(
                      admin.imageUrl!,
                      width: 44,
                      height: 44,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => fallback,
                    ),
                  );
                },
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Text(
                            admin.fullName,
                            style: GoogleFonts.poppins(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: context.textPrimary,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 8, vertical: 3),
                              decoration: BoxDecoration(
                                color: context.isDark
                                    ? const Color(0xFF3B82F6)
                                        .withValues(alpha: 0.16)
                                    : const Color(0xFF003366)
                                        .withValues(alpha: 0.08),
                                borderRadius: BorderRadius.circular(5),
                                border: Border.all(
                                  color: context.accentBlue
                                      .withValues(alpha: 0.25),
                                ),
                              ),
                              child: Text(
                                "$serialNumber",
                                style: GoogleFonts.poppins(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w700,
                                  color: context.accentBlue,
                                ),
                              ),
                            ),
                            if (isUnapproved) ...[
                              const SizedBox(height: 4),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 7, vertical: 2),
                                decoration: BoxDecoration(
                                  color: badgeBg,
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                child: Text(
                                  badgeLabel,
                                  style: GoogleFonts.poppins(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w700,
                                    color: badgeText,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      admin.administratorId,
                      style: GoogleFonts.poppins(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: context.textSecondary,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Divider(height: 1, color: context.borderColor),
          const SizedBox(height: 10),

          // Role & Hierarchy
          Row(
            children: [
              Icon(Icons.badge_outlined, size: 16, color: context.accentBlue),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  admin.role?.name ?? "Staff Associate",
                  style: GoogleFonts.poppins(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: context.textPrimary,
                  ),
                ),
              ),
              if (RbacHelper.hasActionAccess(context, 'administrator', 'edit')) ...[
                const SizedBox(width: 8),
                // ✏️ Edit Action Button (inline with Role)
                InkWell(
                  onTap: () async {
                    final res = await Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) =>
                            AddAdministratorScreen(initialAdmin: admin),
                      ),
                    );
                    if (res == true && context.mounted) {
                      context
                          .read<AdministratorsViewModel>()
                          .fetchAdministrators();
                    }
                  },
                  borderRadius: BorderRadius.circular(6),
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: context.surfaceBg,
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(color: context.borderColor),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.edit_outlined,
                            size: 13.5, color: context.textPrimary),
                        const SizedBox(width: 4),
                        Text(
                          "Edit",
                          style: GoogleFonts.poppins(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                            color: context.textPrimary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ],
          ),

          if (admin.username.isNotEmpty) ...[
            const SizedBox(height: 8),
            Row(
              children: [
                Icon(Icons.person_outline,
                    size: 15.5, color: context.accentBlue),
                const SizedBox(width: 7),
                Expanded(
                  child: Text(
                    admin.username,
                    style: GoogleFonts.poppins(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: context.textPrimary,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ],

          if (admin.email != null && admin.email!.isNotEmpty) ...[
            SizedBox(height: admin.username.isNotEmpty ? 5 : 8),
            Row(
              children: [
                Icon(Icons.email_outlined,
                    size: 15.5, color: context.textSecondary),
                const SizedBox(width: 7),
                Expanded(
                  child: Text(
                    admin.email!,
                    style: GoogleFonts.poppins(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: context.textPrimary,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ],

          const SizedBox(height: 12),
          Divider(height: 1, color: context.borderColor),
          const SizedBox(height: 10),

          // Action Strip (Web CRM: Delete, Auto Login / Approve)
          if (RbacHelper.hasActionAccess(context, 'administrator', 'delete') ||
              RbacHelper.hasActionAccess(context, 'administrator', 'edit') ||
              RbacHelper.isEffectiveSuperAdmin(context))
          Row(
            children: [
              // 🗑️ Delete Action Button
              if (RbacHelper.hasActionAccess(
                  context, 'administrator', 'delete'))
              Expanded(
                child: InkWell(
                  onTap: () => _showDeleteConfirmation(context, admin),
                  borderRadius: BorderRadius.circular(6),
                  child: Container(
                    height: 34,
                    alignment: Alignment.center,
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    decoration: BoxDecoration(
                      color: context.isDark
                          ? Colors.redAccent.withValues(alpha: 0.14)
                          : Colors.red.shade50,
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(
                        color: context.isDark
                            ? Colors.redAccent.withValues(alpha: 0.4)
                            : Colors.red.shade200,
                      ),
                    ),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.delete_outline_rounded,
                              size: 14,
                              color: context.isDark
                                  ? Colors.red.shade300
                                  : Colors.red.shade600),
                          const SizedBox(width: 4),
                          Text(
                            "Delete",
                            style: GoogleFonts.poppins(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                              color: context.isDark
                                  ? Colors.red.shade300
                                  : Colors.red.shade700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              if (isUnapproved &&
                  RbacHelper.hasActionAccess(
                      context, 'administrator', 'edit')) ...[
                const SizedBox(width: 8),
                Expanded(
                  child: SizedBox(
                    height: 34,
                    child: ElevatedButton(
                      onPressed: () => _showApproveConfirmation(context, admin),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF10B981),
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        minimumSize: Size.zero,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(6)),
                      ),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.check_circle_outline_rounded,
                                size: 13, color: Colors.white),
                            const SizedBox(width: 4),
                            Text(
                              "Approve",
                              style: GoogleFonts.poppins(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                                color: Colors.white,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ] else if (!isUnapproved &&
                  RbacHelper.hasActionAccess(
                      context, 'administrator', 'status')) ...[
                const SizedBox(width: 8),
                Expanded(
                  child: InkWell(
                    borderRadius: BorderRadius.circular(6),
                    onTap: () async {
                      final actionWord = isActive ? "deactivate" : "activate";
                      final confirmed = await showDialog<bool>(
                        context: context,
                        builder: (dCtx) => AlertDialog(
                          backgroundColor: context.cardBg,
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14)),
                          title: Text(
                            "${isActive ? 'Deactivate' : 'Activate'} Staff?",
                            style: GoogleFonts.poppins(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: context.textPrimary,
                            ),
                          ),
                          content: Text(
                            "Are you sure you want to $actionWord ${admin.fullName}?",
                            style: GoogleFonts.poppins(
                                fontSize: 13, color: context.textSecondary),
                          ),
                          actions: [
                            TextButton(
                              onPressed: () => Navigator.pop(dCtx, false),
                              child: const Text("Cancel"),
                            ),
                            ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: isActive
                                    ? const Color(0xFFDC2626)
                                    : const Color(0xFF10B981),
                                foregroundColor: Colors.white,
                              ),
                              onPressed: () => Navigator.pop(dCtx, true),
                              child: Text(isActive ? "Deactivate" : "Activate"),
                            ),
                          ],
                        ),
                      );
                      if (confirmed != true || !context.mounted) return;
                      try {
                        final ok = await context
                            .read<AdministratorsViewModel>()
                            .toggleAdministratorStatus(admin.id);
                        if (!context.mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(ok
                                ? "${admin.fullName} status updated"
                                : "Failed to update status"),
                            backgroundColor: ok
                                ? const Color(0xFF10B981)
                                : const Color(0xFFEF4444),
                          ),
                        );
                      } catch (e) {
                        if (!context.mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                                e.toString().replaceFirst('Exception: ', '')),
                            backgroundColor: const Color(0xFFEF4444),
                          ),
                        );
                      }
                    },
                    child: Container(
                      height: 34,
                      alignment: Alignment.center,
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      decoration: BoxDecoration(
                        color: badgeBg,
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(
                          color: badgeText.withValues(alpha: 0.35),
                        ),
                      ),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              isActive
                                  ? Icons.check_circle_outline_rounded
                                  : Icons.cancel_outlined,
                              size: 13,
                              color: badgeText,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              badgeLabel,
                              style: GoogleFonts.poppins(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                                color: badgeText,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
              if (RbacHelper.isEffectiveSuperAdmin(context)) ...[
              const SizedBox(width: 8),
              Expanded(
                child: SizedBox(
                  height: 34,
                  child: ElevatedButton(
                    onPressed: () => _showAutoLoginConfirmation(context, admin),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF0284C7),
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(6)),
                    ),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.login_rounded,
                              size: 13, color: Colors.white),
                          const SizedBox(width: 4),
                          Text(
                            "Login",
                            style: GoogleFonts.poppins(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              ],
            ],
          ),
        ],
      ),
    );
  }

  void _showDeleteConfirmation(BuildContext context, AdministratorItem admin) {
    final messenger = ScaffoldMessenger.of(context);
    final vm = context.read<AdministratorsViewModel>();

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: ctx.cardBg,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        titlePadding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
        contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
        actionsPadding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: ctx.isDark
                    ? Colors.red.withValues(alpha: 0.16)
                    : Colors.red.shade50,
                shape: BoxShape.circle,
              ),
              child: Icon(Icons.delete_forever_rounded,
                  color: Colors.red.shade400, size: 22),
            ),
            const SizedBox(width: 12),
            Text(
              "Delete Staff",
              style: GoogleFonts.poppins(
                fontWeight: FontWeight.bold,
                fontSize: 16,
                color: ctx.textPrimary,
              ),
            ),
          ],
        ),
        content: Text(
          "Are you sure you want to remove ${admin.fullName} (${admin.administratorId}) from administrators? This action cannot be undone.",
          style: GoogleFonts.poppins(
            fontSize: 13,
            color: ctx.textSecondary,
            height: 1.4,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(
              "Cancel",
              style: GoogleFonts.poppins(
                fontWeight: FontWeight.w600,
                color: ctx.textMuted,
              ),
            ),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(ctx);
              final success = await vm.deleteAdministrator(admin.id);
              messenger.showSnackBar(
                SnackBar(
                  content: Text(
                    success
                        ? "${admin.fullName} removed successfully"
                        : "Failed to delete administrator",
                    style: GoogleFonts.poppins(fontWeight: FontWeight.w500),
                  ),
                  backgroundColor:
                      success ? const Color(0xFF10B981) : Colors.redAccent,
                ),
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red.shade600,
              elevation: 0,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8)),
            ),
            child: Text(
              "Delete",
              style: GoogleFonts.poppins(
                fontWeight: FontWeight.w700,
                color: Colors.white,
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showApproveConfirmation(BuildContext context, AdministratorItem admin) {
    final messenger = ScaffoldMessenger.of(context);
    final vm = context.read<AdministratorsViewModel>();

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: ctx.cardBg,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        titlePadding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
        contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
        actionsPadding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: const Color(0xFF10B981).withValues(alpha: 0.12),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.verified_user_rounded,
                  color: Color(0xFF059669), size: 22),
            ),
            const SizedBox(width: 12),
            Text(
              "Approve Staff",
              style: GoogleFonts.poppins(
                fontWeight: FontWeight.bold,
                fontSize: 16,
                color: ctx.textPrimary,
              ),
            ),
          ],
        ),
        content: Text(
          "Do you want to approve ${admin.fullName} (${admin.administratorId})? They will be granted Active Administrator status.",
          style: GoogleFonts.poppins(
            fontSize: 13,
            color: ctx.textSecondary,
            height: 1.4,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(
              "Cancel",
              style: GoogleFonts.poppins(
                fontWeight: FontWeight.w600,
                color: ctx.textMuted,
              ),
            ),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(ctx);
              final success = await vm.approveAdministrator(admin.id);
              messenger.showSnackBar(
                SnackBar(
                  content: Text(
                    success
                        ? "${admin.fullName} has been approved successfully! 🎉"
                        : "Failed to approve staff member",
                    style: GoogleFonts.poppins(fontWeight: FontWeight.w500),
                  ),
                  backgroundColor:
                      success ? const Color(0xFF10B981) : Colors.redAccent,
                ),
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF10B981),
              elevation: 0,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8)),
            ),
            child: Text(
              "Approve Now",
              style: GoogleFonts.poppins(
                fontWeight: FontWeight.w700,
                color: Colors.white,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _showAutoLoginConfirmation(
      BuildContext context, AdministratorItem admin) async {
    final messenger = ScaffoldMessenger.of(context);
    final vm = context.read<AdministratorsViewModel>();

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: ctx.cardBg,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        titlePadding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
        contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
        actionsPadding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: const Color(0xFF0284C7).withValues(alpha: 0.12),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.key_rounded,
                  color: Color(0xFF0284C7), size: 22),
            ),
            const SizedBox(width: 12),
            Text(
              "Auto Login",
              style: GoogleFonts.poppins(
                fontWeight: FontWeight.bold,
                fontSize: 16,
                color: ctx.textPrimary,
              ),
            ),
          ],
        ),
        content: Text(
          "Switch session and log in as ${admin.fullName} (@${admin.username})?\n\nYou can exit this session anytime from the banner at top of the screen.",
          style: GoogleFonts.poppins(
            fontSize: 13,
            color: ctx.textSecondary,
            height: 1.4,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(
              "Cancel",
              style: GoogleFonts.poppins(
                fontWeight: FontWeight.w600,
                color: ctx.textMuted,
              ),
            ),
          ),
          ElevatedButton(
            onPressed: () async {
              final rootNavigator = Navigator.of(context, rootNavigator: true);
              final pageNavigator = Navigator.of(context);
              final messenger = ScaffoldMessenger.of(context);

              Navigator.pop(ctx);

              // Show smooth loading dialog while permissions and details load
              showDialog(
                context: context,
                barrierDismissible: false,
                builder: (lctx) => Material(
                  type: MaterialType.transparency,
                  child: Center(
                    child: Container(
                      margin: const EdgeInsets.symmetric(horizontal: 40),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 24, vertical: 20),
                      decoration: BoxDecoration(
                        color: lctx.cardBg,
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black
                                .withValues(alpha: lctx.isDark ? 0.35 : 0.12),
                            blurRadius: 16,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const CircularProgressIndicator(
                            color: Color(0xFF0284C7),
                            strokeWidth: 3,
                          ),
                          const SizedBox(height: 16),
                          Text(
                            "Switching to ${admin.fullName}...",
                            textAlign: TextAlign.center,
                            style: GoogleFonts.poppins(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: lctx.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            "Loading assigned modules & permissions",
                            textAlign: TextAlign.center,
                            style: GoogleFonts.poppins(
                              fontSize: 11,
                              color: lctx.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );

              var loadingDismissed = false;
              var switched = false;
              try {
                switched = await vm.autoLogin(admin);
              } finally {
                if (!loadingDismissed && rootNavigator.mounted) {
                  rootNavigator.pop();
                  loadingDismissed = true;
                }
              }

              if (switched && pageNavigator.mounted) {
                pageNavigator.context
                    .read<AdminDashboardViewModel>()
                    .resetForNewSession();
                final targetRoute = MaterialPageRoute(
                  builder: (_) => AdministratorDashboardScreen(
                    isImpersonating: true,
                    impersonatedAdmin: admin,
                  ),
                );
                pageNavigator.pushAndRemoveUntil(
                  targetRoute,
                  (route) => route.isFirst,
                );
                messenger.showSnackBar(
                  SnackBar(
                    content: Text(
                      "Switched session to ${admin.fullName} (@${admin.username}) 🔑",
                      style: GoogleFonts.poppins(fontWeight: FontWeight.w500),
                    ),
                    backgroundColor: const Color(0xFF0284C7),
                  ),
                );
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF0284C7),
              elevation: 0,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8)),
            ),
            child: Text(
              "Login as Staff",
              style: GoogleFonts.poppins(
                fontWeight: FontWeight.w700,
                color: Colors.white,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
