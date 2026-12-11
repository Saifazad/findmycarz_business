import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../../viewmodels/admin_dashboard_viewmodel.dart';
import '../../viewmodels/auth_viewmodel.dart';
import '../../viewmodels/administrators_viewmodel.dart';
import '../../viewmodels/theme_viewmodel.dart';
import '../dashboard/admin_dashboard_screen.dart';
import '../dashboard/administrator_dashboard_screen.dart';
import '../administrators/administrators_screen.dart';
import '../cars/cars_screen.dart';
import '../cars/my_inventory_screen.dart';
import '../cars/owner_listed_cars_screen.dart';
import '../leads/leads_list_screen.dart';
import '../leads/insurance_leads_screen.dart';
import '../contact/contact_screen.dart';
import '../content_management/blogs_screen.dart';
import '../content_management/testimonials_screen.dart';
import '../content_management/car_loans_screen.dart';
import '../content_management/flash_news_screen.dart';
import '../payout/outward_payout_screen.dart';
import '../user_management/users_screen.dart';
import '../user_management/crm_role_hierarchy_screen.dart';
import '../profile/admin_profile_screen.dart';
import '../auth/login_screen.dart';

class CrmDrawer extends StatelessWidget {
  const CrmDrawer({super.key});

  Widget _buildSectionTitle(String title, bool isDark) {
    return Padding(
      padding: const EdgeInsets.only(left: 16, top: 16, bottom: 6),
      child: Text(
        title,
        style: GoogleFonts.poppins(
          fontSize: 11.5,
          fontWeight: FontWeight.w600,
          color: isDark ? const Color(0xFF64748B) : Colors.blueGrey.shade400,
          letterSpacing: 0.8,
        ),
      ),
    );
  }

