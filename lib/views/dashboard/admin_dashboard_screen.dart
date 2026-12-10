import 'package:findmycarz_business/views/cars/cars_screen.dart';
import 'package:findmycarz_business/views/cars/my_inventory_screen.dart';
import 'package:findmycarz_business/views/cars/owner_listed_cars_screen.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../../viewmodels/admin_dashboard_viewmodel.dart';
import '../../viewmodels/theme_viewmodel.dart';
import '../widgets/crm_drawer.dart';
import '../widgets/admin_profile_avatar.dart';
import '../widgets/stat_metric_card.dart';
import '../widgets/loan_pipeline_card.dart';
import '../leads/leads_list_screen.dart';
import '../leads/insurance_leads_screen.dart';
import '../leads/login_leads_screen.dart';
import '../contact/contact_screen.dart';
import '../cars/add_car_screen.dart';
import '../profile/admin_profile_screen.dart';

class AdminDashboardScreen extends StatefulWidget {
  const AdminDashboardScreen({super.key});

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen> {
  bool get _isDarkMode => context.read<ThemeViewModel>().isDarkMode;
  String _selectedTimeFilter = "";

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<AdminDashboardViewModel>().fetchDashboardStats();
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

  void _navigateToLeadCards(String initialType, {bool loggedInOnly = false}) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => LoginLeadsScreen(
          loanType: initialType,
          loggedInOnly: loggedInOnly,
        ),
      ),
    );
  }

  void _navigateToInsurance() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const InsuranceLeadsScreen(),
      ),
    );
  }

  void _navigateToContacts() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const ContactScreen(),
      ),
    );
  }

  void _showEnquiriesSupportSheet() {
    final stats = context.read<AdminDashboardViewModel>().data;
    showModalBottomSheet(
      context: context,
      backgroundColor: _isDarkMode ? const Color(0xFF1E293B) : Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  "Enquiries & Support",
                  style: GoogleFonts.poppins(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: _isDarkMode ? Colors.white : Colors.black87,
                  ),
                ),
                const SizedBox(height: 12),
                ListTile(
                  leading: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: const Color(0xFF06B6D4).withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(Icons.shield_outlined,
                        color: Color(0xFF06B6D4), size: 20),
                  ),
                  title: Text(
                    "Insurance Leads (${stats.insuranceLeads})",
                    style: GoogleFonts.poppins(
                      fontWeight: FontWeight.w600,
                      color: _isDarkMode ? Colors.white : Colors.black87,
                    ),
                  ),
                  subtitle: Text(
                    "View all active insurance applications",
                    style:
                        GoogleFonts.poppins(fontSize: 12, color: Colors.grey),
                  ),
                  trailing: const Icon(Icons.arrow_forward_ios, size: 14),
                  onTap: () {
                    Navigator.pop(ctx);
                    _navigateToInsurance();
                  },
                ),
                const Divider(),
                ListTile(
                  leading: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: const Color(0xFF8B5CF6).withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(Icons.mail_outline_rounded,
                        color: Color(0xFF8B5CF6), size: 20),
                  ),
                  title: Text(
                    "Contact Enquiries (${stats.contactEnquiries})",
                    style: GoogleFonts.poppins(
                      fontWeight: FontWeight.w600,
                      color: _isDarkMode ? Colors.white : Colors.black87,
                    ),
                  ),
                  subtitle: Text(
                    "View general customer contact requests",
                    style:
                        GoogleFonts.poppins(fontSize: 12, color: Colors.grey),
                  ),
                  trailing: const Icon(Icons.arrow_forward_ios, size: 14),
                  onTap: () {
                    Navigator.pop(ctx);
                    _navigateToContacts();
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildOverviewCard({
    required String title,
    required Color titleColor,
    required String count,
    required Color countColor,
    required String subtitle,
    required IconData icon,
    required Color iconColor,
    required Color iconBgColor,
    required Color accentBarColor,
    VoidCallback? onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        decoration: BoxDecoration(
          color: _isDarkMode ? const Color(0xFF1E293B) : Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color:
                _isDarkMode ? const Color(0xFF334155) : const Color(0xFFE2E8F0),
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: _isDarkMode ? 0.2 : 0.02),
              blurRadius: 8,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(14),
          child: Stack(
            children: [
              Positioned(
                left: 0,
                top: 0,
                bottom: 0,
                child: Container(
                  width: 3.5,
                  color: accentBarColor,
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 8, 8, 8),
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
                              fontSize: 9.5,
                              fontWeight: FontWeight.w700,
                              color: titleColor,
                              letterSpacing: 0.3,
                            ),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.all(4),
                          decoration: BoxDecoration(
                            color: iconBgColor,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Icon(icon, size: 13, color: iconColor),
                        ),
                      ],
                    ),
                    Text(
                      count,
                      style: GoogleFonts.poppins(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: countColor,
                        letterSpacing: -0.5,
                      ),
                    ),
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.poppins(
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                        color: _isDarkMode
                            ? Colors.grey.shade300
                            : const Color(0xFF334155),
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

  @override
  Widget build(BuildContext context) {
    context.watch<ThemeViewModel>();
    final dashVM = context.watch<AdminDashboardViewModel>();
    final stats = dashVM.data;
    final currentDate = DateFormat('EEEE, d MMM y').format(DateTime.now());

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
          "Admin Dashboard",
          style: GoogleFonts.poppins(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: _isDarkMode ? Colors.white : Colors.black87,
          ),
        ),
        actions: [
          IconButton(
            tooltip: _isDarkMode ? "Light Mode" : "Dark Mode",
            icon: Icon(
              _isDarkMode ? Icons.dark_mode_outlined : Icons.light_mode_rounded,
              color: _isDarkMode ? const Color(0xFFFBBF24) : Colors.black87,
            ),
            onPressed: () {
              context.read<ThemeViewModel>().toggleTheme();
            },
          ),
          const SizedBox(width: 4),
          GestureDetector(
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const AdminProfileScreen()),
              );
            },
            child: const AdminProfileAvatar(radius: 20),
          ),
          const SizedBox(width: 14),
        ],
      ),
      drawer: const CrmDrawer(),
      body: RefreshIndicator(
        onRefresh: () => dashVM.fetchDashboardStats(),
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 1. Blue Control Center Hero Card (Screenshot 1)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF003366), Color(0xFF0A4F9E)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(18),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF003366).withOpacity(0.2),
                      blurRadius: 12,
                      offset: const Offset(0, 5),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.18),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            "Super Admin",
                            style: GoogleFonts.poppins(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: Colors.white,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          "• $currentDate",
                          style: GoogleFonts.poppins(
                            fontSize: 11,
                            color: Colors.white70,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Text(
                      "Control Center & Management Dashboard",
                      style: GoogleFonts.poppins(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      "Real-time vehicle inventory & loan applications tracker",
                      style: GoogleFonts.poppins(
                        fontSize: 12,
                        color: Colors.white.withOpacity(0.85),
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Action Buttons
                    Row(
                      children: [
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                    builder: (_) => const AddCarScreen()),
                              );
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: _isDarkMode
                                  ? const Color(0xFF2B2D30)
                                  : Colors.white,
                              foregroundColor: _isDarkMode
                                  ? const Color(0xFF22C55E)
                                  : const Color(0xFF003366),
                              elevation: 0,
                              padding: const EdgeInsets.symmetric(vertical: 8),
                              minimumSize: const Size(0, 36),
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                            ),
                            icon: Icon(
                              Icons.add,
                              size: 16,
                              color: _isDarkMode
                                  ? const Color(0xFF22C55E)
                                  : const Color(0xFF008844),
                            ),
                            label: Text(
                              "Add Car",
                              style: GoogleFonts.poppins(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                    builder: (_) => const LeadsListScreen()),
                              );
                            },
                            style: OutlinedButton.styleFrom(
                              backgroundColor: _isDarkMode
                                  ? const Color(0xFF2B2D30)
                                  : Colors.transparent,
                              foregroundColor: _isDarkMode
                                  ? const Color(0xFF22C55E)
                                  : Colors.white,
                              side: _isDarkMode
                                  ? BorderSide.none
                                  : const BorderSide(color: Colors.white60),
                              padding: const EdgeInsets.symmetric(vertical: 8),
                              minimumSize: const Size(0, 36),
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                            ),
                            icon: Icon(
                              Icons.account_balance_wallet_outlined,
                              size: 16,
                              color: _isDarkMode
                                  ? const Color(0xFF22C55E)
                                  : Colors.white,
                            ),
                            label: Text(
                              "Loan Hub",
                              style: GoogleFonts.poppins(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 22),

              // 2. Car Management Section Header
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.directions_car_filled_outlined,
                          size: 20, color: Color(0xFF008844)),
                      const SizedBox(width: 8),
                      Text(
                        "Car Management",
                        style: GoogleFonts.poppins(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: _isDarkMode ? Colors.white : Colors.black87,
                        ),
                      ),
                    ],
                  ),
                  TextButton(
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => const CarsScreen()),
                      );
                    },
                    child: Row(
                      children: [
                        Text(
                          "View All Cars",
                          style: GoogleFonts.poppins(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: const Color(0xFF008844),
                          ),
                        ),
                        const Icon(Icons.arrow_forward,
                            size: 14, color: Color(0xFF008844)),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),

              // Metric Cards Grid (Total Cars 901, Available 602, etc. - Color Palette matched to Image 1)
              GridView.count(
                crossAxisCount: 2,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                mainAxisSpacing: 10,
                crossAxisSpacing: 10,
                childAspectRatio: 1.48,
                children: [
                  StatMetricCard(
                    title: "TOTAL CARS",
                    count: "${stats.totalCars}",
                    icon: Icons.directions_car,
                    accentColor: const Color(0xFF2563EB),
                    iconBgColor: _isDarkMode
                        ? const Color(0xFF1E3A8A).withValues(alpha: 0.3)
                        : const Color(0xFFEFF6FF),
                    countColor: Colors.black87,
                    subtitle: "Full Fleet",
                    actionText: "Browse",
                    actionColor: const Color(0xFF10B981),
                    isDarkMode: _isDarkMode,
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => const CarsScreen()),
                      );
                    },
                  ),
                  StatMetricCard(
                    title: "AVAILABLE",
                    count: "${stats.availableCars}",
                    icon: Icons.check_circle_outline,
                    accentColor: const Color(0xFF10B981),
                    iconBgColor: _isDarkMode
                        ? const Color(0xFF064E3B).withValues(alpha: 0.3)
                        : const Color(0xFFECFDF5),
                    countColor: const Color(0xFF10B981),
                    subtitle: "Ready for Sale",
                    subtitleColor: const Color(0xFF10B981),
                    actionText: "View",
                    actionColor: const Color(0xFF10B981),
                    isDarkMode: _isDarkMode,
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => const CarsScreen()),
                      );
                    },
                  ),
                  StatMetricCard(
                    title: "SOLD CARS",
                    count: "${stats.soldCars}",
                    icon: Icons.sell_outlined,
                    accentColor: const Color(0xFFF97316),
                    iconBgColor: _isDarkMode
                        ? const Color(0xFF7C2D12).withValues(alpha: 0.3)
                        : const Color(0xFFFFF7ED),
                    countColor: const Color(0xFFF97316),
                    subtitle: "Closed Deals",
                    subtitleColor: const Color(0xFFF97316),
                    actionText: "View",
                    actionColor: const Color(0xFFF97316),
                    isDarkMode: _isDarkMode,
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => const CarsScreen()),
                      );
                    },
                  ),
                  StatMetricCard(
                    title: "OWNER LISTED CARS",
                    count: "${stats.ownerListedCars}",
                    icon: Icons.person_outline,
                    iconColor: const Color(0xFF8B5CF6),
                    accentColor: const Color(0xFF8B5CF6),
                    iconBgColor: _isDarkMode
                        ? const Color(0xFF2E1065)
                        : const Color(0xFFF5F3FF),
                    countColor: const Color(0xFF06B6D4),
                    subtitle: "Direct Owners",
                    actionText: "Manage",
                    actionColor: const Color(0xFF06B6D4),
                    isDarkMode: _isDarkMode,
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (_) => const OwnerListedCarsScreen()),
                      );
                    },
                  ),
                  StatMetricCard(
                    title: "MY INVENTORY",
                    count: "${stats.myInventory}",
                    icon: Icons.warehouse_outlined,
                    accentColor: const Color(0xFF7C3AED),
                    iconBgColor: _isDarkMode
                        ? const Color(0xFF2E1065)
                        : const Color(0xFFF5F3FF),
                    countColor: const Color(0xFF7C3AED),
                    subtitle: "Stock Control",
                    actionText: "Inventory",
                    actionColor: const Color(0xFF7C3AED),
                    isDarkMode: _isDarkMode,
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (_) => const MyInventoryScreen()),
                      );
                    },
                  ),
                  StatMetricCard(
                    title: "BRANDS",
                    count: "${stats.totalBrands}",
                    icon: Icons.military_tech_outlined,
                    accentColor: const Color(0xFFEF4444),
                    iconBgColor: _isDarkMode
                        ? const Color(0xFF7F1D1D).withValues(alpha: 0.3)
                        : const Color(0xFFFEE2E2),
                    countColor: const Color(0xFFEF4444),
                    subtitle: "Manufacturers",
                    actionText: "View",
                    actionColor: const Color(0xFFEF4444),
                    isDarkMode: _isDarkMode,
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => const CarsScreen()),
                      );
                    },
                  ),
                ],
              ),
              const SizedBox(height: 24),

              // 3. Loan Types — Files Logged In Section (Formatted as per Image 1 & 2)
              Row(
                children: [
                  const Icon(Icons.pie_chart_outline,
                      size: 20, color: Color(0xFF10B981)),
                  const SizedBox(width: 6),
                  Text(
                    "Loan Types — Files Logged In",
                    style: GoogleFonts.poppins(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: _isDarkMode ? Colors.white : Colors.black87,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                physics: const BouncingScrollPhysics(),
                child: Row(
                  children: [
                    // All Time (Overall) / Available Months Searchable Dropdown
                    Builder(
                      builder: (context) {
                        final months = context
                            .watch<AdminDashboardViewModel>()
                            .data
                            .availableMonths;
                        final entries = <MapEntry<String, String>>[
                          const MapEntry("", "All Time (Overall)"),
                          ...months.entries,
                        ];
                        final selectedKey =
                            entries.any((e) => e.key == _selectedTimeFilter)
                                ? _selectedTimeFilter
                                : "";
                        final selectedLabel = entries
                            .firstWhere((e) => e.key == selectedKey,
                                orElse: () =>
                                    const MapEntry("", "All Time (Overall)"))
                            .value;
                        return InkWell(
                          onTap: () =>
                              _openSearchableMonthSheet(entries, selectedKey),
                          borderRadius: BorderRadius.circular(8),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 5),
                            decoration: BoxDecoration(
                              color: _isDarkMode
                                  ? const Color(0xFF1E293B)
                                  : Colors.white,
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(
                                color: const Color(0xFF2563EB),
                                width: 1.1,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: const Color(0xFF2563EB)
                                      .withValues(alpha: 0.08),
                                  blurRadius: 4,
                                  offset: const Offset(0, 2),
                                ),
                              ],
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.calendar_month_outlined,
                                  size: 14,
                                  color: Color(0xFF10B981),
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  selectedLabel,
                                  style: GoogleFonts.poppins(
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w600,
                                    color: _isDarkMode
                                        ? Colors.white
                                        : const Color(0xFF1E293B),
                                  ),
                                ),
                                const SizedBox(width: 3),
                                const Icon(
                                  Icons.keyboard_arrow_down_rounded,
                                  size: 16,
                                  color: Color(0xFF2563EB),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                    const SizedBox(width: 6),

                    // Login Info Badge (Inline, compact font)
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 5),
                      decoration: BoxDecoration(
                        color: _isDarkMode
                            ? const Color(0xFF1E293B)
                            : Colors.white,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: _isDarkMode
                              ? const Color(0xFF334155)
                              : const Color(0xFFE2E8F0),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.radio_button_unchecked,
                            size: 11,
                            color: Color(0xFF10B981),
                          ),
                          const SizedBox(width: 4),
                          Text(
                            "Login = Under Process / Sent to Bank",
                            style: GoogleFonts.poppins(
                              fontSize: 9.5,
                              fontWeight: FontWeight.w500,
                              color: _isDarkMode
                                  ? Colors.grey.shade300
                                  : const Color(0xFF475569),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),

              // Loan Pipeline Cards (All 8 categories matching screenshot)
              LoanPipelineCard(
                title: "Used Car Loan",
                icon: Icons.directions_car,
                badgeColor: const Color(0xFF2563EB),
                stats: stats.usedCarLoans,
                isDarkMode: _isDarkMode,
                onTap: () => _navigateToLeads("Used Car Loan"),
                onViewLoggedIn: () =>
                    _navigateToLeadCards("Used Car Loan", loggedInOnly: true),
                onAllLeads: () => _navigateToLeadCards("Used Car Loan"),
              ),
              LoanPipelineCard(
                title: "New Car Loan",
                icon: Icons.electric_car,
                badgeColor: const Color(0xFF16A34A),
                stats: stats.newCarLoans,
                isDarkMode: _isDarkMode,
                onTap: () => _navigateToLeads("New Car Loan"),
                onViewLoggedIn: () =>
                    _navigateToLeadCards("New Car Loan", loggedInOnly: true),
                onAllLeads: () => _navigateToLeadCards("New Car Loan"),
              ),
              LoanPipelineCard(
                title: "BT & Top-Up Loan",
                icon: Icons.swap_horiz_rounded,
                badgeColor: const Color(0xFF9333EA),
                stats: stats.btTopupLoans,
                isDarkMode: _isDarkMode,
                onTap: () => _navigateToLeads("BT & Top-Up Loan"),
                onViewLoggedIn: () => _navigateToLeadCards("BT & Top-Up Loan",
                    loggedInOnly: true),
                onAllLeads: () => _navigateToLeadCards("BT & Top-Up Loan"),
              ),
              LoanPipelineCard(
                title: "Car Loan Refinance",
                icon: Icons.published_with_changes,
                badgeColor: const Color(0xFFD97706),
                stats: stats.refinanceLoans,
                isDarkMode: _isDarkMode,
                onTap: () => _navigateToLeads("Refinance"),
                onViewLoggedIn: () =>
                    _navigateToLeadCards("Refinance", loggedInOnly: true),
                onAllLeads: () => _navigateToLeadCards("Refinance"),
              ),
              LoanPipelineCard(
                title: "Personal Loan",
                icon: Icons.person_outline_rounded,
                badgeColor: const Color(0xFF0284C7),
                stats: stats.personalLoans,
                isDarkMode: _isDarkMode,
                onTap: () => _navigateToLeads("Personal Loan"),
                onViewLoggedIn: () =>
                    _navigateToLeadCards("Personal Loan", loggedInOnly: true),
                onAllLeads: () => _navigateToLeadCards("Personal Loan"),
              ),
              LoanPipelineCard(
                title: "Business Loan",
                icon: Icons.business_center_outlined,
                badgeColor: const Color(0xFF4F46E5),
                stats: stats.businessLoans,
                isDarkMode: _isDarkMode,
                onTap: () => _navigateToLeads("Business Loan"),
                onViewLoggedIn: () =>
                    _navigateToLeadCards("Business Loan", loggedInOnly: true),
                onAllLeads: () => _navigateToLeadCards("Business Loan"),
              ),
              LoanPipelineCard(
                title: "Home Loan",
                icon: Icons.home_outlined,
                badgeColor: const Color(0xFFDB2777),
                stats: stats.homeLoans,
                isDarkMode: _isDarkMode,
                onTap: () => _navigateToLeads("Home Loan"),
                onViewLoggedIn: () =>
                    _navigateToLeadCards("Home Loan", loggedInOnly: true),
                onAllLeads: () => _navigateToLeadCards("Home Loan"),
              ),
              LoanPipelineCard(
                title: "Loan Against Property",
                icon: Icons.account_balance_outlined,
                badgeColor: const Color(0xFF0D9488),
                stats: stats.lapLoans,
                isDarkMode: _isDarkMode,
                onTap: () => _navigateToLeads("Loan Against Property"),
                onViewLoggedIn: () => _navigateToLeadCards(
                    "Loan Against Property",
                    loggedInOnly: true),
                onAllLeads: () => _navigateToLeadCards("Loan Against Property"),
              ),
              const SizedBox(height: 24),

              // 4. Leads Management Overview Section
              Row(
                children: [
                  const Icon(Icons.assignment_outlined,
                      size: 20, color: Color(0xFF10B981)),
                  const SizedBox(width: 8),
                  Text(
                    "Leads Management Overview",
                    style: GoogleFonts.poppins(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: _isDarkMode ? Colors.white : Colors.black87,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                physics: const BouncingScrollPhysics(),
                child: Row(
                  children: [
                    // All Loan Leads Button
                    GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => _navigateToLeads("All"),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 9, vertical: 7),
                        decoration: BoxDecoration(
                          color: const Color(0xFF0284C7),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.format_list_bulleted_rounded,
                                size: 13, color: Colors.white),
                            const SizedBox(width: 4),
                            Text(
                              "All Loan Leads",
                              style: GoogleFonts.poppins(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w600,
                                color: Colors.white,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),

                    // Insurance (10) Button
                    GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: _navigateToInsurance,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 9, vertical: 7),
                        decoration: BoxDecoration(
                          color: _isDarkMode
                              ? const Color(0xFF083344)
                              : const Color(0xFFECFEFF),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: const Color(0xFF06B6D4)),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.shield_outlined,
                                size: 13, color: Color(0xFF06B6D4)),
                            const SizedBox(width: 4),
                            Text(
                              "Insurance (${stats.insuranceLeads})",
                              style: GoogleFonts.poppins(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w600,
                                color: const Color(0xFF06B6D4),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),

                    // Contacts (5) Button
                    GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: _navigateToContacts,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 9, vertical: 7),
                        decoration: BoxDecoration(
                          color: _isDarkMode
                              ? const Color(0xFF2E1065)
                              : const Color(0xFFFAF5FF),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: const Color(0xFF8B5CF6)),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.mail_outline_rounded,
                                size: 13, color: Color(0xFF8B5CF6)),
                            const SizedBox(width: 4),
                            Text(
                              "Contacts (${stats.contactEnquiries})",
                              style: GoogleFonts.poppins(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w600,
                                color: const Color(0xFF8B5CF6),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),

              // Overview Cards 2x2 Grid (Compact Box Size)
              GridView.count(
                crossAxisCount: 2,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                mainAxisSpacing: 8,
                crossAxisSpacing: 8,
                childAspectRatio: 1.62,
                children: [
                  _buildOverviewCard(
                    title: "TOTAL LOAN LEADS",
                    titleColor: const Color(0xFF10B981),
                    count: "${stats.totalLeads}",
                    countColor:
                        _isDarkMode ? Colors.white : const Color(0xFF1E293B),
                    subtitle: "Across all loan products",
                    icon: Icons.folder_open_outlined,
                    iconColor: const Color(0xFF2563EB),
                    iconBgColor: _isDarkMode
                        ? const Color(0xFF1E3A8A).withValues(alpha: 0.3)
                        : const Color(0xFFEFF6FF),
                    accentBarColor: const Color(0xFF2563EB),
                    onTap: () => _navigateToLeads("All"),
                  ),
                  _buildOverviewCard(
                    title: "TOTAL FILES LOGGED IN",
                    titleColor: const Color(0xFF06B6D4),
                    count: "${stats.totalLogins}",
                    countColor: const Color(0xFF06B6D4),
                    subtitle: "Active in bank processing",
                    icon: Icons.near_me_outlined,
                    iconColor: const Color(0xFF06B6D4),
                    iconBgColor: _isDarkMode
                        ? const Color(0xFF083344)
                        : const Color(0xFFECFEFF),
                    accentBarColor: const Color(0xFF06B6D4),
                    onTap: () => _navigateToLeads("All"),
                  ),
                  _buildOverviewCard(
                    title: "DISBURSED LEADS",
                    titleColor: const Color(0xFF10B981),
                    count: "${stats.totalDisbursed}",
                    countColor: const Color(0xFF0D9488),
                    subtitle: "Disbursement completed",
                    icon: Icons.paid_outlined,
                    iconColor: const Color(0xFF10B981),
                    iconBgColor: _isDarkMode
                        ? const Color(0xFF064E3B).withValues(alpha: 0.3)
                        : const Color(0xFFF0FDF4),
                    accentBarColor: const Color(0xFF10B981),
                    onTap: () => _navigateToLeads("Disbursed"),
                  ),
                  _buildOverviewCard(
                    title: "ENQUIRIES & SUPPORT",
                    titleColor: const Color(0xFF6366F1),
                    count: "${stats.insuranceLeads + stats.contactEnquiries}",
                    countColor:
                        _isDarkMode ? Colors.white : const Color(0xFF1E293B),
                    subtitle:
                        "${stats.insuranceLeads} Insurance • ${stats.contactEnquiries} Contact",
                    icon: Icons.headset_mic_outlined,
                    iconColor: const Color(0xFF10B981),
                    iconBgColor: _isDarkMode
                        ? const Color(0xFF064E3B).withValues(alpha: 0.3)
                        : const Color(0xFFF0FDFA),
                    accentBarColor: const Color(0xFF6366F1),
                    onTap: _showEnquiriesSupportSheet,
                  ),
                ],
              ),
              const SizedBox(height: 30),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _openSearchableMonthSheet(
    List<MapEntry<String, String>> entries,
    String selectedKey,
  ) async {
    final selected = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: _isDarkMode ? const Color(0xFF1E293B) : Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (_) => _SearchableMonthSheet(
        entries: entries,
        selectedKey: selectedKey,
        isDark: _isDarkMode,
      ),
    );
    if (!mounted || selected == null) return;
    setState(() {
      _selectedTimeFilter = selected;
    });
    context
        .read<AdminDashboardViewModel>()
        .setMonthFilter(selected.isEmpty ? null : selected);
  }
}

class _SearchableMonthSheet extends StatefulWidget {
  final List<MapEntry<String, String>> entries;
  final String selectedKey;
  final bool isDark;

  const _SearchableMonthSheet({
    required this.entries,
    required this.selectedKey,
    required this.isDark,
  });

  @override
  State<_SearchableMonthSheet> createState() => _SearchableMonthSheetState();
}

class _SearchableMonthSheetState extends State<_SearchableMonthSheet> {
  final TextEditingController _searchCtrl = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _query.isEmpty
        ? widget.entries
        : widget.entries
            .where((e) =>
                e.value.toLowerCase().contains(_query.toLowerCase()) ||
                e.key.toLowerCase().contains(_query.toLowerCase()))
            .toList();
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final topPadding = MediaQuery.viewPaddingOf(context).top;
    final screenHeight = MediaQuery.sizeOf(context).height;
    final fixedHeight = (screenHeight * 0.48).clamp(
        260.0, (screenHeight - topPadding - 96).clamp(260.0, screenHeight));

    return SafeArea(
      top: false,
      child: SizedBox(
        height: fixedHeight,
        child: Column(
          children: [
            const SizedBox(height: 10),
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: widget.isDark
                    ? const Color(0xFF475569)
                    : const Color(0xFFCBD5E1),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: TextField(
                controller: _searchCtrl,
                onChanged: (val) => setState(() => _query = val.trim()),
                style: GoogleFonts.poppins(
                  fontSize: 13.5,
                  color: widget.isDark ? Colors.white : const Color(0xFF0F172A),
                ),
                decoration: InputDecoration(
                  hintText: "Search month...",
                  hintStyle: GoogleFonts.poppins(
                    fontSize: 13,
                    color: const Color(0xFF94A3B8),
                  ),
                  prefixIcon: const Icon(
                    Icons.search_rounded,
                    size: 20,
                    color: Color(0xFF64748B),
                  ),
                  suffixIcon: _query.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.close, size: 18),
                          onPressed: () {
                            _searchCtrl.clear();
                            setState(() => _query = '');
                          },
                        )
                      : null,
                  isDense: true,
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: BorderSide(
                      color: widget.isDark
                          ? const Color(0xFF334155)
                          : const Color(0xFFCBD5E1),
                    ),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: BorderSide(
                      color: widget.isDark
                          ? const Color(0xFF334155)
                          : const Color(0xFFE2E8F0),
                    ),
                  ),
                ),
              ),
            ),
            Expanded(
              child: Padding(
                padding: EdgeInsets.only(bottom: bottomInset),
                child: filtered.isEmpty
                    ? Center(
                        child: Text(
                          "No month found",
                          style: GoogleFonts.poppins(
                            fontSize: 13,
                            color: const Color(0xFF94A3B8),
                          ),
                        ),
                      )
                    : ListView.separated(
                        itemCount: filtered.length,
                        separatorBuilder: (_, __) => Divider(
                          height: 1,
                          color: widget.isDark
                              ? const Color(0xFF334155)
                              : const Color(0xFFF1F5F9),
                        ),
                        itemBuilder: (_, i) {
                          final entry = filtered[i];
                          final isSelected = entry.key == widget.selectedKey;
                          return ListTile(
                            dense: true,
                            title: Text(
                              entry.value,
                              style: GoogleFonts.poppins(
                                fontSize: 13.5,
                                fontWeight: isSelected
                                    ? FontWeight.w600
                                    : FontWeight.w400,
                                color: isSelected
                                    ? const Color(0xFF2563EB)
                                    : (widget.isDark
                                        ? Colors.white
                                        : const Color(0xFF0F172A)),
                              ),
                            ),
                            trailing: isSelected
                                ? const Icon(
                                    Icons.check_circle_rounded,
                                    size: 18,
                                    color: Color(0xFF2563EB),
                                  )
                                : null,
                            onTap: () {
                              FocusScope.of(context).unfocus();
                              Navigator.pop(context, entry.key);
                            },
                          );
                        },
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
