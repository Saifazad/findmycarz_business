import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Shared compact navy/white date picker theme matching AddCarScreen.
Widget buildAppDatePickerTheme(BuildContext ctx, Widget? child) {
  return Theme(
    data: ThemeData(
      useMaterial3: false,
      colorScheme: const ColorScheme.light(
        primary: Color(0xFF003366),
        onPrimary: Colors.white,
        surface: Colors.white,
        onSurface: Color(0xFF0F172A),
      ),
      datePickerTheme: DatePickerThemeData(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        headerBackgroundColor: const Color(0xFF003366),
        headerForegroundColor: Colors.white,
        headerHelpStyle: GoogleFonts.poppins(
          fontSize: 16,
          fontWeight: FontWeight.w600,
          color: Colors.white,
        ),
        headerHeadlineStyle: GoogleFonts.poppins(
          fontSize: 20,
          fontWeight: FontWeight.w600,
        ),
        todayBorder: const BorderSide(color: Color(0xFF10B981)),
        todayForegroundColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return Colors.white;
          return const Color(0xFF10B981);
        }),
        dayBackgroundColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return const Color(0xFF003366);
          }
          return null;
        }),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
      ),
    ),
    child: MediaQuery(
      data: MediaQuery.of(ctx).copyWith(
        textScaler: const TextScaler.linear(0.9),
      ),
      child: child!,
    ),
  );
}
