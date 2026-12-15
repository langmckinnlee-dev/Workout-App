import 'package:material_ui/material_ui.dart';

// App colors: black background, with white, blue and green text.
// Change these two lines to re-color the whole app.
const kBlue = Colors.lightBlueAccent;
const kGreen = Colors.greenAccent;

ThemeData buildAppTheme() {
  return ThemeData(
    brightness: Brightness.dark,
    scaffoldBackgroundColor: Colors.black,
    colorScheme: const ColorScheme.dark(
      primary: kBlue,
      secondary: kGreen,
      surface: Colors.black,
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: Colors.black,
      foregroundColor: Colors.white,
    ),
    drawerTheme: const DrawerThemeData(backgroundColor: Color(0xFF111111)),
    cardTheme: CardThemeData(
      color: const Color(0xFF111111),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: Colors.white24),
      ),
    ),
    dialogTheme: const DialogThemeData(backgroundColor: Color(0xFF111111)),
  );
}
