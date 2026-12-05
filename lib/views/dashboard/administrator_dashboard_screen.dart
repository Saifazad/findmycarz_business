import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../../models/administrator_model.dart';
import '../../viewmodels/admin_dashboard_viewmodel.dart';
import '../../viewmodels/administrators_viewmodel.dart';
import '../../viewmodels/auth_viewmodel.dart';
import '../../viewmodels/theme_viewmodel.dart';
import '../widgets/crm_drawer.dart';
import '../widgets/admin_profile_avatar.dart';
import '../leads/leads_list_screen.dart';
import '../leads/insurance_leads_screen.dart';
import '../cars/cars_screen.dart';
import '../cars/my_inventory_screen.dart';
import '../cars/owner_listed_cars_screen.dart';
import '../contact/contact_screen.dart';
import '../content_management/blogs_screen.dart';
import '../content_management/testimonials_screen.dart';
import '../content_management/car_loans_screen.dart';
import '../user_management/users_screen.dart';
import '../administrators/administrators_screen.dart';
import '../profile/admin_profile_screen.dart';

class AdministratorDashboardScreen extends StatefulWidget {
  final bool isImpersonating;
  final AdministratorItem? impersonatedAdmin;

  const AdministratorDashboardScreen({
    super.key,
    this.isImpersonating = false,
    this.impersonatedAdmin,
  });

  @override
  State<AdministratorDashboardScreen> createState() =>
      _AdministratorDashboardScreenState();
}

