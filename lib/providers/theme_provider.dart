import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ThemeProvider extends ChangeNotifier {
  final SharedPreferencesAsync preferences;
  ThemeProvider({SharedPreferencesAsync? preferences})
    : preferences = preferences ?? SharedPreferencesAsync();

  ThemeMode mode = ThemeMode.system;

  Future<void> load() async {
    final index = await preferences.getInt('themeMode') ?? 0;
    mode = ThemeMode.values[index.clamp(0, 2).toInt()];
    notifyListeners();
  }

  Future<void> setMode(ThemeMode value) async {
    await preferences.setInt('themeMode', value.index);
    mode = value;
    notifyListeners();
  }
}
