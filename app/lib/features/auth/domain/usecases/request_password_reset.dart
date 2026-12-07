import 'package:bookia_mobile/core/error/failure.dart';
import 'package:bookia_mobile/features/auth/domain/repositories/auth_repository.dart';

/// "¿Olvidaste tu contraseña?": asks for a reset link by email. The API
/// answers the same whether or not the email has an account, so the app never
/// says which one it was. The link opens the web, where the new password is
/// set; the app does not receive the token.
class RequestPasswordReset {
  const RequestPasswordReset(this._repository);

  static final _emailPattern = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$');

  final AuthRepository _repository;

  static bool isValidEmail(String email) => _emailPattern.hasMatch(email);

  /// Returns the trimmed email the link was asked for.
  Future<String> call(String email) async {
    final address = email.trim();
    if (!isValidEmail(address)) {
      throw const ValidationFailure('Escribe un correo válido.');
    }
    await _repository.requestPasswordReset(address);
    return address;
  }
}
