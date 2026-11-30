import '../constants/app_config.dart';

abstract final class Validators {
  static final RegExp _emailRegex =
      RegExp(r'^[\w.+\-]+@([\w\-]+\.)+[A-Za-z]{2,}$');
  static final RegExp _registrationRegex = RegExp(r'^[A-Za-z0-9\-/]{3,30}$');

  static String? fullName(String? value) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return 'Full name is required';
    if (v.length < 3) return 'Enter your full name';
    if (v.length > 60) return 'Name must be 60 characters or fewer';
    return null;
  }

  static String? registrationNumber(String? value) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return 'Registration number is required';
    if (!_registrationRegex.hasMatch(v)) {
      return 'Use 3 to 30 letters, numbers, dashes or slashes';
    }
    return null;
  }

  static String? email(String? value) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return 'Email is required';
    if (!_emailRegex.hasMatch(v)) return 'Enter a valid email address';
    return null;
  }

  static String? universityEmail(String? value) {
    final base = email(value);
    if (base != null) return base;
    final domain = value!.trim().toLowerCase().split('@').last;
    if (!AppConfig.allowedEmailDomains.contains(domain)) {
      final allowed = AppConfig.allowedEmailDomains.map((d) => '@$d').join(', ');
      return 'Use your university email ($allowed)';
    }
    return null;
  }

  static String? password(String? value) {
    final v = value ?? '';
    if (v.isEmpty) return 'Password is required';
    if (v.length < AppConfig.minPasswordLength) {
      return 'Use at least ${AppConfig.minPasswordLength} characters';
    }
    return null;
  }

  static String? confirmPassword(String? value, String original) {
    if ((value ?? '').isEmpty) return 'Confirm your password';
    if (value != original) return 'Passwords do not match';
    return null;
  }

  static String? requiredField(String? value, String label) {
    if (value == null || value.trim().isEmpty) return '$label is required';
    return null;
  }

  static String? complaintTitle(String? value) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return 'Title is required';
    if (v.length < 5) return 'Describe the issue in at least 5 characters';
    if (v.length > AppConfig.maxTitleLength) {
      return 'Keep the title under ${AppConfig.maxTitleLength} characters';
    }
    return null;
  }

  static String? complaintDescription(String? value) {
    final v = value?.trim() ?? '';
    if (v.length > AppConfig.maxDescriptionLength) {
      return 'Keep the description under ${AppConfig.maxDescriptionLength} characters';
    }
    return null;
  }

  static String? roomNumber(String? value) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return 'Room number is required';
    if (v.length > 20) return 'Room number is too long';
    return null;
  }

  static String? selection(String? value, String label) {
    if (value == null || value.isEmpty) return 'Select a $label';
    return null;
  }

  static String? categoryName(String? value) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return 'Name is required';
    if (v.length < 2) return 'Use at least 2 characters';
    if (v.length > 40) return 'Keep the name under 40 characters';
    return null;
  }
}
