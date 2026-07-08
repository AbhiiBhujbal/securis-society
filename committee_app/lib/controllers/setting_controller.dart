import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';

class SettingsController extends GetxController {
  final GetStorage _storage = GetStorage();

  // Reactive state for loading and dark mode
  final isLoading = false.obs;
  final isDarkMode = false.obs;

  @override
  void onInit() {
    super.onInit();
    _loadThemePreference();
  }

  /// Load saved theme preference from local storage
  void _loadThemePreference() {
    isDarkMode.value = _storage.read('isDarkMode') ?? false;
    _applyTheme();
  }

  /// Toggle dark/light theme and save preference
  Future<void> toggleTheme() async {
    isLoading.value = true;
    try {
      isDarkMode.value = !isDarkMode.value;
      await _storage.write('isDarkMode', isDarkMode.value);
      _applyTheme();
    } catch (e) {
      Get.snackbar(
        'Error',
        'Failed to change theme. Please try again.',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.red.shade100,
        colorText: Colors.red.shade900,
      );
    } finally {
      isLoading.value = false;
    }
  }

  /// Apply the selected theme globally
  void _applyTheme() {
    Get.changeThemeMode(
      isDarkMode.value ? ThemeMode.dark : ThemeMode.light,
    );
  }
}