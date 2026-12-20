class AuthFormValidators {
  static String? name(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Enter your name.';
    }
    if (value.trim().length > 100) {
      return 'Name must be 100 characters or fewer.';
    }
    return null;
  }

  static String? email(String? value) {
    final normalized = value?.trim() ?? '';
    if (normalized.isEmpty) {
      return 'Enter your email address.';
    }
    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(normalized)) {
      return 'Enter a valid email address.';
    }
    return null;
  }

  static String? password(String? value) {
    if (value == null || value.length < 8) {
      return 'Password must be at least 8 characters.';
    }
    return null;
  }
}
