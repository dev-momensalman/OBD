import 'package:obd_vision/core/errors/failures.dart';
import 'package:obd_vision/core/utils/result.dart';
import '../entities/user_entity.dart';
import '../repositories/i_auth_repository.dart';
import '../validators/auth_validators.dart';

class SignUpWithEmailUseCase {
  final IAuthRepository _repository;

  const SignUpWithEmailUseCase(this._repository);

  Future<Result<UserEntity, Failure>> call({
    required String fullName,
    required String email,
    required String password,
    String? phone,
    bool isArabic = false,
  }) async {
    final trimmedName = fullName.trim();
    if (trimmedName.isEmpty) {
      return Err(AuthFailure(
        isArabic ? 'من فضلك أدخل اسمك الكامل' : 'Please enter your full name',
      ));
    }

    final emailError = AuthValidators.validateEmail(
      email,
      isArabic: isArabic,
      emptyAsInvalidFormat: true,
    );
    if (emailError != null) return Err(AuthFailure(emailError));

    final passwordError = AuthValidators.validatePassword(
      password,
      minLength: 8,
      isArabic: isArabic,
    );
    if (passwordError != null) return Err(AuthFailure(passwordError));

    return _repository.signUpWithEmail(
      fullName: trimmedName,
      email: email.trim().toLowerCase(),
      password: password,
      phone: phone?.trim(),
    );
  }
}
