import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/rbac_helper.dart';
import '../../models/crm_hierarchy_model.dart';
import '../../models/crm_role_model.dart';
import '../../viewmodels/administrators_viewmodel.dart';
import '../../viewmodels/theme_viewmodel.dart';
import '../../viewmodels/users_viewmodel.dart';
import '../widgets/crm_drawer.dart';
import '../widgets/custom_back_button.dart';

class CrmRoleHierarchyScreen extends StatefulWidget {
  const CrmRoleHierarchyScreen({super.key});

  @override
  State<CrmRoleHierarchyScreen> createState() => _CrmRoleHierarchyScreenState();
}

class _CrmRoleHierarchyScreenState extends State<CrmRoleHierarchyScreen> {
  final Set<int> _expandedNodeIds = <int>{};
  final Set<int> _expandedLeadNodeIds = <int>{};
  String _filter = "All"; // "All", "Assignable", "Active Users"

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<UsersViewModel>().fetchCrmHierarchy();
    });
  }

  @override
  Widget build(BuildContext context) {
    context.watch<ThemeViewModel>();
    final usersVM = context.watch<UsersViewModel>();

    return Scaffold(
      backgroundColor: context.scaffoldBg,
      appBar: AppBar(
        title: Text(
          "CRM Role Hierarchy",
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
        onRefresh: () => usersVM.fetchCrmHierarchy(),
        child: _buildHierarchyBody(
          usersVM,
          usersVM.hierarchyNodes,
        ),
      ),
    );
  }

  Widget _buildHierarchyBody(
    UsersViewModel usersVM,
    List<CrmHierarchyNode> nodes,
  ) {
    if (usersVM.isLoadingHierarchy && nodes.isEmpty) {
      return Center(
        child: CircularProgressIndicator(color: context.accentBlue),
      );
    }

    if (usersVM.hierarchyError != null && nodes.isEmpty) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(24),
        children: [
          const SizedBox(height: 60),
          Icon(Icons.cloud_off_rounded, size: 46, color: context.textMuted),
          const SizedBox(height: 12),
          Text(
            usersVM.hierarchyError!,
            textAlign: TextAlign.center,
            style: GoogleFonts.poppins(fontSize: 13, color: context.textMuted),
          ),
          const SizedBox(height: 14),
          Center(
            child: ElevatedButton.icon(
              onPressed: usersVM.fetchCrmHierarchy,
              icon: const Icon(Icons.refresh, size: 16, color: Colors.white),
              label: Text(
                "Retry",
                style: GoogleFonts.poppins(
                    color: Colors.white, fontWeight: FontWeight.w600),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF2563EB),
              ),
            ),
          ),
        ],
      );
    }

    if (nodes.isEmpty) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(24),
        children: [
          const SizedBox(height: 60),
          Icon(Icons.account_tree_outlined, size: 48, color: context.textMuted),
          const SizedBox(height: 12),
          Text(
            "No CRM hierarchy assignments found",
            textAlign: TextAlign.center,
            style: GoogleFonts.poppins(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: context.textMuted,
            ),
          ),
        ],
      );
    }

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(10, 12, 10, 24),
      children: [
        // Section Header Banner matching Website UI
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: context.cardBg,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: context.borderColor),
            boxShadow: [
              BoxShadow(
                color: Colors.black
                    .withValues(alpha: context.isDark ? 0.2 : 0.03),
                blurRadius: 6,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Row(
            children: [
              const Icon(Icons.account_tree_outlined,
                  size: 19, color: Color(0xFF10B981)),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  "CRM Role Hierarchy & Lead Assignments",
                  style: GoogleFonts.poppins(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: context.textPrimary,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        for (int i = 0; i < nodes.length; i++)
          _buildHierarchyNode(
            nodes[i],
            depth: 0,
          ),
      ],
    );
  }

  Widget _buildHierarchyNode(
    CrmHierarchyNode node, {
    required int depth,
  }) {
    final hasChildren = node.subordinates.isNotEmpty;
    final isExpanded = _expandedNodeIds.contains(node.id);
    final members = node.administrators;

    Widget buildMemberCard(CrmHierarchyMember member, int memberIndex) {
      final memberKey = node.id * 10000 +
          (member.id > 0 ? member.id : memberIndex + 1);
      final showLeadsExpanded = _expandedLeadNodeIds.contains(memberKey);
      final effectiveLeads = member.assignedLeads.isNotEmpty
          ? member.assignedLeads
          : (memberIndex == 0 ? node.assignedLeads : const <CrmHierarchyLead>[]);
      final effectiveLeadsCount = member.assignedLeads.isNotEmpty
          ? member.assignedLeadsCount
          : node.assignedLeadsCount;
      final directReports = member.directReports;
      final memberSubList = member.subordinates;
      final effectiveSubCount = directReports.isNotEmpty
          ? directReports.length
          : (member.subordinatesCount > 0
              ? member.subordinatesCount
              : node.subordinatesCount);
      final hasMemberSubs = directReports.isNotEmpty || memberSubList.isNotEmpty;
      final canExpandSubs = hasChildren || hasMemberSubs;
      final isMemberSubsExpanded = _expandedNodeIds.contains(memberKey);
      final isDropdownOpen = hasChildren ? isExpanded : isMemberSubsExpanded;
      void toggleAllSubordinates() {
        setState(() {
          final isCurrentlyExpanded =
              (hasMemberSubs && _expandedNodeIds.contains(memberKey)) ||
                  (hasChildren && _expandedNodeIds.contains(node.id));
          if (isCurrentlyExpanded) {
            if (hasMemberSubs) _expandedNodeIds.remove(memberKey);
            if (hasChildren) _expandedNodeIds.remove(node.id);
          } else {
            if (hasMemberSubs) _expandedNodeIds.add(memberKey);
            if (hasChildren) _expandedNodeIds.add(node.id);
          }
        });
      }

      final initial = member.fullName.trim().isNotEmpty
          ? member.fullName.trim()[0].toUpperCase()
          : 'S';
      final statusBg = member.isActive
          ? const Color(0xFF10B981)
          : const Color(0xFFEF4444);

      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: double.infinity,
            margin: EdgeInsets.only(bottom: memberIndex < members.length - 1 ? 10 : 0),
            padding: EdgeInsets.all(depth > 0 ? 11 : 13),
            decoration: BoxDecoration(
              color: context.cardBg,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: context.borderColor),
              boxShadow: [
                BoxShadow(
                  color: Colors.black
                      .withValues(alpha: context.isDark ? 0.22 : 0.04),
                  blurRadius: 10,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Top Header: Avatar + Name + Status Badge
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    _buildNodeAvatar(member.imageUrl, initial),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        member.fullName,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.poppins(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                          color: context.textPrimary,
                          height: 1.25,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 9, vertical: 4),
                      decoration: BoxDecoration(
                        color: statusBg,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        member.statusLabel,
                        style: GoogleFonts.poppins(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ],
                ),

                // Full-width Contact Details (Email, Phone, Location & Manager)
                if (member.email.isNotEmpty ||
                    member.phone.isNotEmpty ||
                    member.location.isNotEmpty ||
                    member.managerName.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  if (member.email.isNotEmpty)
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Padding(
                          padding: const EdgeInsets.only(top: 2),
                          child: Icon(Icons.email_outlined,
                              size: 13, color: context.textMuted),
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            member.email,
                            softWrap: true,
                            style: GoogleFonts.poppins(
                              fontSize: 11.5,
                              color: context.textMuted,
                            ),
                          ),
                        ),
                      ],
                    ),
                  if (member.phone.isNotEmpty) ...[
                    if (member.email.isNotEmpty) const SizedBox(height: 3),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Padding(
                          padding: const EdgeInsets.only(top: 2),
                          child: Icon(Icons.phone_outlined,
                              size: 13, color: context.textMuted),
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            member.phone,
                            softWrap: true,
                            style: GoogleFonts.poppins(
                              fontSize: 11.5,
                              color: context.textMuted,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                  if (member.location.isNotEmpty) ...[
                    if (member.email.isNotEmpty || member.phone.isNotEmpty)
                      const SizedBox(height: 3),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Padding(
                          padding: const EdgeInsets.only(top: 2),
                          child: Icon(Icons.location_on_outlined,
                              size: 13, color: context.textMuted),
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            member.location,
                            softWrap: true,
                            style: GoogleFonts.poppins(
                              fontSize: 11.5,
                              color: context.textMuted,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                  if (member.managerName.isNotEmpty) ...[
                    if (member.email.isNotEmpty ||
                        member.phone.isNotEmpty ||
                        member.location.isNotEmpty)
                      const SizedBox(height: 4),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Padding(
                          padding: EdgeInsets.only(top: 2),
                          child: Icon(Icons.person_outline,
                              size: 13.5, color: Color(0xFF06B6D4)),
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text.rich(
                            TextSpan(
                              style: GoogleFonts.poppins(
                                fontSize: 11.5,
                                color: context.textMuted,
                              ),
                              children: [
                                const TextSpan(text: 'Manager: '),
                                TextSpan(
                                  text: member.managerName,
                                  style: TextStyle(
                                    fontWeight: FontWeight.w700,
                                    color: context.textPrimary,
                                  ),
                                ),
                                if (member.managerRoleName.isNotEmpty)
                                  TextSpan(
                                      text: ' (${member.managerRoleName})'),
                              ],
                            ),
                            softWrap: true,
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
                const SizedBox(height: 10),

                // Team Members / Subordinates Bar (Tap anywhere to expand/collapse both direct reports & child role tree)
                Container(
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: (directReports.isNotEmpty && isMemberSubsExpanded)
                        ? (context.isDark
                            ? const Color(0xFF334155)
                            : const Color(0xFF7B88A8))
                        : (context.isDark
                            ? const Color(0xFF0F172A)
                            : Colors.white),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: (directReports.isNotEmpty && isMemberSubsExpanded)
                          ? Colors.transparent
                          : (context.isDark
                              ? const Color(0xFF475569)
                              : const Color(0xFF94A3B8)),
                    ),
                  ),
                  child: InkWell(
                    onTap: canExpandSubs ? toggleAllSubordinates : null,
                    borderRadius: BorderRadius.circular(8),
                    child: Row(
                      children: [
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 8),
                            child: Row(
                              children: [
                                Icon(
                                  Icons.groups_outlined,
                                  size: 16,
                                  color: (directReports.isNotEmpty &&
                                          isMemberSubsExpanded)
                                      ? const Color(0xFF34D399)
                                      : const Color(0xFF10B981),
                                ),
                                const SizedBox(width: 7),
                                Expanded(
                                  child: Text(
                                    "Team Members / Subordinates",
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: GoogleFonts.poppins(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w600,
                                      color: (directReports.isNotEmpty &&
                                              isMemberSubsExpanded)
                                          ? Colors.white
                                          : context.textSecondary,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Container(
                                  constraints: const BoxConstraints(
                                      minWidth: 22, minHeight: 22),
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 6, vertical: 2),
                                  decoration: const BoxDecoration(
                                    color: Color(0xFF16A34A),
                                    shape: BoxShape.circle,
                                  ),
                                  alignment: Alignment.center,
                                  child: Text(
                                    "$effectiveSubCount",
                                    style: GoogleFonts.poppins(
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w700,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        if (canExpandSubs)
                          Padding(
                            padding: const EdgeInsets.fromLTRB(6, 8, 10, 8),
                            child: Icon(
                              isDropdownOpen
                                  ? Icons.keyboard_arrow_up_rounded
                                  : Icons.keyboard_arrow_down_rounded,
                              size: 18,
                              color: (directReports.isNotEmpty &&
                                      isMemberSubsExpanded)
                                  ? Colors.white
                                  : context.textMuted,
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
                if (directReports.isNotEmpty && isMemberSubsExpanded) ...[
                  const SizedBox(height: 8),
                  for (int subIdx = 0;
                      subIdx < directReports.length;
                      subIdx++) ...[
                    Builder(
                      builder: (context) {
                        final sub = directReports[subIdx];
                        final subInitial = sub.fullName.trim().isNotEmpty
                            ? sub.fullName.trim()[0].toUpperCase()
                            : 'S';
                        final subStatusBg = sub.isActive
                            ? const Color(0xFF10B981)
                            : const Color(0xFFEF4444);
                        return Container(
                          width: double.infinity,
                          margin: EdgeInsets.only(
                              bottom: subIdx < directReports.length - 1 ? 8 : 0),
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: context.isDark
                                ? const Color(0xFF0F172A)
                                : const Color(0xFFEFF6FF),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: context.isDark
                                  ? const Color(0xFF1E3A8A)
                                  : const Color(0xFFBFDBFE),
                            ),
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _buildNodeAvatar(sub.imageUrl, subInitial,
                                  size: 34),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.center,
                                      children: [
                                        Expanded(
                                          child: Text(
                                            sub.fullName,
                                            maxLines: 2,
                                            overflow: TextOverflow.ellipsis,
                                            style: GoogleFonts.poppins(
                                              fontSize: 12.5,
                                              fontWeight: FontWeight.w700,
                                              color: context.textPrimary,
                                              height: 1.25,
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 6),
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 8, vertical: 3),
                                          decoration: BoxDecoration(
                                            color: subStatusBg,
                                            borderRadius:
                                                BorderRadius.circular(5),
                                          ),
                                          child: Text(
                                            sub.statusLabel,
                                            style: GoogleFonts.poppins(
                                              fontSize: 9.5,
                                              fontWeight: FontWeight.w700,
                                              color: Colors.white,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    if (sub.shortRoleBadge.isNotEmpty ||
                                        sub.phone.isNotEmpty ||
                                        sub.email.isNotEmpty ||
                                        sub.location.isNotEmpty) ...[
                                      const SizedBox(height: 4),
                                      Wrap(
                                        spacing: 8,
                                        runSpacing: 4,
                                        crossAxisAlignment:
                                            WrapCrossAlignment.center,
                                        children: [
                                          if (sub.shortRoleBadge.isNotEmpty)
                                            Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                      horizontal: 7,
                                                      vertical: 2),
                                              decoration: BoxDecoration(
                                                color: context.isDark
                                                    ? const Color(0xFF1E3A8A)
                                                    : const Color(0xFFDBEAFE),
                                                borderRadius:
                                                    BorderRadius.circular(5),
                                              ),
                                              child: Text(
                                                sub.shortRoleBadge,
                                                style: GoogleFonts.poppins(
                                                  fontSize: 10,
                                                  fontWeight: FontWeight.w700,
                                                  color: context.isDark
                                                      ? const Color(0xFF93C5FD)
                                                      : const Color(0xFF1D4ED8),
                                                ),
                                              ),
                                            ),
                                          if (sub.phone.isNotEmpty)
                                            Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                Icon(
                                                  Icons.phone_outlined,
                                                  size: 12,
                                                  color: context.textMuted,
                                                ),
                                                const SizedBox(width: 4),
                                                Text(
                                                  sub.phone,
                                                  style: GoogleFonts.poppins(
                                                    fontSize: 11,
                                                    color: context.textMuted,
                                                  ),
                                                ),
                                              ],
                                            )
                                          else if (sub.email.isNotEmpty)
                                            Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                Icon(
                                                  Icons.email_outlined,
                                                  size: 12,
                                                  color: context.textMuted,
                                                ),
                                                const SizedBox(width: 4),
                                                Flexible(
                                                  child: Text(
                                                    sub.email,
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                    style: GoogleFonts.poppins(
                                                      fontSize: 11,
                                                      color: context.textMuted,
                                                    ),
                                                  ),
                                                ),
                                              ],
                                            ),
                                          if (sub.location.isNotEmpty)
                                            Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                Icon(
                                                  Icons.location_on_outlined,
                                                  size: 12,
                                                  color: context.textMuted,
                                                ),
                                                const SizedBox(width: 3),
                                                Flexible(
                                                  child: Text(
                                                    sub.location,
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                    style: GoogleFonts.poppins(
                                                      fontSize: 11,
                                                      color: context.textMuted,
                                                    ),
                                                  ),
                                                ),
                                              ],
                                            ),
                                        ],
                                      ),
                                    ],
                                    if (sub.directReports.isNotEmpty) ...[
                                      const SizedBox(height: 6),
                                      Wrap(
                                        spacing: 6,
                                        runSpacing: 4,
                                        crossAxisAlignment:
                                            WrapCrossAlignment.center,
                                        children: [
                                          Icon(
                                            Icons.account_tree_outlined,
                                            size: 12.5,
                                            color: context.textMuted,
                                          ),
                                          Text(
                                            "Manages ${sub.directReports.length} person(s):",
                                            style: GoogleFonts.poppins(
                                              fontSize: 10.5,
                                              fontWeight: FontWeight.w500,
                                              color: context.textMuted,
                                            ),
                                          ),
                                          for (final managed
                                              in sub.directReports)
                                            Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                      horizontal: 7,
                                                      vertical: 2),
                                              decoration: BoxDecoration(
                                                color: context.isDark
                                                    ? const Color(0xFF1E293B)
                                                    : Colors.white,
                                                borderRadius:
                                                    BorderRadius.circular(5),
                                                border: Border.all(
                                                    color: context.borderColor),
                                              ),
                                              child: Text(
                                                managed.fullName,
                                                style: GoogleFonts.poppins(
                                                  fontSize: 10.5,
                                                  fontWeight: FontWeight.w600,
                                                  color: context.textPrimary,
                                                ),
                                              ),
                                            ),
                                        ],
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ],
                ],
                const SizedBox(height: 10),

                // Assigned Leads Box
                if (effectiveLeads.isEmpty)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 10),
                    decoration: BoxDecoration(
                      color: context.isDark
                          ? const Color(0xFF0F172A)
                          : const Color(0xFFF8FAFC),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: context.borderColor),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.assignment_outlined,
                            size: 14, color: context.textMuted),
                        const SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            "No leads currently assigned.",
                            style: GoogleFonts.poppins(
                              fontSize: 11,
                              color: context.textMuted,
                            ),
                          ),
                        ),
                      ],
                    ),
                  )
                else
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: context.isDark
                          ? const Color(0xFF0F172A)
                          : const Color(0xFFF8FAFC),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: context.borderColor),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        InkWell(
                          onTap: () {
                            setState(() {
                              if (showLeadsExpanded) {
                                _expandedLeadNodeIds.remove(memberKey);
                              } else {
                                _expandedLeadNodeIds.add(memberKey);
                              }
                            });
                          },
                          child: Row(
                            children: [
                              const Icon(Icons.assignment_turned_in_outlined,
                                  size: 15, color: Color(0xFF0284C7)),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  "Assigned Leads ($effectiveLeadsCount)",
                                  style: GoogleFonts.poppins(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w600,
                                    color: context.textPrimary,
                                  ),
                                ),
                              ),
                              Icon(
                                showLeadsExpanded
                                    ? Icons.keyboard_arrow_up_rounded
                                    : Icons.keyboard_arrow_down_rounded,
                                size: 18,
                                color: context.textMuted,
                              ),
                            ],
                          ),
                        ),
                        if (showLeadsExpanded ||
                            effectiveLeads.length <= 2) ...[
                          const SizedBox(height: 8),
                          for (final lead in (showLeadsExpanded
                              ? effectiveLeads
                              : effectiveLeads.take(2)))
                            Container(
                              width: double.infinity,
                              margin: const EdgeInsets.only(bottom: 6),
                              padding: const EdgeInsets.all(9),
                              decoration: BoxDecoration(
                                color: context.cardBg,
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(color: context.borderColor),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Expanded(
                                        child: Text(
                                          [
                                            if (lead.leadCode.isNotEmpty)
                                              lead.leadCode,
                                            if (lead.applicantName.isNotEmpty)
                                              lead.applicantName,
                                          ].join(' • '),
                                          softWrap: true,
                                          style: GoogleFonts.poppins(
                                            fontSize: 11.5,
                                            fontWeight: FontWeight.w600,
                                            color: context.textPrimary,
                                          ),
                                        ),
                                      ),
                                      if (lead.status.isNotEmpty) ...[
                                        const SizedBox(width: 6),
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 7, vertical: 2),
                                          decoration: BoxDecoration(
                                            color: const Color(0xFF0284C7)
                                                .withValues(alpha: 0.12),
                                            borderRadius:
                                                BorderRadius.circular(10),
                                          ),
                                          child: Text(
                                            lead.status,
                                            style: GoogleFonts.poppins(
                                              fontSize: 9.5,
                                              fontWeight: FontWeight.w600,
                                              color: const Color(0xFF0284C7),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                  if (lead.loanType.isNotEmpty ||
                                      lead.amountFormatted.isNotEmpty)
                                    Padding(
                                      padding: const EdgeInsets.only(top: 3),
                                      child: Text(
                                        [
                                          if (lead.loanType.isNotEmpty)
                                            lead.loanType,
                                          if (lead.amountFormatted.isNotEmpty)
                                            lead.amountFormatted,
                                        ].join(' • '),
                                        softWrap: true,
                                        style: GoogleFonts.poppins(
                                          fontSize: 10.5,
                                          color: context.textMuted,
                                        ),
                                      ),
                                    ),
                                  if (lead.phone.isNotEmpty ||
                                      lead.nextCallDate.isNotEmpty)
                                    Padding(
                                      padding: const EdgeInsets.only(top: 2),
                                      child: Text(
                                        [
                                          if (lead.phone.isNotEmpty) lead.phone,
                                          if (lead.nextCallDate.isNotEmpty)
                                            'Follow-up: ${lead.nextCallDate}',
                                        ].join(' • '),
                                        softWrap: true,
                                        style: GoogleFonts.poppins(
                                          fontSize: 10,
                                          color: context.textMuted,
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                        ],
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ],
      );
    }

    return Padding(
      padding: EdgeInsets.only(left: depth == 1 ? 4 : 0, bottom: 12),
      child: Stack(
        children: [
          Positioned(
            left: 5,
            top: 22,
            bottom: 0,
            width: 2,
            child: CustomPaint(
              painter: _DashedVerticalLinePainter(
                color: context.isDark
                    ? const Color(0xFF334155)
                    : const Color(0xFFCBD5E1),
              ),
            ),
          ),
          Positioned(
            left: 0,
            top: 8,
            child: Container(
              width: 12,
              height: 12,
              decoration: BoxDecoration(
                color: const Color(0xFF2563EB).withValues(alpha: 0.18),
                shape: BoxShape.circle,
              ),
              child: Center(
                child: Container(
                  width: 6,
                  height: 6,
                  decoration: const BoxDecoration(
                    color: Color(0xFF2563EB),
                    shape: BoxShape.circle,
                  ),
                ),
              ),
            ),
          ),
          Padding(
            padding: EdgeInsets.only(left: depth > 0 ? 15 : 18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Role Pill Badge (e.g. Super Admin (SA))
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: context.isDark
                        ? const Color(0xFF1E3A8A).withValues(alpha: 0.38)
                        : const Color(0xFFEFF6FF),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: context.isDark
                          ? const Color(0xFF3B82F6).withValues(alpha: 0.35)
                          : const Color(0xFFDBEAFE),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black
                            .withValues(alpha: context.isDark ? 0.2 : 0.04),
                        blurRadius: 6,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.account_tree_outlined,
                        size: 14,
                        color: context.isDark
                            ? const Color(0xFF60A5FA)
                            : const Color(0xFF1D4ED8),
                      ),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          node.roleBadgeLabel,
                          style: GoogleFonts.poppins(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: context.isDark
                                ? const Color(0xFF93C5FD)
                                : const Color(0xFF1D4ED8),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),

                // Administrator Cards under this Role (or empty-role card)
                if (members.isNotEmpty)
                  for (int i = 0; i < members.length; i++)
                    buildMemberCard(members[i], i)
                else
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: context.cardBg,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: context.borderColor),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          "No administrators assigned to this role.",
                          style: GoogleFonts.poppins(
                            fontSize: 11.5,
                            color: context.textMuted,
                          ),
                        ),
                        if (hasChildren) ...[
                          const SizedBox(height: 8),
                          InkWell(
                            onTap: () {
                              setState(() {
                                if (isExpanded) {
                                  _expandedNodeIds.remove(node.id);
                                } else {
                                  _expandedNodeIds.add(node.id);
                                }
                              });
                            },
                            borderRadius: BorderRadius.circular(8),
                            child: Container(
                              width: double.infinity,
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 12, vertical: 8),
                              decoration: BoxDecoration(
                                color: context.isDark
                                    ? const Color(0xFF0F172A)
                                    : Colors.white,
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(color: context.borderColor),
                              ),
                              child: Row(
                                children: [
                                  const Icon(Icons.groups_outlined,
                                      size: 16, color: Color(0xFF10B981)),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      "Subordinate Roles (${node.subordinatesCount})",
                                      style: GoogleFonts.poppins(
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w600,
                                        color: context.textSecondary,
                                      ),
                                    ),
                                  ),
                                  Icon(
                                    isExpanded
                                        ? Icons.keyboard_arrow_up_rounded
                                        : Icons.keyboard_arrow_down_rounded,
                                    size: 18,
                                    color: context.textMuted,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),

                // Expanded Child Role Tree
                if (hasChildren && isExpanded) ...[
                  const SizedBox(height: 12),
                  for (final child in node.subordinates)
                    _buildHierarchyNode(
                      child,
                      depth: depth + 1,
                    ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNodeAvatar(String imageUrl, String initial, {double size = 44}) {
    final fallback = Container(
      width: size,
      height: size,
      decoration: const BoxDecoration(
        color: Color(0xFF003366),
        shape: BoxShape.circle,
      ),
      alignment: Alignment.center,
      child: Text(
        initial,
        style: GoogleFonts.poppins(
          fontSize: size * 0.36,
          fontWeight: FontWeight.w700,
          color: Colors.white,
        ),
      ),
    );
    if (imageUrl.isEmpty) return fallback;
    return ClipOval(
      child: Image.network(
        imageUrl,
        width: size,
        height: size,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => fallback,
      ),
    );
  }

  Widget _buildFilterPill(String label, String value) {
    final isSelected = _filter == value;
    return InkWell(
      onTap: () => setState(() => _filter = value),
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: isSelected
              ? const Color(0xFF003366)
              : (context.isDark ? const Color(0xFF0F172A) : const Color(0xFFF1F5F9)),
          borderRadius: BorderRadius.circular(8),
          border: context.isDark && !isSelected
              ? Border.all(color: context.borderColor)
              : null,
        ),
        child: Text(
          label,
          style: GoogleFonts.poppins(
            fontSize: 11,
            fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
            color: isSelected ? Colors.white : context.textSecondary,
          ),
        ),
      ),
    );
  }

  Widget _buildRoleCard(CrmRoleItem role) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: context.cardBg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: context.borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  role.name,
                  style: GoogleFonts.poppins(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: context.textPrimary,
                  ),
                ),
              ),
              if (role.code.isNotEmpty)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: context.isDark
                        ? const Color(0xFF3B82F6).withValues(alpha: 0.18)
                        : const Color(0xFF003366).withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    role.code,
                    style: GoogleFonts.poppins(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: context.accentBlue,
                    ),
                  ),
                ),
              if (!role.isPermanent) ...[
                if (RbacHelper.hasActionAccess(
                    context, 'administrator', 'edit')) ...[
                  const SizedBox(width: 8),
                  IconButton(
                    icon: Icon(
                      role.status == 1
                          ? Icons.toggle_on_rounded
                          : Icons.toggle_off_outlined,
                      size: 22,
                      color: role.status == 1
                          ? const Color(0xFF10B981)
                          : Colors.grey,
                    ),
                    tooltip: role.status == 1
                        ? "Deactivate Role"
                        : "Activate Role",
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                    onPressed: () async {
                      final adminsVm =
                          context.read<AdministratorsViewModel>();
                      final usersVm = context.read<UsersViewModel>();
                      final ok = await adminsVm.toggleRoleStatus(role.id);
                      if (ok) {
                        await usersVm.fetchCrmHierarchy();
                      }
                      if (!context.mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(ok
                              ? "Role status updated"
                              : "Failed to toggle role status"),
                          backgroundColor: ok
                              ? const Color(0xFF10B981)
                              : const Color(0xFFEF4444),
                        ),
                      );
                    },
                  ),
                  const SizedBox(width: 8),
                  IconButton(
                    icon: const Icon(Icons.edit_outlined,
                        size: 18, color: Color(0xFF10B981)),
                    tooltip: "Edit Role",
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                    onPressed: () => _openEditRoleDialog(context, role),
                  ),
                ],
                if (RbacHelper.hasActionAccess(
                    context, 'administrator', 'delete')) ...[
                  const SizedBox(width: 10),
                  IconButton(
                    icon: const Icon(Icons.delete_outline,
                        size: 18, color: Color(0xFFEF4444)),
                    tooltip: "Delete Role",
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                    onPressed: () => _openDeleteRoleDialog(context, role),
                  ),
                ],
              ],
            ],
          ),
          const SizedBox(height: 6),

          // Reporting Parent
          Row(
            children: [
              Icon(Icons.subdirectory_arrow_right, size: 16, color: context.textMuted),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  role.parentName != null ? "Reports to: ${role.parentName}" : "Top Level / Root Role",
                  style: GoogleFonts.poppins(
                    fontSize: 11,
                    color: role.parentName != null ? context.textMuted : const Color(0xFF10B981),
                    fontWeight: role.parentName == null ? FontWeight.w600 : FontWeight.normal,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 8),
          Divider(height: 1, color: context.borderColor),
          const SizedBox(height: 8),

          // Bottom Stats & Flags
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Icon(Icons.people_outline, size: 15, color: context.accentBlue),
                  const SizedBox(width: 4),
                  Text(
                    "${role.activeUsersCount} Active Staff",
                    style: GoogleFonts.poppins(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: role.activeUsersCount > 0 ? context.accentBlue : context.textMuted,
                    ),
                  ),
                ],
              ),
              Row(
                children: [
                  if (role.showInAssignLeads)
                    Container(
                      margin: const EdgeInsets.only(left: 6),
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: const Color(0xFF10B981).withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        "Lead Assignable",
                        style: GoogleFonts.poppins(
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                          color: const Color(0xFF10B981),
                        ),
                      ),
                    ),
                  if (role.isPermanent)
                    Container(
                      margin: const EdgeInsets.only(left: 6),
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: Colors.amber.withValues(alpha: 0.18),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        "System Core",
                        style: GoogleFonts.poppins(
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                          color: context.isDark ? Colors.amber.shade300 : Colors.amber.shade900,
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
  }

  void _showControllerSelectDialog({
    required BuildContext context,
    required List<CrmRoleItem> allRoles,
    required int? currentParentId,
    required void Function(int? id, String name) onSelected,
  }) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (bctx) {
        return Container(
          height: MediaQuery.of(context).size.height * 0.65,
          decoration: BoxDecoration(
            color: bctx.cardBg,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
          ),
          child: Column(
            children: [
              Container(
                margin: const EdgeInsets.only(top: 10, bottom: 6),
                width: 40,
                height: 4,
                decoration: BoxDecoration(color: bctx.borderColor, borderRadius: BorderRadius.circular(2)),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                child: Row(
                  children: [
                    Icon(Icons.account_tree_outlined, color: bctx.accentBlue, size: 20),
                    const SizedBox(width: 8),
                    Text(
                      "Select Controller / Parent Role",
                      style: GoogleFonts.poppins(fontSize: 15, fontWeight: FontWeight.w700, color: bctx.textPrimary),
                    ),
                  ],
                ),
              ),
              Divider(height: 1, color: bctx.borderColor),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  children: [
                    // Root "Controller"
                    ListTile(
                      contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
                      leading: Icon(
                        currentParentId == null || currentParentId == 0
                            ? Icons.check_circle_rounded
                            : Icons.circle_outlined,
                        color: currentParentId == null || currentParentId == 0
                            ? bctx.accentBlue
                            : bctx.borderColor,
                        size: 20,
                      ),
                      title: Text(
                        "Controller",
                        style: GoogleFonts.poppins(
                          fontSize: 13,
                          fontWeight: (currentParentId == null || currentParentId == 0) ? FontWeight.w700 : FontWeight.w500,
                          color: (currentParentId == null || currentParentId == 0) ? bctx.accentBlue : bctx.textPrimary,
                        ),
                      ),
                      subtitle: Text("Top-level / Root controller", style: GoogleFonts.poppins(fontSize: 11, color: bctx.textMuted)),
                      onTap: () {
                        onSelected(null, "Controller");
                        Navigator.pop(bctx);
                      },
                    ),
                    Divider(height: 1, color: bctx.borderColor),
                    ...allRoles.map((r) {
                      final isSelected = currentParentId == r.id;
                      return ListTile(
                        contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
                        leading: Icon(
                          isSelected ? Icons.check_circle_rounded : Icons.circle_outlined,
                          color: isSelected ? bctx.accentBlue : bctx.borderColor,
                          size: 20,
                        ),
                        title: Text(
                          r.name,
                          style: GoogleFonts.poppins(
                            fontSize: 13,
                            fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                            color: isSelected ? bctx.accentBlue : bctx.textPrimary,
                          ),
                        ),
                        subtitle: r.code.isNotEmpty
                            ? Text(r.code, style: GoogleFonts.poppins(fontSize: 11, color: bctx.textMuted))
                            : null,
                        onTap: () {
                          onSelected(r.id, r.name);
                          Navigator.pop(bctx);
                        },
                      );
                    }),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  void _openAddRoleDialog(BuildContext context) {
    final nameCtrl = TextEditingController();
    int? selectedParentId;
    String selectedParentName = "Controller";
    bool allowedInLeads = false;
    bool isSaving = false;

    showDialog(
      context: context,
      builder: (dlgContext) {
        final vm = context.read<AdministratorsViewModel>();
        return StatefulBuilder(
          builder: (context, setDlgState) {
            return AlertDialog(
              backgroundColor: context.cardBg,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              title: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: const Color(0xFF10B981).withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(Icons.add_circle_outline, color: Color(0xFF10B981), size: 20),
                  ),
                  const SizedBox(width: 10),
                  Text("Add New Role", style: GoogleFonts.poppins(fontSize: 16, fontWeight: FontWeight.w700, color: context.textPrimary)),
                ],
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // 1. Controller / Parent Role Dropdown (Green Bordered matching Web)
                    InkWell(
                      onTap: () {
                        _showControllerSelectDialog(
                          context: dlgContext,
                          allRoles: vm.roles,
                          currentParentId: selectedParentId,
                          onSelected: (id, name) {
                            setDlgState(() {
                              selectedParentId = id;
                              selectedParentName = name;
                            });
                          },
                        );
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                        decoration: BoxDecoration(
                          color: context.inputBg,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: const Color(0xFF10B981), width: 1.5),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              selectedParentName,
                              style: GoogleFonts.poppins(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: context.textPrimary,
                              ),
                            ),
                            Icon(Icons.keyboard_arrow_down_rounded, color: context.textMuted),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),

                    // 2. Role Name
                    TextField(
                      controller: nameCtrl,
                      style: GoogleFonts.poppins(fontSize: 13, color: context.textPrimary),
                      decoration: InputDecoration(
                        hintText: "Role Name",
                        hintStyle: GoogleFonts.poppins(color: context.textMuted, fontSize: 13),
                        filled: true,
                        fillColor: context.inputBg,
                        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide(color: context.borderColor)),
                        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide(color: context.borderColor)),
                        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide(color: context.accentBlue, width: 1.5)),
                      ),
                    ),
                    const SizedBox(height: 14),

                    // 3. Allowed in Leads Assignment
                    Text(
                      "Allowed in Leads Assignment:",
                      style: GoogleFonts.poppins(
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        color: context.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        InkWell(
                          onTap: () => setDlgState(() => allowedInLeads = true),
                          child: Row(
                            children: [
                              Icon(
                                allowedInLeads ? Icons.radio_button_checked : Icons.radio_button_off,
                                size: 18,
                                color: allowedInLeads ? const Color(0xFF10B981) : context.textMuted,
                              ),
                              const SizedBox(width: 6),
                              Text("Yes", style: GoogleFonts.poppins(fontSize: 13, fontWeight: FontWeight.w500, color: context.textPrimary)),
                            ],
                          ),
                        ),
                        const SizedBox(width: 24),
                        InkWell(
                          onTap: () => setDlgState(() => allowedInLeads = false),
                          child: Row(
                            children: [
                              Icon(
                                !allowedInLeads ? Icons.radio_button_checked : Icons.radio_button_off,
                                size: 18,
                                color: !allowedInLeads ? const Color(0xFF10B981) : context.textMuted,
                              ),
                              const SizedBox(width: 6),
                              Text("No", style: GoogleFonts.poppins(fontSize: 13, fontWeight: FontWeight.w500, color: context.textPrimary)),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              actions: [
                ElevatedButton(
                  onPressed: isSaving
                      ? null
                      : () async {
                          final name = nameCtrl.text.trim();
                          if (name.isEmpty) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text("Please fill Role Name", style: GoogleFonts.poppins()),
                                backgroundColor: Colors.redAccent,
                              ),
                            );
                            return;
                          }

                          setDlgState(() => isSaving = true);
                          final role = await vm.createRole(
                            name: name,
                            parentId: selectedParentId,
                            showInAssignLeads: allowedInLeads,
                          );
                          setDlgState(() => isSaving = false);

                          if (role != null) {
                            Navigator.pop(dlgContext);
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text("Role '$name' created!", style: GoogleFonts.poppins()),
                                backgroundColor: const Color(0xFF10B981),
                                behavior: SnackBarBehavior.floating,
                              ),
                            );
                          }
                        },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF0284C7),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                  ),
                  child: isSaving
                      ? const SizedBox(height: 16, width: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                      : Text("Save", style: GoogleFonts.poppins(color: Colors.white, fontWeight: FontWeight.bold)),
                ),
                TextButton(
                  onPressed: isSaving ? null : () => Navigator.pop(dlgContext),
                  child: Text("Cancel", style: GoogleFonts.poppins(color: const Color(0xFF64748B))),
                ),
              ],
            );
          },
        );
      },
    );
  }

  void _openEditRoleDialog(BuildContext context, CrmRoleItem role) {
    final vm = context.read<AdministratorsViewModel>();
    final nameCtrl = TextEditingController(text: role.name);
    int? selectedParentId = role.parentId > 0 ? role.parentId : null;
    String selectedParentName = role.parentName ?? (role.parentId > 0 ? "Role #${role.parentId}" : "Controller");
    bool allowedInLeads = role.showInAssignLeads;
    bool isSaving = false;

    showDialog(
      context: context,
      builder: (dlgContext) {
        return StatefulBuilder(
          builder: (context, setDlgState) {
            return AlertDialog(
              backgroundColor: context.cardBg,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              title: Text("Edit Role", style: GoogleFonts.poppins(fontSize: 16, fontWeight: FontWeight.w700, color: context.textPrimary)),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // 1. Controller / Parent Dropdown
                    InkWell(
                      onTap: () {
                        _showControllerSelectDialog(
                          context: dlgContext,
                          allRoles: vm.roles,
                          currentParentId: selectedParentId,
                          onSelected: (id, name) {
                            setDlgState(() {
                              selectedParentId = id;
                              selectedParentName = name;
                            });
                          },
                        );
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                        decoration: BoxDecoration(
                          color: context.inputBg,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: const Color(0xFF10B981), width: 1.5),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              selectedParentName,
                              style: GoogleFonts.poppins(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: context.textPrimary,
                              ),
                            ),
                            Icon(Icons.keyboard_arrow_down_rounded, color: context.textMuted),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),

                    // 2. Role Name
                    TextField(
                      controller: nameCtrl,
                      style: GoogleFonts.poppins(fontSize: 13, color: context.textPrimary),
                      decoration: InputDecoration(
                        hintText: "Role Name",
                        hintStyle: GoogleFonts.poppins(color: context.textMuted, fontSize: 13),
                        filled: true,
                        fillColor: context.inputBg,
                        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide(color: context.borderColor)),
                        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide(color: context.borderColor)),
                        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide(color: context.accentBlue, width: 1.5)),
                      ),
                    ),
                    const SizedBox(height: 14),

                    // 3. Allowed in Leads Assignment
                    Text(
                      "Allowed in Leads Assignment:",
                      style: GoogleFonts.poppins(
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        color: context.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        InkWell(
                          onTap: () => setDlgState(() => allowedInLeads = true),
                          child: Row(
                            children: [
                              Icon(
                                allowedInLeads ? Icons.radio_button_checked : Icons.radio_button_off,
                                size: 18,
                                color: allowedInLeads ? const Color(0xFF10B981) : context.textMuted,
                              ),
                              const SizedBox(width: 6),
                              Text("Yes", style: GoogleFonts.poppins(fontSize: 13, fontWeight: FontWeight.w500, color: context.textPrimary)),
                            ],
                          ),
                        ),
                        const SizedBox(width: 24),
                        InkWell(
                          onTap: () => setDlgState(() => allowedInLeads = false),
                          child: Row(
                            children: [
                              Icon(
                                !allowedInLeads ? Icons.radio_button_checked : Icons.radio_button_off,
                                size: 18,
                                color: !allowedInLeads ? const Color(0xFF10B981) : context.textMuted,
                              ),
                              const SizedBox(width: 6),
                              Text("No", style: GoogleFonts.poppins(fontSize: 13, fontWeight: FontWeight.w500, color: context.textPrimary)),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              actions: [
                ElevatedButton(
                  onPressed: isSaving
                      ? null
                      : () async {
                          final name = nameCtrl.text.trim();
                          if (name.isEmpty) return;

                          setDlgState(() => isSaving = true);
                          await vm.updateRole(
                            role.id,
                            name: name,
                            parentId: selectedParentId,
                            showInAssignLeads: allowedInLeads,
                          );
                          setDlgState(() => isSaving = false);

                          Navigator.pop(dlgContext);
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text("Role updated successfully!", style: GoogleFonts.poppins()),
                              backgroundColor: const Color(0xFF10B981),
                              behavior: SnackBarBehavior.floating,
                            ),
                          );
                        },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF0284C7),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                  ),
                  child: isSaving
                      ? const SizedBox(height: 16, width: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                      : Text("Save", style: GoogleFonts.poppins(color: Colors.white, fontWeight: FontWeight.bold)),
                ),
                TextButton(
                  onPressed: () => Navigator.pop(dlgContext),
                  child: Text("Cancel", style: GoogleFonts.poppins(color: const Color(0xFF64748B))),
                ),
              ],
            );
          },
        );
      },
    );
  }

  void _openDeleteRoleDialog(BuildContext context, CrmRoleItem role) {
    if (role.activeUsersCount > 0) {
      showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: Row(
            children: [
              const Icon(Icons.warning_amber_rounded, color: Colors.orange, size: 24),
              const SizedBox(width: 8),
              Text("Cannot Delete Role", style: GoogleFonts.poppins(fontSize: 16, fontWeight: FontWeight.w700)),
            ],
          ),
          content: Text(
            "Role '${role.name}' has ${role.activeUsersCount} active staff assigned. Re-assign them to another role first.",
            style: GoogleFonts.poppins(fontSize: 13),
          ),
          actions: [
            ElevatedButton(
              onPressed: () => Navigator.pop(ctx),
              style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF003366)),
              child: Text("Understood", style: GoogleFonts.poppins(color: Colors.white)),
            ),
          ],
        ),
      );
      return;
    }

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text("Delete Role?", style: GoogleFonts.poppins(fontSize: 16, fontWeight: FontWeight.w700)),
        content: Text(
          "Are you sure you want to delete role '${role.name}' (${role.code})?",
          style: GoogleFonts.poppins(fontSize: 13),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text("Cancel", style: GoogleFonts.poppins(color: Colors.grey)),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(ctx);
              final vm = context.read<AdministratorsViewModel>();
              await vm.deleteRole(role.id);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text("Role '${role.name}' deleted", style: GoogleFonts.poppins()),
                  backgroundColor: const Color(0xFFEF4444),
                  behavior: SnackBarBehavior.floating,
                ),
              );
            },
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFEF4444)),
            child: Text("Delete", style: GoogleFonts.poppins(color: Colors.white, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }
}

class _DashedVerticalLinePainter extends CustomPainter {
  final Color color;

  const _DashedVerticalLinePainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1.4
      ..strokeCap = StrokeCap.round;

    const dashHeight = 4.0;
    const dashSpace = 4.0;
    double startY = 0;
    final x = size.width / 2;
    while (startY < size.height) {
      final endY =
          (startY + dashHeight) < size.height ? (startY + dashHeight) : size.height;
      canvas.drawLine(Offset(x, startY), Offset(x, endY), paint);
      startY += dashHeight + dashSpace;
    }
  }

  @override
  bool shouldRepaint(covariant _DashedVerticalLinePainter oldDelegate) =>
      oldDelegate.color != color;
}
