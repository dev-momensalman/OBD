import 'package:obd_vision/core/errors/failures.dart';
import 'package:obd_vision/core/utils/result.dart';
import '../entities/user_entity.dart';
import '../repositories/i_auth_repository.dart';
import '../validators/auth_validators.dart';

class SignInWithEmailUseCase {
  final IAuthRepository _repository;

  const SignInWithEmailUseCase(this._repository);

  Future<Result<UserEntity, Failure>> call({
    required String email,
    required String password,
    bool isArabic = false,
  }) async {
    final emailError = AuthValidators.validateEmail(email, isArabic: isArabic);
    if (emailError != null) return Err(AuthFailure(emailError));

    final passwordError = AuthValidators.validatePassword(
      password,
      minLength: 6,
      isArabic: isArabic,
    );
    if (passwordError != null) return Err(AuthFailure(passwordError));

    return _repository.signInWithEmailAndPassword(
      email: email.trim().toLowerCase(),
      password: password,
    );
  }
}
