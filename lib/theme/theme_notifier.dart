import 'package:flutter/material.dart';

class ThemeNotifier extends ChangeNotifier {
  // Varsayılan olarak telefonun ayarını dinleyerek başla
  ThemeMode _themeMode = ThemeMode.system;

  // Diğer widget'ların mevcut temayı okuyabilmesi için 'getter'
  ThemeMode get themeMode => _themeMode;

  // Temayı değiştirecek ve "dinleyenlere" haber verecek fonksiyon
  void setThemeMode(ThemeMode mode) {
    _themeMode = mode;
    notifyListeners(); // Bu, MaterialApp'in yeniden çizilmesini tetikler
  }
}