class _AdministratorDashboardScreenState
    extends State<AdministratorDashboardScreen> {
  bool get _isDarkMode => context.read<ThemeViewModel>().isDarkMode;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<AdminDashboardViewModel>().fetchDashboardStats();
      final adminVM = context.read<AdministratorsViewModel>();
      final staff = widget.impersonatedAdmin ?? adminVM.impersonatedAdmin;
      if (staff != null && adminVM.impersonatedAdminModularAccess == null) {
        adminVM.autoLogin(staff).then((_) {
          if (mounted) {
            setState(() {});
          }
        });
      }
    });
  }

  void _navigateToLeads(String initialType) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => LeadsListScreen(initialType: initialType),
      ),
    );
  }

  Widget _buildStatBox({
    required String title,
    required String count,
    required String subtitle,
    required IconData icon,
    required Color color,
    VoidCallback? onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: _isDarkMode ? const Color(0xFF1E293B) : Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: _isDarkMode
                ? const Color(0xFF334155)
                : const Color(0xFFE2E8F0),
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: _isDarkMode ? 0.2 : 0.02),
              blurRadius: 8,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.poppins(
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      color: const Color(0xFF64748B),
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(icon, size: 14, color: color),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              count,
              style: GoogleFonts.poppins(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: _isDarkMode ? Colors.white : const Color(0xFF0F172A),
                letterSpacing: -0.5,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              subtitle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.poppins(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildModuleChip({
    required String label,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: _isDarkMode ? const Color(0xFF1E293B) : Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: color.withValues(alpha: 0.25),
          ),
          boxShadow: [
            BoxShadow(
              color: color.withValues(alpha: 0.04),
              blurRadius: 6,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(icon, size: 18, color: color),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: GoogleFonts.poppins(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: _isDarkMode
                          ? Colors.white
                          : const Color(0xFF0F172A),
                    ),
                  ),
                  Text(
                    "Manage & Process",
                    style: GoogleFonts.poppins(
                      fontSize: 10,
                      color: const Color(0xFF94A3B8),
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              Icons.arrow_forward_ios_rounded,
              size: 13,
              color: color.withValues(alpha: 0.7),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    context.watch<ThemeViewModel>();
    final authVM = context.watch<AuthViewModel>();
    final dashVM = context.watch<AdminDashboardViewModel>();
    final adminVM = context.watch<AdministratorsViewModel>();
    final stats = dashVM.data;
    final currentDate = DateFormat('EEEE, d MMM y').format(DateTime.now());

    final isImpersonating = widget.isImpersonating || adminVM.isImpersonating;
    final staffItem = widget.impersonatedAdmin ?? adminVM.impersonatedAdmin;

    if (isImpersonating && adminVM.isImpersonatingLoading) {
      return Scaffold(
        backgroundColor:
            _isDarkMode ? const Color(0xFF0F172A) : const Color(0xFFF8FAFC),
        body: const Center(
          child: CircularProgressIndicator(color: Color(0xFF0284C7)),
        ),
      );
    }

    final activeStaffName = isImpersonating
        ? (staffItem?.fullName ?? authVM.userName ?? "Administrator")
        : (authVM.userName ?? "Administrator");
    final activeStaffRole = isImpersonating
        ? (staffItem?.role?.name ?? authVM.roleName ?? "Staff Associate")
        : (authVM.roleName ?? "Staff Associate");
    final activeStaffCode = isImpersonating
        ? (staffItem?.administratorId ?? authVM.adminCode ?? "")
        : (authVM.adminCode ?? "");
    final activeManager = isImpersonating
        ? (staffItem?.parent?.fullName ?? authVM.managerName ?? "Super Admin")
        : (authVM.managerName ?? "Super Admin");

    // Extract active permissions for staff
    final dynamic activeAccess = isImpersonating
        ? (adminVM.impersonatedAdminModularAccess ?? staffItem?.rawModularAccess)
        : authVM.modularAccess;

    bool hasAccess(String moduleKey) {
      if (!isImpersonating && authVM.isSuperAdmin) return true;
      return checkStaffPermission(activeAccess, moduleKey);
    }

    final bool canAccessCars = hasAccess("Cars");
    final bool canAccessInventory = hasAccess("Cars") || hasAccess("Owner Listed Cars");
    final bool canAccessLoans = hasAccess("Car Loans") || hasAccess("Loan Against Property");
    final bool canAccessInsurance = hasAccess("Insurance");
    final bool canAccessContact = hasAccess("Contact");
    final bool canAccessOwnerCars = hasAccess("Owner Listed Cars");
    final bool canAccessLAP = hasAccess("Loan Against Property");
    final bool canAccessBlogs = hasAccess("Blogs");
    final bool canAccessTestimonials = hasAccess("Testimonials");
    final bool canAccessUsers = hasAccess("Users");
    final bool canAccessAdmin = hasAccess("Administrator");

    final bool canAccessAnyLead = canAccessLoans || canAccessLAP;
    final bool canAccessAnyCar = canAccessCars || canAccessOwnerCars;

    // Build Allowed Overview Stat Boxes
    final List<Widget> allowedStatBoxes = [];
    if (canAccessCars) {
      allowedStatBoxes.add(
        _buildStatBox(
          title: "TOTAL CARS",
          count: "${stats.totalCars}",
          subtitle: "Full Fleet",
          icon: Icons.directions_car_rounded,
          color: const Color(0xFF0284C7),
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const CarsScreen()),
          ),
        ),
      );
      allowedStatBoxes.add(
        _buildStatBox(
          title: "AVAILABLE",
          count: "${stats.availableCars}",
          subtitle: "Ready for Sale",
          icon: Icons.check_circle_outline_rounded,
          color: const Color(0xFF10B981),
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const CarsScreen()),
          ),
        ),
      );
    }
    if (canAccessInventory) {
      allowedStatBoxes.add(
        _buildStatBox(
          title: "MY INVENTORY",
          count: "${stats.myInventory}",
          subtitle: "Stock Control",
          icon: Icons.warehouse_rounded,
          color: const Color(0xFF8B5CF6),
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const MyInventoryScreen()),
          ),
        ),
      );
    }
    if (canAccessLoans) {
      allowedStatBoxes.add(
        _buildStatBox(
          title: "LOAN LEADS",
          count: "${stats.totalLeads}",
          subtitle: "Logged Files",
          icon: Icons.assignment_turned_in_rounded,
          color: const Color(0xFFF59E0B),
          onTap: () => _navigateToLeads("ALL"),
        ),
      );
    }
    if (canAccessInsurance) {
      allowedStatBoxes.add(
        _buildStatBox(
          title: "INSURANCE LEADS",
          count: "${stats.insuranceLeads}",
          subtitle: "Active Leads",
          icon: Icons.shield_outlined,
          color: const Color(0xFF06B6D4),
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const InsuranceLeadsScreen()),
          ),
        ),
      );
    }
    if (canAccessBlogs) {
      allowedStatBoxes.add(
        _buildStatBox(
          title: "BLOGS & ARTICLES",
          count: "View",
          subtitle: "Content Hub",
          icon: Icons.article_outlined,
          color: const Color(0xFF8B5CF6),
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const BlogsScreen()),
          ),
        ),
      );
    }

    // Build Authorized Modules List (Strictly matching permissions)
    final List<Widget> authorizedModuleCards = [];
    if (canAccessLoans) {
      authorizedModuleCards.add(
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: _buildModuleChip(
            label: "Car Loans & Finance",
            icon: Icons.account_balance_outlined,
            color: const Color(0xFF10B981),
            onTap: () => _navigateToLeads("CAR_LOAN"),
          ),
        ),
      );
    }
    if (canAccessCars) {
      authorizedModuleCards.add(
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: _buildModuleChip(
            label: "Cars & Vehicle Fleet",
            icon: Icons.directions_car_filled_outlined,
            color: const Color(0xFF0284C7),
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const CarsScreen()),
            ),
          ),
        ),
      );
    }
    if (canAccessContact) {
      authorizedModuleCards.add(
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: _buildModuleChip(
            label: "Customer Contact Enquiries",
            icon: Icons.support_agent_outlined,
            color: const Color(0xFFF59E0B),
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const ContactScreen()),
            ),
          ),
        ),
      );
    }
    if (canAccessInsurance) {
      authorizedModuleCards.add(
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: _buildModuleChip(
            label: "Insurance Leads",
            icon: Icons.shield_outlined,
            color: const Color(0xFF06B6D4),
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const InsuranceLeadsScreen()),
            ),
          ),
        ),
      );
    }
    if (canAccessOwnerCars) {
      authorizedModuleCards.add(
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: _buildModuleChip(
            label: "Owner Listed Cars",
            icon: Icons.directions_car_outlined,
            color: const Color(0xFF0284C7),
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const OwnerListedCarsScreen()),
            ),
          ),
        ),
      );
    }
    if (canAccessLAP) {
      authorizedModuleCards.add(
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: _buildModuleChip(
            label: "Loan Against Property (LAP)",
            icon: Icons.home_work_outlined,
            color: const Color(0xFF10B981),
            onTap: () => _navigateToLeads("LAP"),
          ),
        ),
      );
    }
    if (canAccessBlogs) {
      authorizedModuleCards.add(
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: _buildModuleChip(
            label: "Blogs & Articles",
            icon: Icons.article_outlined,
            color: const Color(0xFF8B5CF6),
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const BlogsScreen()),
            ),
          ),
        ),
      );
    }
    if (canAccessTestimonials) {
      authorizedModuleCards.add(
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: _buildModuleChip(
            label: "Customer Testimonials",
            icon: Icons.rate_review_outlined,
            color: const Color(0xFFF59E0B),
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const TestimonialsScreen()),
            ),
          ),
        ),
      );
    }
    if (canAccessUsers) {
      authorizedModuleCards.add(
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: _buildModuleChip(
            label: "Users Management",
            icon: Icons.people_alt_outlined,
            color: const Color(0xFF334155),
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const UsersScreen()),
            ),
          ),
        ),
      );
    }
    if (canAccessAdmin) {
      authorizedModuleCards.add(
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: _buildModuleChip(
            label: "Administrators & Roles",
            icon: Icons.manage_accounts_outlined,
            color: const Color(0xFF003366),
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const AdministratorsScreen()),
            ),
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor:
          _isDarkMode ? const Color(0xFF0F172A) : const Color(0xFFF8FAFC),
      appBar: AppBar(
        backgroundColor: _isDarkMode ? const Color(0xFF1E293B) : Colors.white,
        elevation: 0.5,
        leading: Builder(
          builder: (ctx) => IconButton(
            icon: Icon(Icons.menu,
                color: _isDarkMode ? Colors.white : Colors.black87),
            onPressed: () => Scaffold.of(ctx).openDrawer(),
          ),
        ),
        title: Text(
          "Administrator Portal",
          style: GoogleFonts.poppins(
            fontSize: 17,
            fontWeight: FontWeight.bold,
            color: _isDarkMode ? Colors.white : Colors.black87,
          ),
        ),
        actions: [
          IconButton(
            tooltip: _isDarkMode ? "Light Mode" : "Dark Mode",
            icon: Icon(
              _isDarkMode
                  ? Icons.light_mode_rounded
                  : Icons.dark_mode_outlined,
              color: _isDarkMode ? Colors.amber : Colors.black87,
            ),
            onPressed: () => context.read<ThemeViewModel>().toggleTheme(),
          ),
          InkWell(
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const AdminProfileScreen()),
              );
            },
            child: const AdminProfileAvatar(),
          ),
          const SizedBox(width: 14),
        ],
      ),
      drawer: const CrmDrawer(),
      body: RefreshIndicator(
        onRefresh: () => dashVM.fetchDashboardStats(),
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 1. Auto-Login Impersonation Active Banner
              if (isImpersonating) ...[
                Container(
                  margin: const EdgeInsets.only(bottom: 14),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFF0284C7), Color(0xFF0369A1)],
                    ),
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFF0284C7).withValues(alpha: 0.3),
                        blurRadius: 8,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.key_rounded,
                          color: Colors.white, size: 20),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              "Auto Login Active: $activeStaffName",
                              style: GoogleFonts.poppins(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                            Text(
                              "Operating under staff permissions & view limits",
                              style: GoogleFonts.poppins(
                                fontSize: 10,
                                color: Colors.white.withValues(alpha: 0.85),
                              ),
                            ),
                          ],
                        ),
                      ),
                      ElevatedButton(
                        onPressed: () {
                          adminVM.exitAutoLogin();
                          Navigator.pop(context);
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.white,
                          foregroundColor: const Color(0xFF0369A1),
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 6),
                          minimumSize: Size.zero,
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                          elevation: 0,
                        ),
                        child: Text(
                          "Exit Session",
                          style: GoogleFonts.poppins(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],

              // 2. Staff Profile Hero Card
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF003366), Color(0xFF0F4C81)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(18),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF003366).withValues(alpha: 0.25),
                      blurRadius: 14,
                      offset: const Offset(0, 5),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 9, vertical: 4),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.18),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: 7,
                                height: 7,
                                decoration: const BoxDecoration(
                                  color: Color(0xFF10B981),
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const SizedBox(width: 6),
                              Text(
                                activeStaffRole,
                                style: GoogleFonts.poppins(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.white,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Text(
                          currentDate,
                          style: GoogleFonts.poppins(
                            fontSize: 11,
                            color: Colors.white70,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Text(
                      "Welcome, $activeStaffName",
                      style: GoogleFonts.poppins(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                        letterSpacing: -0.3,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      activeStaffCode.isNotEmpty
                          ? "Staff ID: $activeStaffCode • Reporting Manager: $activeManager"
                          : "Reporting Manager: $activeManager",
                      style: GoogleFonts.poppins(
                        fontSize: 11,
                        color: Colors.white70,
                      ),
                    ),

                    // Quick Action Buttons (Only if permitted)
                    if (canAccessAnyLead || canAccessAnyCar) ...[
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          if (canAccessAnyLead)
                            Expanded(
                              child: ElevatedButton.icon(
                                onPressed: () => _navigateToLeads("ALL"),
                                icon: const Icon(Icons.assignment_outlined,
                                    size: 16, color: Color(0xFF003366)),
                                label: Text(
                                  "My Leads Hub",
                                  style: GoogleFonts.poppins(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: const Color(0xFF003366),
                                  ),
                                ),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.white,
                                  padding:
                                      const EdgeInsets.symmetric(vertical: 11),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  elevation: 0,
                                ),
                              ),
                            ),
                          if (canAccessAnyLead && canAccessAnyCar)
                            const SizedBox(width: 10),
                          if (canAccessAnyCar)
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: () {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                        builder: (_) => canAccessCars
                                            ? const CarsScreen()
                                            : const OwnerListedCarsScreen()),
                                  );
                                },
                                icon: const Icon(Icons.directions_car_outlined,
                                    size: 16, color: Colors.white),
                                label: Text(
                                  "View Cars",
                                  style: GoogleFonts.poppins(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: Colors.white,
                                  ),
                                ),
                                style: OutlinedButton.styleFrom(
                                  side: const BorderSide(
                                      color: Colors.white38, width: 1.2),
                                  padding:
                                      const EdgeInsets.symmetric(vertical: 11),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 20),

              // 3. Operational Performance Overview (Only allowed metrics)
              if (allowedStatBoxes.isNotEmpty) ...[
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      "Operational Overview",
                      style: GoogleFonts.poppins(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: _isDarkMode
                            ? Colors.white
                            : const Color(0xFF0F172A),
                      ),
                    ),
                    if (canAccessLoans)
                      InkWell(
                        onTap: () => _navigateToLeads("ALL"),
                        child: Row(
                          children: [
                            Text(
                              "View All Leads",
                              style: GoogleFonts.poppins(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: const Color(0xFF003366),
                              ),
                            ),
                            const Icon(Icons.arrow_forward_rounded,
                                size: 14, color: Color(0xFF003366)),
                          ],
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                GridView.count(
                  crossAxisCount: allowedStatBoxes.length == 1 ? 1 : 2,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  mainAxisSpacing: 10,
                  crossAxisSpacing: 10,
                  childAspectRatio: allowedStatBoxes.length == 1 ? 2.8 : 1.5,
                  children: allowedStatBoxes,
                ),
                const SizedBox(height: 22),
              ],

              // 4. Authorized Modules List
              Text(
                "Authorized Modules",
                style: GoogleFonts.poppins(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color:
                      _isDarkMode ? Colors.white : const Color(0xFF0F172A),
                ),
              ),
              const SizedBox(height: 10),

              if (authorizedModuleCards.isNotEmpty)
                Column(children: authorizedModuleCards)
              else
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: _isDarkMode
                        ? const Color(0xFF1E293B)
                        : const Color(0xFFF1F5F9),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: _isDarkMode
                          ? const Color(0xFF334155)
                          : const Color(0xFFE2E8F0),
                    ),
                  ),
                  child: Column(
                    children: [
                      const Icon(Icons.lock_clock_outlined,
                          size: 36, color: Color(0xFF94A3B8)),
                      const SizedBox(height: 8),
                      Text(
                        "No Modules Assigned",
                        style: GoogleFonts.poppins(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: _isDarkMode
                              ? Colors.white
                              : const Color(0xFF334155),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        "You do not have view permissions for any modules. Please contact your Super Admin to configure access.",
                        textAlign: TextAlign.center,
                        style: GoogleFonts.poppins(
                          fontSize: 11,
                          color: const Color(0xFF64748B),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
