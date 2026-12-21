import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/rbac_helper.dart';
import '../../models/flash_news_item_model.dart';
import '../../viewmodels/cms_viewmodel.dart';
import '../../viewmodels/theme_viewmodel.dart';
import '../widgets/crm_drawer.dart';
import '../widgets/custom_back_button.dart';
import '../widgets/admin_profile_avatar.dart';
import 'add_flash_announcement_screen.dart';

export '../../models/flash_news_item_model.dart';

class FlashNewsScreen extends StatefulWidget {
  const FlashNewsScreen({super.key});

  @override
  State<FlashNewsScreen> createState() => _FlashNewsScreenState();
}

class _FlashNewsScreenState extends State<FlashNewsScreen> {
  bool get _isDarkMode => context.watch<ThemeViewModel>().isDarkMode;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        context.read<CmsViewModel>().fetchFlashNews();
      }
    });
  }

  Future<void> _navigateToAdd() async {
    final result = await Navigator.push<dynamic>(
      context,
      MaterialPageRoute(
        builder: (_) => const AddFlashAnnouncementScreen(),
      ),
    );

    if (result == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Flash announcement saved successfully!"),
          backgroundColor: Color(0xFF0F766E),
        ),
      );
    } else if (result is FlashNewsItem && mounted) {
      context.read<CmsViewModel>().addFlashNewsLocal(result);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Flash announcement saved successfully!"),
          backgroundColor: Color(0xFF0F766E),
        ),
      );
    }
  }

  Future<void> _navigateToEdit(FlashNewsItem item) async {
    final result = await Navigator.push<dynamic>(
      context,
      MaterialPageRoute(
        builder: (_) => AddFlashAnnouncementScreen(existingItem: item),
      ),
    );

    if (result == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Flash announcement updated successfully!"),
          backgroundColor: Color(0xFF1E6FD9),
        ),
      );
    } else if (result is FlashNewsItem) {
      setState(() {
        item.text = result.text;
        item.order = result.order;
        item.type = result.type;
        item.linkTarget = result.linkTarget;
        item.isActive = result.isActive;
        item.url = result.url;
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("Flash announcement updated successfully!"),
            backgroundColor: Color(0xFF1E6FD9),
          ),
        );
      }
    }
  }

  void _deleteItem(FlashNewsItem item) {
    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        clipBehavior: Clip.antiAlias,
        backgroundColor: _isDarkMode ? const Color(0xFF1E293B) : Colors.white,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Red Header
            Container(
              color: const Color(0xFFF43F5E),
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
                    child: const Icon(
                      Icons.close,
                      color: Colors.white,
                      size: 20,
                    ),
                  ),
                ],
              ),
            ),
            // Body Content
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 20, 16, 28),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    "This action cannot be undone. Checks for dependencies will be performed.",
                    style: GoogleFonts.poppins(
                      fontSize: 13,
                      color: _isDarkMode
                          ? Colors.grey.shade300
                          : const Color(0xFF475569),
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 24),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      ElevatedButton(
                        onPressed: () => Navigator.pop(ctx),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF94A3B8),
                          elevation: 0,
                          padding: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 10),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(6),
                          ),
                        ),
                        child: Text(
                          "Cancel",
                          style: GoogleFonts.poppins(
                            color: Colors.white,
                            fontWeight: FontWeight.w500,
                            fontSize: 13,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      ElevatedButton(
                        onPressed: () async {
                          final messenger = ScaffoldMessenger.of(context);
                          final vm = context.read<CmsViewModel>();
                          Navigator.pop(ctx);
                          try {
                            await vm.deleteFlashNews(item.id);
                            messenger.showSnackBar(
                              const SnackBar(
                                content: Text("Flash item deleted successfully!"),
                                backgroundColor: Color(0xFFDC2626),
                              ),
                            );
                          } catch (e) {
                            messenger.showSnackBar(
                              SnackBar(
                                content: Text(
                                    e.toString().replaceFirst('Exception: ', '')),
                                backgroundColor: const Color(0xFFDC2626),
                              ),
                            );
                          }
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFFEF4444),
                          elevation: 0,
                          padding: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 10),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(6),
                          ),
                        ),
                        child: Text(
                          "Delete",
                          style: GoogleFonts.poppins(
                            color: Colors.white,
                            fontWeight: FontWeight.w500,
                            fontSize: 13,
                          ),
                        ),
                      ),
                    ],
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
    final flashItems = vm.flashNews;

    return Scaffold(
      backgroundColor:
          _isDarkMode ? const Color(0xFF0F172A) : AppColors.background,
      drawer: const CrmDrawer(),
      appBar: AppBar(
        backgroundColor: _isDarkMode ? const Color(0xFF1E293B) : Colors.white,
        elevation: 0.5,
        leading: CustomBackButton(isDarkMode: _isDarkMode),
        titleSpacing: 0,
        title: FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(
            "Flash News",
            style: GoogleFonts.poppins(
              fontSize: 16.5,
              fontWeight: FontWeight.bold,
              color: _isDarkMode ? Colors.white : const Color(0xFF0F172A),
            ),
            maxLines: 1,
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
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    flashItems.isEmpty
                        ? "No Announcements"
                        : flashItems.length == 1
                            ? "1 Announcement"
                            : "${flashItems.length} Announcements",
                    style: GoogleFonts.poppins(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: _isDarkMode ? Colors.white : AppColors.text,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                if (RbacHelper.hasActionAccess(context, 'flash_news', 'add',
                    listen: true)) ...[
                  const SizedBox(width: 10),
                  SizedBox(
                    height: 38,
                    child: ElevatedButton.icon(
                      onPressed: _navigateToAdd,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      icon: const Icon(Icons.add, size: 16, color: Colors.white),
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
          ),

          // 4. Flash Items List
          Expanded(
            child: vm.isFlashNewsLoading && flashItems.isEmpty
                ? const Center(
                    child: CircularProgressIndicator(color: AppColors.primary),
                  )
                : vm.flashNewsError != null && flashItems.isEmpty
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
                                vm.flashNewsError!,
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
                                onPressed: vm.fetchFlashNews,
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
                    : flashItems.isEmpty
                        ? Padding(
                            padding: const EdgeInsets.symmetric(vertical: 40),
                            child: Center(
                              child: Column(
                                children: [
                                  Icon(
                                    Icons.campaign_outlined,
                                    size: 44,
                                    color: _isDarkMode
                                        ? Colors.grey.shade600
                                        : Colors.grey.shade400,
                                  ),
                                  const SizedBox(height: 10),
                                  Text(
                                    "No Flash Announcements",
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
                            onRefresh: vm.fetchFlashNews,
                            child: ListView.builder(
                              physics: const AlwaysScrollableScrollPhysics(),
                              padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
                              itemCount: flashItems.length,
                              itemBuilder: (ctx, index) {
                                final item = flashItems[index];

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
                            // Row 1: Badges Row (Order 0 + T Text Only on Left, ● Active on Right)
                            Row(
                              children: [
                                // Order N Badge
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 8, vertical: 2.5),
                                  decoration: BoxDecoration(
                                    color: _isDarkMode
                                        ? const Color(0xFF334155)
                                        : const Color(0xFFF1F5F9),
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Text(
                                    "Order ${item.order}",
                                    style: GoogleFonts.poppins(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w600,
                                      color: _isDarkMode
                                          ? Colors.white70
                                          : const Color(0xFF334155),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),

                                // Type Badge (Link / Text)
                                Builder(
                                  builder: (_) {
                                    final rawType = item.type.trim();
                                    final isLinkType = rawType
                                        .toLowerCase()
                                        .contains('link');
                                    final displayType = rawType.isEmpty
                                        ? "Text"
                                        : "${rawType[0].toUpperCase()}${rawType.substring(1)}";
                                    final isImageType =
                                        rawType.toLowerCase().contains('image');
                                    final isPdfType =
                                        rawType.toLowerCase().contains('pdf');
                                    final badgeBg = isImageType
                                        ? (_isDarkMode
                                            ? const Color(0xFF064E3B)
                                            : const Color(0xFFECFDF5))
                                        : isPdfType
                                            ? (_isDarkMode
                                                ? const Color(0xFF7F1D1D)
                                                : const Color(0xFFFEF2F2))
                                            : isLinkType
                                                ? (_isDarkMode
                                                    ? const Color(0xFF1E3A8A)
                                                        .withValues(alpha: 0.35)
                                                    : const Color(0xFFEFF6FF))
                                                : (_isDarkMode
                                                    ? const Color(0xFF334155)
                                                    : const Color(0xFFF1F5F9));
                                    final badgeFg = isImageType
                                        ? (_isDarkMode
                                            ? const Color(0xFF6EE7B7)
                                            : const Color(0xFF059669))
                                        : isPdfType
                                            ? (_isDarkMode
                                                ? const Color(0xFFFCA5A5)
                                                : const Color(0xFFDC2626))
                                            : isLinkType
                                                ? (_isDarkMode
                                                    ? const Color(0xFF60A5FA)
                                                    : const Color(0xFF2563EB))
                                                : (_isDarkMode
                                                    ? Colors.white70
                                                    : const Color(0xFF475569));
                                    return Container(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 8, vertical: 2.5),
                                      decoration: BoxDecoration(
                                        color: badgeBg,
                                        borderRadius: BorderRadius.circular(6),
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Icon(
                                            isImageType
                                                ? Icons.image_outlined
                                                : isPdfType
                                                    ? Icons
                                                        .picture_as_pdf_outlined
                                                    : isLinkType
                                                        ? Icons.link_rounded
                                                        : Icons
                                                            .text_fields_rounded,
                                            size: 13,
                                            color: badgeFg,
                                          ),
                                          const SizedBox(width: 4),
                                          Text(
                                            displayType,
                                            style: GoogleFonts.poppins(
                                              fontSize: 11,
                                              fontWeight: FontWeight.w600,
                                              color: badgeFg,
                                            ),
                                          ),
                                        ],
                                      ),
                                    );
                                  },
                                ),
                                const Spacer(),

                                // Active / Inactive Badge with Bullet Dot (Tappable Toggle)
                                InkWell(
                                  borderRadius: BorderRadius.circular(12),
                                  onTap: RbacHelper.hasActionAccess(
                                          context, 'flash_news', 'status')
                                      ? () async {
                                    final vm = context.read<CmsViewModel>();
                                    final newStatus =
                                        await vm.toggleFlashNewsStatus(item);
                                    if (!context.mounted) return;
                                    if (newStatus != null) {
                                      ScaffoldMessenger.of(context)
                                          .showSnackBar(
                                        SnackBar(
                                          content: Text(
                                            newStatus
                                                ? "Flash news activated"
                                                : "Flash news deactivated",
                                          ),
                                          backgroundColor:
                                              const Color(0xFF10B981),
                                        ),
                                      );
                                    } else {
                                      ScaffoldMessenger.of(context)
                                          .showSnackBar(
                                        const SnackBar(
                                          content: Text(
                                              "Failed to update status"),
                                          backgroundColor: Color(0xFFEF4444),
                                        ),
                                      );
                                    }
                                  }
                                      : null,
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 9, vertical: 3),
                                    decoration: BoxDecoration(
                                      color: item.isActive
                                          ? AppColors.chipActiveBg
                                          : AppColors.chipInactiveBg,
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Container(
                                          width: 6,
                                          height: 6,
                                          decoration: BoxDecoration(
                                            color: item.isActive
                                                ? AppColors.chipActiveText
                                                : AppColors.chipInactiveText,
                                            shape: BoxShape.circle,
                                          ),
                                        ),
                                        const SizedBox(width: 5),
                                        Text(
                                          item.isActive ? "Active" : "Inactive",
                                          style: GoogleFonts.poppins(
                                            fontSize: 11,
                                            fontWeight: FontWeight.w600,
                                            color: item.isActive
                                                ? AppColors.chipActiveText
                                                : AppColors.chipInactiveText,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),

                            // Announcement Text
                            Text(
                              item.text,
                              style: GoogleFonts.poppins(
                                fontSize: 13.5,
                                fontWeight: FontWeight.bold,
                                color: _isDarkMode
                                    ? Colors.white
                                    : const Color(0xFF0F172A),
                                height: 1.35,
                              ),
                            ),
                            if (item.type.toLowerCase().contains('pdf')) ...[
                              const SizedBox(height: 6),
                              InkWell(
                                onTap: () async {
                                  final rawUrl = item.url?.trim() ?? '';
                                  if (rawUrl.isEmpty) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                        content: Text("PDF URL not available"),
                                      ),
                                    );
                                    return;
                                  }
                                  final uri = Uri.tryParse(rawUrl);
                                  if (uri != null) {
                                    bool launched = false;
                                    try {
                                      launched = await launchUrl(
                                        uri,
                                        mode: LaunchMode.externalApplication,
                                      );
                                    } catch (_) {}
                                    if (!launched) {
                                      try {
                                        launched = await launchUrl(
                                          uri,
                                          mode: LaunchMode.platformDefault,
                                        );
                                      } catch (_) {}
                                    }
                                    if (!launched && context.mounted) {
                                      ScaffoldMessenger.of(context)
                                          .showSnackBar(
                                        const SnackBar(
                                          content: Text("Could not open PDF"),
                                        ),
                                      );
                                    }
                                  }
                                },
                                borderRadius: BorderRadius.circular(4),
                                child: Padding(
                                  padding:
                                      const EdgeInsets.symmetric(vertical: 2),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const Icon(
                                        Icons.picture_as_pdf_outlined,
                                        size: 14,
                                        color: Color(0xFFEF4444),
                                      ),
                                      const SizedBox(width: 5),
                                      Text(
                                        "View / Download PDF File",
                                        style: GoogleFonts.poppins(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w500,
                                          color: const Color(0xFFEF4444),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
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

                            // Row 3: Target Chip (Left) + Edit & Delete Icons (Right)
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 8, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: _isDarkMode
                                        ? const Color(0xFF334155)
                                        : const Color(0xFFF8FAFC),
                                    borderRadius: BorderRadius.circular(6),
                                    border: Border.all(
                                      color: _isDarkMode
                                          ? const Color(0xFF475569)
                                          : const Color(0xFFCBD5E1),
                                    ),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        Icons.open_in_new,
                                        size: 13,
                                        color: _isDarkMode
                                            ? Colors.grey.shade300
                                            : const Color(0xFF475569),
                                      ),
                                      const SizedBox(width: 4),
                                      Text(
                                        item.linkTarget,
                                        style: GoogleFonts.poppins(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w600,
                                          color: _isDarkMode
                                              ? Colors.grey.shade300
                                              : const Color(0xFF475569),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    if (RbacHelper.hasActionAccess(
                                        context, 'flash_news', 'edit'))
                                      InkWell(
                                        onTap: () => _navigateToEdit(item),
                                        borderRadius: BorderRadius.circular(4),
                                        child: Padding(
                                          padding: const EdgeInsets.all(4),
                                          child: Icon(
                                            Icons.edit_outlined,
                                            size: 18,
                                            color: _isDarkMode
                                                ? Colors.grey.shade400
                                                : const Color(0xFF64748B),
                                          ),
                                        ),
                                      ),
                                    if (RbacHelper.hasActionAccess(
                                            context, 'flash_news', 'edit') &&
                                        RbacHelper.hasActionAccess(
                                            context, 'flash_news', 'delete'))
                                      const SizedBox(width: 10),
                                    if (RbacHelper.hasActionAccess(
                                        context, 'flash_news', 'delete'))
                                      InkWell(
                                        onTap: () => _deleteItem(item),
                                        borderRadius: BorderRadius.circular(4),
                                        child: const Padding(
                                          padding: EdgeInsets.all(4),
                                          child: Icon(
                                            Icons.delete_outline,
                                            size: 18,
                                            color: AppColors.danger,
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
