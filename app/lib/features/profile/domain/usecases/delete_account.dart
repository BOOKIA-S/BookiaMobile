import 'package:bookia_mobile/core/error/failure.dart';
import 'package:bookia_mobile/features/profile/domain/repositories/profile_repository.dart';

/// Deletes the reader account after asking for its password (ARCO
/// cancellation, same rule as the web). The server checks the password.
class DeleteAccount {
  const DeleteAccount(this._repository);

  static const maxLength = 200;

  final ProfileRepository _repository;

  Future<void> call({required String password}) {
    if (password.isEmpty) {
      throw const ValidationFailure('Escribe tu contraseña para confirmar.');
    }
    if (password.length > maxLength) {
      throw const ValidationFailure('La contraseña no es correcta.');
    }
    return _repository.deleteAccount(password: password);
  }
}
