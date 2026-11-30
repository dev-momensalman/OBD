/// Shared pure-Dart domain validators for authentication workflows.
class AuthValidators {
  AuthValidators._();

  static final RegExp _emailRegex =
      RegExp(r'^[\w\-.+]+@([\w-]+\.)+[\w-]{2,}$');

  /// Validates an email address and returns a localized error message or `null`.
  static String? validateEmail(
    String rawEmail, {
    bool isArabic = false,
    bool emptyAsInvalidFormat = false,
  }) {
    final trimmed = rawEmail.trim().toLowerCase();
    if (trimmed.isEmpty) {
      if (emptyAsInvalidFormat) {
        return isArabic
            ? 'من فضلك أدخل بريداً إلكترونياً صحيحاً'
            : 'Please enter a valid email address';
      }
      return isArabic
          ? 'من فضلك أدخل البريد الإلكتروني'
          : 'Please enter your email address';
    }
    if (!_emailRegex.hasMatch(trimmed)) {
      return isArabic
          ? 'من فضلك أدخل بريداً إلكترونياً صحيحاً'
          : 'Please enter a valid email address';
    }
    return null;
  }

  /// Validates a password against [minLength] and returns a localized error or `null`.
  static String? validatePassword(
    String password, {
    int minLength = 8,
    bool isArabic = false,
  }) {
    if (password.isEmpty) {
      return isArabic
          ? 'من فضلك أدخل كلمة المرور'
          : 'Please enter your password';
    }
    if (password.length < minLength) {
      if (minLength == 8) {
        return isArabic
            ? 'الباسوورد لازم يكون 8 حروف على الأقل'
            : 'Password must be at least 8 characters';
      }
      return isArabic
          ? 'كلمة المرور يجب أن تكون $minLength أحرف على الأقل'
          : 'Password must be at least $minLength characters';
    }
    return null;
  }
}
