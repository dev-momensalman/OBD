import 'package:obd_vision/core/errors/failures.dart';
import 'package:obd_vision/core/utils/result.dart';
import '../entities/user_entity.dart';
import '../repositories/i_auth_repository.dart';
import '../validators/auth_validators.dart';

class UpdatePasswordUseCase {
  final IAuthRepository _repository;

  const UpdatePasswordUseCase(this._repository);

  Future<Result<UserEntity, Failure>> call({
    required String newPassword,
    bool isArabic = false,
  }) async {
    final passwordError = AuthValidators.validatePassword(
      newPassword,
      minLength: 8,
      isArabic: isArabic,
    );
    if (passwordError != null) return Err(AuthFailure(passwordError));

    return _repository.updatePassword(newPassword: newPassword);
  }
}
