import 'package:flutter/widgets.dart';
import 'package:provider/provider.dart';
import '../../viewmodels/auth_viewmodel.dart';
import '../../viewmodels/administrators_viewmodel.dart';

/// Centralized RBAC helper that respects both direct login and Super Admin impersonation (Auto-Login).
class RbacHelper {
  RbacHelper._();

  static bool isEffectiveSuperAdmin(BuildContext context, {bool listen = false}) {
    final auth = listen ? context.watch<AuthViewModel>() : context.read<AuthViewModel>();
    final adminVm = listen
        ? context.watch<AdministratorsViewModel>()
        : context.read<AdministratorsViewModel>();
    return !adminVm.isImpersonating && auth.isSuperAdmin;
  }

  static dynamic effectiveAccess(BuildContext context, {bool listen = false}) {
    final auth = listen ? context.watch<AuthViewModel>() : context.read<AuthViewModel>();
    final adminVm = listen
        ? context.watch<AdministratorsViewModel>()
        : context.read<AdministratorsViewModel>();
    if (adminVm.isImpersonating) {
      return adminVm.impersonatedAdminModularAccess ??
          adminVm.impersonatedAdmin?.rawModularAccess;
    }
    return auth.modularAccess;
  }

  static String effectiveRoleName(BuildContext context, {bool listen = false}) {
    final auth = listen ? context.watch<AuthViewModel>() : context.read<AuthViewModel>();
    final adminVm = listen
        ? context.watch<AdministratorsViewModel>()
        : context.read<AdministratorsViewModel>();
    if (adminVm.isImpersonating) {
      final pRole = adminVm.impersonatedProfileRole;
      if (pRole != null && pRole.trim().isNotEmpty) return pRole.trim();
      return (adminVm.impersonatedAdmin?.role?.name ?? '').trim();
    }
    return (auth.roleName ?? '').trim();
  }

  static bool hasModuleAccess(
    BuildContext context,
    String moduleKey, {
    bool listen = false,
  }) {
    if (isEffectiveSuperAdmin(context, listen: listen)) return true;
    final access = effectiveAccess(context, listen: listen);
    return checkStaffPermission(access, moduleKey);
  }

  static bool hasActionAccess(
    BuildContext context,
    String moduleKey,
    String action, {
    bool listen = false,
  }) {
    if (isEffectiveSuperAdmin(context, listen: listen)) return true;
    final auth = listen ? context.watch<AuthViewModel>() : context.read<AuthViewModel>();
    final adminVm = listen
        ? context.watch<AdministratorsViewModel>()
        : context.read<AdministratorsViewModel>();

    if (!adminVm.isImpersonating) {
      return auth.hasActionAccess(moduleKey, action);
    }

    final access = adminVm.impersonatedAdminModularAccess ??
        adminVm.impersonatedAdmin?.rawModularAccess;
    return checkStaffActionPermission(access, moduleKey, action);
  }

  static bool hasAnyLoanModuleAccess(BuildContext context, {bool listen = false}) {
    return hasModuleAccess(context, 'Car Loans', listen: listen) ||
        hasModuleAccess(context, 'Loan Against Property', listen: listen);
  }

  /// Evaluates a per-lead permission flag from backend `permissions`/`ui` when available,
  /// falling back to module action permissions (and always respecting Super Admin & impersonation).
  static bool canLeadAction(
    BuildContext context, {
    bool? leadFlag,
    required String action,
    bool listen = false,
  }) {
    if (isEffectiveSuperAdmin(context, listen: listen)) return true;
    final adminVm = listen
        ? context.watch<AdministratorsViewModel>()
        : context.read<AdministratorsViewModel>();
    if (adminVm.isImpersonating) {
      if (leadFlag == false) return false;
      return hasActionAccess(context, 'leads', action, listen: listen);
    }
    return leadFlag ?? hasActionAccess(context, 'leads', action, listen: listen);
  }
}
