import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/rbac_helper.dart';
import '../../models/testimonial_item_model.dart';
import '../../viewmodels/cms_viewmodel.dart';
import '../../viewmodels/theme_viewmodel.dart';
import '../widgets/crm_drawer.dart';
import '../widgets/custom_back_button.dart';
import '../widgets/admin_profile_avatar.dart';
import 'edit_testimonial_screen.dart';

export '../../models/testimonial_item_model.dart';

class TestimonialsScreen extends StatefulWidget {
  const TestimonialsScreen({super.key});

  @override
  State<TestimonialsScreen> createState() => _TestimonialsScreenState();
}

class _TestimonialsScreenState extends State<TestimonialsScreen> {
  bool get _isDarkMode => context.watch<ThemeViewModel>().isDarkMode;
  String _searchQuery = "";
  final Set<String> _togglingStatusIds = {};

  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        context.read<CmsViewModel>().fetchTestimonials();
      }
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<TestimonialItem> _filterList(List<TestimonialItem> items) {
    if (_searchQuery.trim().isEmpty) return items;
    final q = _searchQuery.toLowerCase();
    return items.where((item) {
      return item.name.toLowerCase().contains(q) ||
          item.feedback.toLowerCase().contains(q);
    }).toList();
  }

  void _openAddTestimonialScreen() async {
    final newItem = TestimonialItem(
      id: "TEST-${DateTime.now().millisecondsSinceEpoch}",
      name: "",
      rating: 5,
      isActive: true,
      feedback: "",
    );
    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => EditTestimonialScreen(
          testimonial: newItem,
          isAdd: true,
        ),
      ),
    );
    if (result == true && mounted) {
      context.read<CmsViewModel>().fetchTestimonials();
    }
  }

  Future<void> _toggleTestimonialStatus(TestimonialItem item) async {
    final targetId = item.id.trim();
    if (targetId.isEmpty) return;

    setState(() => _togglingStatusIds.add(targetId));
    try {
      final updatedActive =
          await context.read<CmsViewModel>().toggleTestimonialStatus(item);
      if (!mounted) return;
      if (updatedActive != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              "Testimonial marked as ${updatedActive ? 'Active' : 'Inactive'}",
            ),
            backgroundColor: updatedActive
                ? const Color(0xFF10B981)
                : const Color(0xFFEF4D56),
            duration: const Duration(seconds: 2),
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString().replaceFirst('Exception: ', '')),
          backgroundColor: const Color(0xFFEF4D56),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _togglingStatusIds.remove(targetId));
      }
    }
  }

  void _deleteTestimonial(TestimonialItem item) {
    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: _isDarkMode ? const Color(0xFF1E293B) : Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        clipBehavior: Clip.antiAlias,
        insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              color: const Color(0xFFEF4D56),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    "Confirm Delete?",
                    style: GoogleFonts.poppins(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  InkWell(
                    onTap: () => Navigator.pop(ctx),
                    child: const Icon(Icons.close, color: Colors.white, size: 20),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 20, 16, 28),
              child: Text(
                "This action cannot be undone. Checks for dependencies will be performed.",
                style: GoogleFonts.poppins(
                  fontSize: 14,
                  color: _isDarkMode ? Colors.white70 : const Color(0xFF4A5568),
                  height: 1.4,
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF95A0C5),
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
                    ),
                    onPressed: () => Navigator.pop(ctx),
                    child: Text(
                      "Cancel",
                      style: GoogleFonts.poppins(
                        color: Colors.white,
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFEF4D56),
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
                    ),
                    onPressed: () async {
                      final messenger = ScaffoldMessenger.of(context);
                      final vm = context.read<CmsViewModel>();
                      Navigator.pop(ctx);
                      try {
                        await vm.deleteTestimonial(item.id);
                        messenger.showSnackBar(
                          const SnackBar(
                            content: Text("Testimonial deleted successfully!"),
                            backgroundColor: Color(0xFFDC2626),
                          ),
                        );
                      } catch (e) {
                        messenger.showSnackBar(
                          SnackBar(
                            content: Text(e.toString().replaceFirst('Exception: ', '')),
                            backgroundColor: const Color(0xFFDC2626),
                          ),
                        );
                      }
                    },
                    child: Text(
                      "Delete",
                      style: GoogleFonts.poppins(
                        color: Colors.white,
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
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

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<CmsViewModel>();
    final displayedList = _filterList(vm.testimonials);

    return Scaffold(
      backgroundColor:
          _isDarkMode ? const Color(0xFF0F172A) : AppColors.background,
      drawer: const CrmDrawer(),
      appBar: AppBar(
        backgroundColor: _isDarkMode ? const Color(0xFF1E293B) : Colors.white,
        elevation: 0.5,
        leading: CustomBackButton(isDarkMode: _isDarkMode),
        title: Text(
          "Testimonials",
          style: GoogleFonts.poppins(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: _isDarkMode ? Colors.white : const Color(0xFF0F172A),
          ),
        ),
        actions: [
          const AdminProfileAvatar(),
          const SizedBox(width: 14),
        ],
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // 1. Search TextField (Full Width, 12px spacing top and bottom)
                TextField(
                  controller: _searchController,
                  onChanged: (val) {
                    setState(() {
                      _searchQuery = val;
                    });
                  },
                  style: GoogleFonts.poppins(
                    fontSize: 13,
                    color: _isDarkMode ? Colors.white : Colors.black87,
                  ),
                  decoration: InputDecoration(
                    hintText: "Search...",
                    hintStyle: GoogleFonts.poppins(
                      fontSize: 13,
                      color: const Color(0xFF94A3B8),
                    ),
                    prefixIcon: Icon(
                      Icons.search,
                      size: 20,
                      color: _isDarkMode
                          ? Colors.grey.shade400
                          : const Color(0xFF003366),
                    ),
                    suffixIcon: _searchController.text.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear, size: 18),
                            onPressed: () {
                              _searchController.clear();
                              setState(() {
                                _searchQuery = "";
                              });
                            },
                          )
                        : null,
                    filled: true,
                    fillColor: _isDarkMode
                        ? const Color(0xFF1E293B)
                        : const Color(0xFFF8FAFC),
                    contentPadding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 10),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: BorderSide(
                        color: _isDarkMode
                            ? const Color(0xFF334155)
                            : const Color(0xFFE2E8F0),
                      ),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: BorderSide(
                        color: _isDarkMode
                            ? const Color(0xFF334155)
                            : const Color(0xFFE2E8F0),
                      ),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: BorderSide(
                        color: _isDarkMode
                            ? const Color(0xFF00A3FF)
                            : const Color(0xFF003366),
                        width: 1.5,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),

                // 2. Count & Compact "+ Add New" Row
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        displayedList.isEmpty
                            ? "No Testimonials"
                            : displayedList.length == 1
                                ? "1 Testimonial"
                                : "${displayedList.length} Testimonials",
                        style: GoogleFonts.poppins(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: _isDarkMode ? Colors.white : AppColors.text,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (RbacHelper.hasActionAccess(
                        context, 'testimonials', 'add',
                        listen: true)) ...[
                      const SizedBox(width: 10),
                      SizedBox(
                        height: 38,
                        child: ElevatedButton.icon(
                          onPressed: _openAddTestimonialScreen,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primary,
                            foregroundColor: Colors.white,
                            elevation: 0,
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                          icon: const Icon(Icons.add,
                              size: 16, color: Colors.white),
                          label: Text(
                            "Add New",
                            style: GoogleFonts.poppins(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),

          // 3. Testimonial Cards List
          Expanded(
            child: vm.isTestimonialsLoading && vm.testimonials.isEmpty
                ? const Center(
                    child: CircularProgressIndicator(color: AppColors.primary),
                  )
                : vm.testimonialsError != null && vm.testimonials.isEmpty
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.error_outline,
                                size: 42,
                                color: Color(0xFFDC2626),
                              ),
                              const SizedBox(height: 10),
                              Text(
                                vm.testimonialsError!,
                                textAlign: TextAlign.center,
                                style: GoogleFonts.poppins(
                                  fontSize: 13,
                                  color: _isDarkMode
                                      ? Colors.white70
                                      : const Color(0xFF334155),
                                ),
                              ),
                              const SizedBox(height: 12),
                              ElevatedButton.icon(
                                onPressed: vm.fetchTestimonials,
                                icon: const Icon(Icons.refresh, size: 16),
                                label: const Text("Retry"),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AppColors.primary,
                                  foregroundColor: Colors.white,
                                ),
                              ),
                            ],
                          ),
                        ),
                      )
                    : displayedList.isEmpty
                        ? Padding(
                            padding: const EdgeInsets.symmetric(vertical: 40),
                            child: Center(
                              child: Column(
                                children: [
                                  Icon(
                                    Icons.chat_bubble_outline_rounded,
                                    size: 44,
                                    color: _isDarkMode
                                        ? Colors.grey.shade600
                                        : Colors.grey.shade400,
                                  ),
                                  const SizedBox(height: 10),
                                  Text(
                                    "No Testimonials Found",
                                    style: GoogleFonts.poppins(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w600,
                                      color: _isDarkMode
                                          ? Colors.grey.shade400
                                          : Colors.grey.shade600,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          )
                        : RefreshIndicator(
                            color: AppColors.primary,
                            onRefresh: vm.fetchTestimonials,
                            child: ListView.builder(
                              physics: const AlwaysScrollableScrollPhysics(),
                              padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
                              itemCount: displayedList.length,
                              itemBuilder: (ctx, index) {
                      final item = displayedList[index];

                      return Container(
                        margin: const EdgeInsets.only(bottom: 12),
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: _isDarkMode
                              ? const Color(0xFF1E293B)
                              : Colors.white,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: _isDarkMode
                                ? const Color(0xFF334155)
                                : const Color(0xFFE2E8F0),
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black
                                  .withValues(alpha: _isDarkMode ? 0.2 : 0.03),
                              blurRadius: 8,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Row: Avatar + (Badges & Name & Stars)
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                // Circular Avatar (Photo or First Letter Fallback)
                                Builder(
                                  builder: (_) {
                                    final letter = Text(
                                      item.name.isNotEmpty
                                          ? item.name[0].toUpperCase()
                                          : "S",
                                      style: GoogleFonts.poppins(
                                        fontSize: 15,
                                        fontWeight: FontWeight.bold,
                                        color: _isDarkMode
                                            ? Colors.white70
                                            : const Color(0xFF475569),
                                      ),
                                    );
                                    final photo = item.photoPath?.trim() ?? '';
                                    return Container(
                                      width: 44,
                                      height: 44,
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        color: _isDarkMode
                                            ? const Color(0xFF334155)
                                            : const Color(0xFFE2E8F0),
                                      ),
                                      alignment: Alignment.center,
                                      child: photo.isNotEmpty
                                          ? ClipOval(
                                              child: photo.startsWith('http')
                                                  ? Image.network(
                                                      photo,
                                                      width: 44,
                                                      height: 44,
                                                      fit: BoxFit.cover,
                                                      errorBuilder:
                                                          (_, __, ___) =>
                                                              letter,
                                                    )
                                                  : Image.asset(
                                                      photo,
                                                      width: 44,
                                                      height: 44,
                                                      fit: BoxFit.cover,
                                                      errorBuilder:
                                                          (_, __, ___) =>
                                                              letter,
                                                    ),
                                            )
                                          : letter,
                                    );
                                  },
                                ),
                                const SizedBox(width: 12),

                                // Badges & Name & Stars
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      // Badges: Active/Inactive (Left) + S.N. (Right)
                                      Row(
                                        children: [
                                          Builder(
                                            builder: (_) {
                                              final isToggling =
                                                  _togglingStatusIds
                                                      .contains(item.id);
                                              final chipColor = item.isActive
                                                  ? AppColors.chipActiveText
                                                  : AppColors.chipInactiveText;
                                              final canStatus =
                                                  RbacHelper.hasActionAccess(
                                                      context,
                                                      'testimonials',
                                                      'status');
                                              return InkWell(
                                                onTap: (isToggling || !canStatus)
                                                    ? null
                                                    : () =>
                                                        _toggleTestimonialStatus(
                                                            item),
                                                borderRadius:
                                                    BorderRadius.circular(6),
                                                child: Container(
                                                  padding: const EdgeInsets
                                                      .symmetric(
                                                      horizontal: 8,
                                                      vertical: 2.5),
                                                  decoration: BoxDecoration(
                                                    color: item.isActive
                                                        ? AppColors.chipActiveBg
                                                        : AppColors
                                                            .chipInactiveBg,
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                            6),
                                                  ),
                                                  child: isToggling
                                                      ? SizedBox(
                                                          width: 11,
                                                          height: 11,
                                                          child:
                                                              CircularProgressIndicator(
                                                            strokeWidth: 1.6,
                                                            color: chipColor,
                                                          ),
                                                        )
                                                      : Text(
                                                          item.isActive
                                                              ? "Active"
                                                              : "Inactive",
                                                          style: GoogleFonts
                                                              .poppins(
                                                            fontSize: 10.5,
                                                            fontWeight:
                                                                FontWeight.w700,
                                                            color: chipColor,
                                                          ),
                                                        ),
                                                ),
                                              );
                                            },
                                          ),
                                          const Spacer(),
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                                horizontal: 8, vertical: 2),
                                            decoration: BoxDecoration(
                                              color: _isDarkMode
                                                  ? const Color(0xFF0284C7)
                                                      .withValues(alpha: 0.2)
                                                  : const Color(0xFFEFF6FF),
                                              borderRadius:
                                                  BorderRadius.circular(6),
                                              border: Border.all(
                                                color: _isDarkMode
                                                    ? const Color(0xFF0284C7)
                                                        .withValues(alpha: 0.4)
                                                    : const Color(0xFFBFDBFE),
                                              ),
                                            ),
                                            child: Text(
                                              "${index + 1}",
                                              style: GoogleFonts.poppins(
                                                fontSize: 10.5,
                                                fontWeight: FontWeight.w700,
                                                color: _isDarkMode
                                                    ? const Color(0xFF38BDF8)
                                                    : const Color(0xFF0284C7),
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 6),

                                      // Customer Name
                                      Text(
                                        item.name,
                                        style: GoogleFonts.poppins(
                                          fontSize: 13.5,
                                          fontWeight: FontWeight.w700,
                                          color: _isDarkMode
                                              ? Colors.white
                                              : const Color(0xFF0F172A),
                                        ),
                                      ),
                                      const SizedBox(height: 4),

                                      // Gold Rating Stars
                                      Row(
                                        children: List.generate(5, (starIdx) {
                                          return Icon(
                                            starIdx < item.rating
                                                ? Icons.star_rounded
                                                : Icons.star_outline_rounded,
                                            size: 18,
                                            color: const Color(0xFFF59E0B),
                                          );
                                        }),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),

                            // Divider
                            Divider(
                              height: 1,
                              thickness: 1,
                              color: _isDarkMode
                                  ? const Color(0xFF334155)
                                  : const Color(0xFFF1F5F9),
                            ),
                            const SizedBox(height: 8),

                            // Card Footer: Action Label + Action Icons
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  "Action",
                                  style: GoogleFonts.poppins(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w600,
                                    color: _isDarkMode
                                        ? Colors.white70
                                        : const Color(0xFF475569),
                                  ),
                                ),
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    if (RbacHelper.hasActionAccess(
                                        context, 'testimonials', 'edit'))
                                      InkWell(
                                        onTap: () async {
                                          TestimonialItem? detail;
                                          try {
                                            detail = await context
                                                .read<CmsViewModel>()
                                                .fetchTestimonialDetail(item.id);
                                          } catch (_) {}
                                          if (!context.mounted) return;
                                          final updated = await Navigator.push(
                                            context,
                                            MaterialPageRoute(
                                              builder: (context) =>
                                                  EditTestimonialScreen(
                                                      testimonial:
                                                          detail ?? item),
                                            ),
                                          );
                                          if (updated == true) {
                                            setState(() {});
                                          }
                                        },
                                        borderRadius: BorderRadius.circular(8),
                                        child: Container(
                                          padding: const EdgeInsets.all(7),
                                          decoration: BoxDecoration(
                                            color: _isDarkMode
                                                ? const Color(0xFF0284C7)
                                                    .withValues(alpha: 0.18)
                                                : const Color(0xFFEFF6FF),
                                            borderRadius:
                                                BorderRadius.circular(8),
                                            border: Border.all(
                                              color: _isDarkMode
                                                  ? const Color(0xFF0284C7)
                                                      .withValues(alpha: 0.45)
                                                  : const Color(0xFFBFDBFE),
                                            ),
                                          ),
                                          child: Icon(
                                            Icons.edit_outlined,
                                            size: 17,
                                            color: _isDarkMode
                                                ? const Color(0xFF38BDF8)
                                                : const Color(0xFF0284C7),
                                          ),
                                        ),
                                      ),
                                    if (RbacHelper.hasActionAccess(
                                            context, 'testimonials', 'edit') &&
                                        RbacHelper.hasActionAccess(
                                            context, 'testimonials', 'delete'))
                                      const SizedBox(width: 8),
                                    if (RbacHelper.hasActionAccess(
                                        context, 'testimonials', 'delete'))
                                      InkWell(
                                        onTap: () => _deleteTestimonial(item),
                                        borderRadius: BorderRadius.circular(8),
                                        child: Container(
                                          padding: const EdgeInsets.all(7),
                                          decoration: BoxDecoration(
                                            color: _isDarkMode
                                                ? const Color(0xFFDC2626)
                                                    .withValues(alpha: 0.18)
                                                : const Color(0xFFFEF2F2),
                                            borderRadius:
                                                BorderRadius.circular(8),
                                            border: Border.all(
                                              color: _isDarkMode
                                                  ? const Color(0xFFDC2626)
                                                      .withValues(alpha: 0.45)
                                                  : const Color(0xFFFECACA),
                                            ),
                                          ),
                                          child: const Icon(
                                            Icons.delete_outline,
                                            size: 17,
                                            color: Color(0xFFDC2626),
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                              ],
                            ),
                          ],
                        ),
                      );
                              },
                            ),
                          ),
          ),
        ],
      ),
    );
  }
}