  Widget _buildDrawerTile({
    required IconData icon,
    required String title,
    required bool isDark,
    required VoidCallback onTap,
    Widget? trailing,
  }) {
    return ListTile(
      leading: Icon(
        icon,
        color: isDark ? const Color(0xFF60A5FA) : const Color(0xFF003366),
      ),
      title: Text(
        title,
        style: GoogleFonts.poppins(
          fontSize: 13.5,
          fontWeight: FontWeight.w500,
          color: isDark ? const Color(0xFFCBD5E1) : const Color(0xFF1E293B),
        ),
      ),
      trailing: trailing,
      onTap: onTap,
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = context.watch<ThemeViewModel>().isDarkMode;
    final authVM = context.watch<AuthViewModel>();
    final adminVM = context.watch<AdministratorsViewModel>();

    final isImpersonating = adminVM.isImpersonating;
    final staffItem = adminVM.impersonatedAdmin;
    final activeAccess = isImpersonating
        ? (adminVM.impersonatedAdminModularAccess ??
            staffItem?.rawModularAccess)
        : authVM.modularAccess;

    bool hasAccess(String moduleKey) {
      if (!isImpersonating && authVM.isSuperAdmin) return true;
      return checkStaffPermission(activeAccess, moduleKey);
    }

    final bool canAccessCars = hasAccess("Cars");
    final bool canAccessInventory =
        (!isImpersonating && authVM.isSuperAdmin) || hasAccess("My Inventory");
    final bool canAccessOwnerCars = hasAccess("Owner Listed Cars");
    final bool canAccessLoans =
        hasAccess("Car Loans") || hasAccess("Loan Against Property");
    final bool canAccessInsurance = hasAccess("Insurance");
    final bool canAccessContact = hasAccess("Contact");
    final bool canAccessBlogs = hasAccess("Blogs");
    final bool canAccessCarLoansContent = hasAccess("Car Loans Content");
    final bool canAccessTestimonials = hasAccess("Testimonials");
    final bool canAccessUsers = hasAccess("Users");
    final bool canAccessAdmin = hasAccess("Administrator");

    final displayName = isImpersonating
        ? ((adminVM.impersonatedProfileName?.isNotEmpty ?? false)
            ? adminVM.impersonatedProfileName!
            : (staffItem?.fullName.trim() ?? ''))
        : (authVM.userName ?? '');
    final roleLabel = isImpersonating
        ? ((adminVM.impersonatedProfileRole?.isNotEmpty ?? false)
            ? adminVM.impersonatedProfileRole!
            : (staffItem?.role?.name ?? ''))
        : (authVM.roleName ?? '');
    final bool canAccessPayout = (isImpersonating || !authVM.isSuperAdmin) &&
        (hasAccess("Outward Payout") ||
            roleLabel.toLowerCase().contains('dealer'));
    final displaySubtitle = isImpersonating
        ? (roleLabel.isNotEmpty
            ? "Administrator • $roleLabel"
            : "Administrator")
        : (authVM.isSuperAdmin
            ? "Super Admin • Master Control"
            : (roleLabel.isNotEmpty
                ? "Administrator • $roleLabel"
                : "Administrator"));
    final avatarUrl = isImpersonating
        ? (adminVM.impersonatedProfileAvatar ?? staffItem?.imageUrl)
        : authVM.avatarUrl;
    final hasAvatar = avatarUrl != null &&
        avatarUrl.trim().isNotEmpty &&
        avatarUrl.trim().toLowerCase() != 'null';

    return Drawer(
      backgroundColor: isDark ? const Color(0xFF0F172A) : Colors.white,
      child: Container(
        color: isDark ? const Color(0xFF0F172A) : Colors.white,
        child: Column(
          children: [
            // Header
            UserAccountsDrawerHeader(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: isDark
                      ? const [Color(0xFF0F2744), Color(0xFF1E3A5F)]
                      : const [Color(0xFF003366), Color(0xFF0055AA)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
              currentAccountPicture: CircleAvatar(
                backgroundColor:
                    isDark ? const Color(0xFF1E293B) : Colors.white,
                child: hasAvatar
                    ? ClipOval(
                        child: Image.network(
                          avatarUrl,
                          width: 72,
                          height: 72,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => Text(
                            displayName.isNotEmpty
                                ? displayName[0].toUpperCase()
                                : "A",
                            style: GoogleFonts.poppins(
                              fontSize: 24,
                              fontWeight: FontWeight.bold,
                              color: isDark
                                  ? const Color(0xFF60A5FA)
                                  : const Color(0xFF003366),
                            ),
                          ),
                        ),
                      )
                    : Text(
                        displayName.isNotEmpty
                            ? displayName[0].toUpperCase()
                            : "A",
                        style: GoogleFonts.poppins(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                          color: isDark
                              ? const Color(0xFF60A5FA)
                              : const Color(0xFF003366),
                        ),
                      ),
              ),
              accountName: Text(
                displayName,
                style: GoogleFonts.poppins(
                  fontWeight: FontWeight.w600,
                  fontSize: 16,
                  color: Colors.white,
                ),
              ),
              accountEmail: Text(
                displaySubtitle,
                style: GoogleFonts.poppins(
                  fontSize: 12,
                  color: Colors.white70,
                ),
              ),
              onDetailsPressed: () {
                Navigator.pop(context);
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const AdminProfileScreen()),
                );
              },
            ),

            // Navigation Items
            Expanded(
              child: ListView(
                padding: EdgeInsets.zero,
                children: [
                  _buildSectionTitle("-- DASHBOARD OVERVIEW", isDark),
                  _buildDrawerTile(
                    icon: Icons.dashboard_outlined,
                    title: "Dashboard",
                    isDark: isDark,
                    onTap: () {
                      Navigator.pop(context);
                      if (!isImpersonating && authVM.isSuperAdmin) {
                        Navigator.pushReplacement(
                          context,
                          MaterialPageRoute(
                              builder: (_) => const AdminDashboardScreen()),
                        );
                      } else {
                        Navigator.pushReplacement(
                          context,
                          MaterialPageRoute(
                              builder: (_) => AdministratorDashboardScreen(
                                    isImpersonating: isImpersonating,
                                    impersonatedAdmin: staffItem,
                                  )),
                        );
                      }
                    },
                  ),
                  if (canAccessAdmin)
                    _buildDrawerTile(
                      icon: Icons.admin_panel_settings,
                      title: "Administrators",
                      isDark: isDark,
                      onTap: () {
                        Navigator.pop(context);
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                              builder: (_) => const AdministratorsScreen()),
                        );
                      },
                    ),
                  // CAR MANAGEMENT
                  if (canAccessCars ||
                      canAccessInventory ||
                      canAccessOwnerCars) ...[
                    _buildSectionTitle("-- CAR MANAGEMENT", isDark),
                    if (canAccessCars)
                      _buildDrawerTile(
                        icon: Icons.directions_car_outlined,
                        title: "Cars",
                        isDark: isDark,
                        onTap: () {
                          Navigator.pop(context);
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                                builder: (_) => const CarsScreen()),
                          );
                        },
                      ),
                    if (canAccessInventory)
                      _buildDrawerTile(
                        icon: Icons.warehouse_outlined,
                        title: "My Inventory",
                        isDark: isDark,
                        onTap: () {
                          Navigator.pop(context);
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                                builder: (_) => const MyInventoryScreen()),
                          );
                        },
                      ),
                    if (canAccessOwnerCars)
                      _buildDrawerTile(
                        icon: Icons.directions_car_filled_outlined,
                        title: "Owner Listed Cars",
                        isDark: isDark,
                        onTap: () {
                          Navigator.pop(context);
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                                builder: (_) => const OwnerListedCarsScreen()),
                          );
                        },
                      ),
                  ],

