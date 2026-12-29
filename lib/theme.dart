import 'package:material_ui/material_ui.dart';

import 'models/muscle_group.dart';
import 'models/workout_summary.dart';

// App colors. Change these to re-color the whole app.
const kBlue = Colors.lightBlueAccent; // buttons and anything you can tap
const kGreen = Colors.greenAccent; // things you've achieved
const kOrange = Color(0xFFFFB454); // effort and records
const kRed = Color(0xFFFF7B7B); // failed attempts and deleting

const kBackground = Color(0xFF0B0F14);
const kSurface = Color(0xFF151B23); // panels
const kSurfaceHigh = Color(0xFF212A35); // boxes inside panels
const kLine = Color(0xFF2F3A47);
const kMuted = Color(0xFFA3AFBD); // less important text

/// Each body area has its own color, always shown next to the name. The set is
/// checked to stay distinguishable for color-blind people.
Color areaColor(MuscleGroup? muscle, {Color orElse = kMuted}) =>
    muscle == null ? orElse : regionColor(muscle.region);

Color regionColor(BodyRegion region) => switch (region) {
      BodyRegion.chest => const Color(0xFF3987E5),
      BodyRegion.back => const Color(0xFF199E70),
      BodyRegion.shoulders => const Color(0xFFD95926),
      BodyRegion.arms => const Color(0xFFC98500),
      BodyRegion.core => const Color(0xFF9085E9),
      BodyRegion.legs => const Color(0xFFD55181),
    };

/// A lighter version of [color] that is easy to read as text.
Color asText(Color color) => Color.lerp(color, Colors.white, 0.4)!;

const kCardioColor = Color(0xFFD40D14);

/// The calendar color for each type of workout. Any two are checked to be easy
/// to tell apart, also for color-blind people, so re-check them all if you
/// change one.
Color typeColor(WorkoutType type) => switch (type) {
      WorkoutType.push => const Color(0xFF1984FB),
      WorkoutType.pull => const Color(0xFF4EB86B),
      WorkoutType.legs => const Color(0xFFFF7D18),
      WorkoutType.lower => const Color(0xFFA4776C),
      WorkoutType.upper => const Color(0xFF62DAFF),
      WorkoutType.chestAndBack => const Color(0xFFE382CD),
      WorkoutType.arms => const Color(0xFFECCD48),
      WorkoutType.fullBody => const Color(0xFFF5F5F5),
      WorkoutType.abs => const Color(0xFF8948C0),
      WorkoutType.cardio => kCardioColor,
      WorkoutType.other => const Color(0xFF7F8B98),
    };

/// Black or white, whichever is easier to read on [background].
Color textOn(Color background) =>
    background.computeLuminance() > 0.18 ? Colors.black : Colors.white;

ThemeData buildAppTheme() {
  final buttonShape =
      RoundedRectangleBorder(borderRadius: BorderRadius.circular(14));
  final base = ThemeData(
    brightness: Brightness.dark,
    scaffoldBackgroundColor: kBackground,
    colorScheme: const ColorScheme.dark(
      primary: kBlue,
      onPrimary: Colors.black,
      secondary: kGreen,
      onSecondary: Colors.black,
      secondaryContainer: Color(0xFF17405A),
      onSecondaryContainer: Colors.white,
      surface: kBackground,
      onSurface: Colors.white,
      onSurfaceVariant: kMuted,
      surfaceContainer: kSurface,
      surfaceContainerHigh: kSurfaceHigh,
      surfaceContainerHighest: kSurfaceHigh,
      outline: kLine,
      outlineVariant: kLine,
      error: kRed,
    ),
  );
  // Built on the default styles so they keep the app's font.
  final buttonText = base.textTheme.labelLarge
      ?.copyWith(fontSize: 16, fontWeight: FontWeight.w700);
  // A white ring shows which button the keyboard is on. The default is only a
  // slightly different shade.
  final focusRing = WidgetStateProperty.resolveWith((states) =>
      states.contains(WidgetState.focused)
          ? const BorderSide(color: Colors.white, width: 3)
          : null);
  return base.copyWith(
    focusColor: Colors.white.withValues(alpha: 0.28),
    textButtonTheme: TextButtonThemeData(style: ButtonStyle(side: focusRing)),
    iconButtonTheme: IconButtonThemeData(style: ButtonStyle(side: focusRing)),
    textTheme: base.textTheme.copyWith(
      headlineLarge: base.textTheme.headlineLarge
          ?.copyWith(fontWeight: FontWeight.w800),
      headlineMedium: base.textTheme.headlineMedium
          ?.copyWith(fontWeight: FontWeight.w800),
      titleLarge:
          base.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
      titleMedium:
          base.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
    ),
    appBarTheme: AppBarThemeData(
      backgroundColor: kBackground,
      surfaceTintColor: Colors.transparent,
      foregroundColor: Colors.white,
      toolbarHeight: 68,
      titleTextStyle: base.textTheme.titleLarge
          ?.copyWith(fontSize: 26, fontWeight: FontWeight.w800),
    ),
    navigationBarTheme: const NavigationBarThemeData(
      backgroundColor: kSurface,
      surfaceTintColor: Colors.transparent,
    ),
    dividerTheme: const DividerThemeData(color: kLine, thickness: 1),
    dialogTheme: DialogThemeData(
      backgroundColor: kSurface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: kSurface,
      surfaceTintColor: Colors.transparent,
      dragHandleColor: kLine,
    ),
    popupMenuTheme: PopupMenuThemeData(
      color: kSurfaceHigh,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: kSurfaceHigh,
      contentTextStyle: base.textTheme.bodyMedium,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(48, 48),
        shape: buttonShape,
        textStyle: buttonText,
      ).copyWith(side: focusRing),
    ),
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      backgroundColor: kBlue,
      foregroundColor: Colors.black,
      extendedTextStyle: buttonText,
    ),
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: SegmentedButton.styleFrom(
        backgroundColor: kSurfaceHigh,
        foregroundColor: kMuted,
        selectedBackgroundColor: kBlue,
        selectedForegroundColor: Colors.black,
        side: BorderSide.none,
      ),
    ),
    chipTheme: base.chipTheme.copyWith(
      backgroundColor: kSurfaceHigh,
      selectedColor: kBlue,
      disabledColor: kSurfaceHigh,
      side: BorderSide.none,
      shape: const StadiumBorder(),
    ),
    inputDecorationTheme: InputDecorationThemeData(
      filled: true,
      fillColor: kSurfaceHigh,
      hintStyle: const TextStyle(color: kMuted),
      labelStyle: const TextStyle(color: kMuted),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide.none,
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: kBlue, width: 2),
      ),
    ),
  );
}
