import 'package:flutter/material.dart';

class Constants {
  static String appName = 'GnuCash Mobile';

  static Color lightPrimary = Color(0xfff3f4f9);
  static Color darkPrimary = Color(0xff2B2B2B);
  static Color lightAccent = Color(0xff597ef7);
  static Color darkAccent = Color(0xff597ef7);
  static Color lightBG = Color(0xfff3f4f9);
  static Color darkBG = Color(0xff2B2B2B);

  static TextStyle biggerFont = TextStyle(fontSize: 18.0);

  static ThemeData lightTheme = ThemeData(
    useMaterial3: false,
    primaryColor: lightPrimary,
    colorScheme: ColorScheme.light(
      primary: lightAccent,
      secondary: lightAccent,
    ),
    scaffoldBackgroundColor: lightBG,
    appBarTheme: AppBarThemeData(
      backgroundColor: darkBG,
      foregroundColor: lightBG,
      elevation: 0,
      titleTextStyle: TextStyle(
        color: lightBG,
        fontSize: 20,
        fontWeight: FontWeight.w800,
      ),
    ),
  );

  static ThemeData darkTheme = ThemeData(
    useMaterial3: false,
    brightness: Brightness.dark,
    primaryColor: darkPrimary,
    colorScheme: ColorScheme.dark(primary: darkAccent, secondary: darkAccent),
    scaffoldBackgroundColor: darkBG,
    appBarTheme: AppBarThemeData(
      backgroundColor: darkBG,
      foregroundColor: lightBG,
      elevation: 0,
      titleTextStyle: TextStyle(
        color: lightBG,
        fontSize: 20,
        fontWeight: FontWeight.w800,
      ),
    ),
  );
}