                  // LEADS MANAGEMENT
                  if (canAccessLoans ||
                      canAccessInsurance ||
                      canAccessContact) ...[
                    _buildSectionTitle("-- LEADS MANAGEMENT", isDark),
                    if (canAccessLoans)
                      _buildDrawerTile(
                        icon: Icons.people_outline,
                        title: "Loan Leads",
                        isDark: isDark,
                        onTap: () {
                          Navigator.pop(context);
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                                builder: (_) => const LeadsListScreen()),
                          );
                        },
                      ),
                    if (canAccessInsurance)
                      _buildDrawerTile(
                        icon: Icons.badge_outlined,
                        title: "Insurance Leads",
                        isDark: isDark,
                        onTap: () {
                          Navigator.pop(context);
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                                builder: (_) => const InsuranceLeadsScreen()),
                          );
                        },
                      ),
                    if (canAccessContact)
                      _buildDrawerTile(
                        icon: Icons.support_agent_outlined,
                        title: "Contact",
                        isDark: isDark,
                        onTap: () {
                          Navigator.pop(context);
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                                builder: (_) => const ContactScreen()),
                          );
                        },
                      ),
                  ],

                  // CONTENT MANAGEMENT
                  if (canAccessBlogs ||
                      canAccessCarLoansContent ||
                      canAccessTestimonials ||
                      (!isImpersonating && authVM.isSuperAdmin)) ...[
                    _buildSectionTitle("-- CONTENT MANAGEMENT", isDark),
                    if (canAccessBlogs)
                      _buildDrawerTile(
                        icon: Icons.rss_feed,
                        title: "Blogs",
                        isDark: isDark,
                        onTap: () {
                          Navigator.pop(context);
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                                builder: (_) => const BlogsScreen()),
                          );
                        },
                      ),
                    if (canAccessCarLoansContent)
                      _buildDrawerTile(
                        icon: Icons.request_quote_outlined,
                        title: "Car Loans",
                        isDark: isDark,
                        onTap: () {
                          Navigator.pop(context);
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                                builder: (_) => const CarLoansScreen()),
                          );
                        },
                      ),
                    if (canAccessTestimonials)
                      _buildDrawerTile(
                        icon: Icons.chat_bubble_outline,
                        title: "Testimonials",
                        isDark: isDark,
                        onTap: () {
                          Navigator.pop(context);
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                                builder: (_) => const TestimonialsScreen()),
                          );
                        },
                      ),
                    if (!isImpersonating && authVM.isSuperAdmin)
                      _buildDrawerTile(
                        icon: Icons.campaign_outlined,
                        title: "Flash News & Marquee",
                        isDark: isDark,
                        onTap: () {
                          Navigator.pop(context);
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                                builder: (_) => const FlashNewsScreen()),
                          );
                        },
                      ),
                  ],

                  // USER MANAGEMENT
                  _buildSectionTitle("-- USER MANAGEMENT", isDark),
                  if (canAccessUsers)
                    _buildDrawerTile(
                      icon: Icons.groups_outlined,
                      title: "Users",
                      isDark: isDark,
                      onTap: () {
                        Navigator.pop(context);
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                              builder: (_) => const UsersScreen()),
                        );
                      },
                    ),
                  _buildDrawerTile(
                    icon: Icons.account_tree_outlined,
                    title: "CRM Role Hierarchy",
                    isDark: isDark,
                    onTap: () {
                      Navigator.pop(context);
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (_) => const CrmRoleHierarchyScreen()),
                      );
                    },
                  ),
                  if (canAccessPayout) ...[
                    _buildSectionTitle("-- PAYOUT", isDark),
                    _buildDrawerTile(
                      icon: Icons.payments_outlined,
                      title: "Outward Payout",
                      isDark: isDark,
                      onTap: () {
                        Navigator.pop(context);
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                              builder: (_) => const OutwardPayoutScreen()),
                        );
                      },
                    ),
                  ],
                ],
              ),
            ),

            // Logout
            Divider(
              height: 1,
              color: isDark ? const Color(0xFF1E293B) : null,
            ),
            ListTile(
              leading: const Icon(Icons.logout, color: Colors.redAccent),
              title: Text("Logout",
                  style: GoogleFonts.poppins(
                      color: Colors.redAccent, fontWeight: FontWeight.w600)),
              onTap: () async {
                final dashVM = context.read<AdminDashboardViewModel>();
                adminVM.exitAutoLogin();
                dashVM.resetForNewSession();
                await authVM.logout();
                if (context.mounted) {
                  Navigator.pushAndRemoveUntil(
                    context,
                    MaterialPageRoute(builder: (_) => const LoginScreen()),
                    (route) => false,
                  );
                }
              },
            ),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }
}
