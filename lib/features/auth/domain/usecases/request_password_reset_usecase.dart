import 'package:obd_vision/core/errors/failures.dart';
import 'package:obd_vision/core/utils/result.dart';
import '../repositories/i_auth_repository.dart';
import '../validators/auth_validators.dart';

class RequestPasswordResetUseCase {
  final IAuthRepository _repository;

  const RequestPasswordResetUseCase(this._repository);

  Future<Result<void, Failure>> call({
    required String email,
    bool isArabic = false,
  }) async {
    final emailError = AuthValidators.validateEmail(
      email,
      isArabic: isArabic,
      emptyAsInvalidFormat: true,
    );
    if (emailError != null) return Err(AuthFailure(emailError));

    return _repository.requestPasswordReset(email: email.trim().toLowerCase());
  }
}
