import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../../viewmodels/auth_viewmodel.dart';
import '../../viewmodels/administrators_viewmodel.dart';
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

  @override
  Widget build(BuildContext context) {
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
    final bool canAccessPayout = hasAccess("Outward Payout") ||
        roleLabel.toLowerCase().contains('dealer');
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
      child: Container(
        color: Colors.white,
        child: Column(
          children: [
            // Header
            UserAccountsDrawerHeader(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [Color(0xFF003366), Color(0xFF0055AA)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
              currentAccountPicture: CircleAvatar(
                backgroundColor: Colors.white,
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
                              color: const Color(0xFF003366),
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
                          color: const Color(0xFF003366),
                        ),
                      ),
              ),
              accountName: Text(
                displayName,
                style: GoogleFonts.poppins(
                  fontWeight: FontWeight.w600,
                  fontSize: 16,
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
                  Padding(
                    padding:
                        const EdgeInsets.only(left: 16, top: 16, bottom: 6),
                    child: Text(
                      "-- DASHBOARD OVERVIEW",
                      style: GoogleFonts.poppins(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: Colors.blueGrey.shade400,
                        letterSpacing: 0.8,
                      ),
                    ),
                  ),
                  ListTile(
                    leading: const Icon(Icons.dashboard_outlined,
                        color: Color(0xFF003366)),
                    title: Text("Dashboard",
                        style:
                            GoogleFonts.poppins(fontWeight: FontWeight.w500)),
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
                    ListTile(
                      leading: const Icon(Icons.admin_panel_settings,
                          color: Color(0xFF003366)),
                      title: Text("Administrators",
                          style:
                              GoogleFonts.poppins(fontWeight: FontWeight.w500)),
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
                    Padding(
                      padding:
                          const EdgeInsets.only(left: 16, top: 16, bottom: 6),
                      child: Text(
                        "-- CAR MANAGEMENT",
                        style: GoogleFonts.poppins(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: Colors.blueGrey.shade400,
                          letterSpacing: 0.8,
                        ),
                      ),
                    ),
                    if (canAccessCars)
                      ListTile(
                        leading: const Icon(Icons.directions_car_outlined,
                            color: Color(0xFF003366)),
                        title: Text("Cars",
                            style: GoogleFonts.poppins(
                                fontWeight: FontWeight.w500)),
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
                      ListTile(
                        leading: const Icon(Icons.warehouse_outlined,
                            color: Color(0xFF003366)),
                        title: Text("My Inventory",
                            style: GoogleFonts.poppins(
                                fontWeight: FontWeight.w500)),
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
                      ListTile(
                        leading: const Icon(
                            Icons.directions_car_filled_outlined,
                            color: Color(0xFF003366)),
                        title: Text("Owner Listed Cars",
                            style: GoogleFonts.poppins(
                                fontWeight: FontWeight.w500)),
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
                    Padding(
                      padding:
                          const EdgeInsets.only(left: 16, top: 16, bottom: 6),
                      child: Text(
                        "-- LEADS MANAGEMENT",
                        style: GoogleFonts.poppins(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: Colors.blueGrey.shade400,
                          letterSpacing: 0.8,
                        ),
                      ),
                    ),
                    if (canAccessLoans)
                      ListTile(
                        leading: const Icon(Icons.people_outline,
                            color: Color(0xFF003366)),
                        title: Text("Loan Leads",
                            style: GoogleFonts.poppins(
                                fontWeight: FontWeight.w500)),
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
                      ListTile(
                        leading: const Icon(Icons.badge_outlined,
                            color: Color(0xFF003366)),
                        title: Text("Insurance Leads",
                            style: GoogleFonts.poppins(
                                fontWeight: FontWeight.w500)),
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
                      ListTile(
                        leading: const Icon(Icons.support_agent_outlined,
                            color: Color(0xFF003366)),
                        title: Text("Contact",
                            style: GoogleFonts.poppins(
                                fontWeight: FontWeight.w500)),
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
                    Padding(
                      padding:
                          const EdgeInsets.only(left: 16, top: 16, bottom: 6),
                      child: Text(
                        "-- CONTENT MANAGEMENT",
                        style: GoogleFonts.poppins(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: Colors.blueGrey.shade400,
                          letterSpacing: 0.8,
                        ),
                      ),
                    ),
                    if (canAccessBlogs)
                      ListTile(
                        leading: const Icon(Icons.rss_feed,
                            color: Color(0xFF003366)),
                        title: Text("Blogs",
                            style: GoogleFonts.poppins(
                                fontWeight: FontWeight.w500)),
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
                      ListTile(
                        leading: const Icon(Icons.request_quote_outlined,
                            color: Color(0xFF003366)),
                        title: Text("Car Loans",
                            style: GoogleFonts.poppins(
                                fontWeight: FontWeight.w500)),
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
                      ListTile(
                        leading: const Icon(Icons.chat_bubble_outline,
                            color: Color(0xFF003366)),
                        title: Text("Testimonials",
                            style: GoogleFonts.poppins(
                                fontWeight: FontWeight.w500)),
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
                      ListTile(
                        leading: const Icon(Icons.campaign_outlined,
                            color: Color(0xFF003366)),
                        title: Text("Flash News & Marquee",
                            style: GoogleFonts.poppins(
                                fontWeight: FontWeight.w500)),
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
                  Padding(
                    padding:
                        const EdgeInsets.only(left: 16, top: 16, bottom: 6),
                    child: Text(
                      "-- USER MANAGEMENT",
                      style: GoogleFonts.poppins(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: Colors.blueGrey.shade400,
                        letterSpacing: 0.8,
                      ),
                    ),
                  ),
                  if (canAccessUsers)
                    ListTile(
                      leading: const Icon(Icons.groups_outlined,
                          color: Color(0xFF003366)),
                      title: Text("Users",
                          style:
                              GoogleFonts.poppins(fontWeight: FontWeight.w500)),
                      onTap: () {
                        Navigator.pop(context);
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                              builder: (_) => const UsersScreen()),
                        );
                      },
                    ),
                  ListTile(
                    leading: const Icon(Icons.account_tree_outlined,
                        color: Color(0xFF003366)),
                    title: Text("CRM Role Hierarchy",
                        style:
                            GoogleFonts.poppins(fontWeight: FontWeight.w500)),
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
                    Padding(
                      padding:
                          const EdgeInsets.only(left: 16, top: 16, bottom: 6),
                      child: Text(
                        "-- PAYOUT",
                        style: GoogleFonts.poppins(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: Colors.blueGrey.shade400,
                          letterSpacing: 0.8,
                        ),
                      ),
                    ),
                    ListTile(
                      leading: const Icon(Icons.payments_outlined,
                          color: Color(0xFF003366)),
                      title: Text("Outward Payout",
                          style:
                              GoogleFonts.poppins(fontWeight: FontWeight.w500)),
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
                  if (!isImpersonating && authVM.isSuperAdmin)
                    ListTile(
                      leading: const Icon(Icons.manage_accounts_outlined,
                          color: Color(0xFF003366)),
                      title: Text("Profile & Security",
                          style:
                              GoogleFonts.poppins(fontWeight: FontWeight.w500)),
                      trailing: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(
                          color:
                              const Color(0xFF003366).withValues(alpha: 0.08),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          "Live",
                          style: GoogleFonts.poppins(
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                            color: const Color(0xFF003366),
                          ),
                        ),
                      ),
                      onTap: () {
                        Navigator.pop(context);
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                              builder: (_) => const AdminProfileScreen()),
                        );
                      },
                    ),
                ],
              ),
            ),

            // Logout
            const Divider(),
            ListTile(
              leading: const Icon(Icons.logout, color: Colors.redAccent),
              title: Text("Logout",
                  style: GoogleFonts.poppins(
                      color: Colors.redAccent, fontWeight: FontWeight.w600)),
              onTap: () async {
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
