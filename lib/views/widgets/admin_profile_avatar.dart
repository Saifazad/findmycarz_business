import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../../viewmodels/administrators_viewmodel.dart';
import '../../viewmodels/auth_viewmodel.dart';

class AdminProfileAvatar extends StatelessWidget {
  final double radius;

  const AdminProfileAvatar({super.key, this.radius = 20});

  @override
  Widget build(BuildContext context) {
    String initial = "S";
    String? imageUrl;

    String displayName = "Admin";
    String displayRole = "Super Admin";
    bool isImpersonating = false;

    try {
      final adminVM =
          Provider.of<AdministratorsViewModel>(context, listen: true);
      final authVM = Provider.of<AuthViewModel>(context, listen: true);
      isImpersonating = adminVM.isImpersonating;
      if (isImpersonating) {
        final impName = (adminVM.impersonatedProfileName ??
                adminVM.impersonatedAdmin?.fullName ??
                '')
            .trim();
        if (impName.isNotEmpty) {
          initial = impName[0].toUpperCase();
          displayName = adminVM.impersonatedAdmin?.username ?? impName;
        }
        displayRole = adminVM.impersonatedProfileRole ??
            adminVM.impersonatedAdmin?.role?.name ??
            'Staff';
        imageUrl = adminVM.impersonatedProfileAvatar;
      } else {
        if (authVM.userName != null && authVM.userName!.trim().isNotEmpty) {
          initial = authVM.userName!.trim()[0].toUpperCase();
          displayName = authVM.userName!.trim();
        }
        displayRole = authVM.roleName ?? 'Super Admin';
        imageUrl = authVM.profileImageUrl;
      }
    } catch (_) {
      // Fallback
    }

    final fallback = Container(
      width: radius * 2,
      height: radius * 2,
      decoration: const BoxDecoration(
        color: Color(0xFF003366), // Deep Navy Blue matching reference image
        shape: BoxShape.circle,
      ),
      alignment: Alignment.center,
      child: Text(
        initial,
        style: GoogleFonts.poppins(
          fontSize: radius * 0.85,
          fontWeight: FontWeight.bold,
          color: Colors.white,
        ),
      ),
    );

    final trimmedUrl = imageUrl?.trim();
    if (trimmedUrl != null && trimmedUrl.isNotEmpty) {
      final size = radius * 2;
      return ClipOval(
        child: trimmedUrl.startsWith('http')
            ? Image.network(
                trimmedUrl,
                width: size,
                height: size,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => fallback,
              )
            : Image.asset(
                trimmedUrl,
                width: size,
                height: size,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => fallback,
              ),
      );
    }

    return fallback;
  }
}
