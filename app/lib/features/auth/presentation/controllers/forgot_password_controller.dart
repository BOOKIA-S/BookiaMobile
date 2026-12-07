import 'package:bookia_mobile/features/auth/presentation/providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// State of "Recupera tu contraseña": `AsyncData(null)` while the form shows,
/// `AsyncData(email)` once the link was asked for that email.
final forgotPasswordControllerProvider =
    NotifierProvider.autoDispose<ForgotPasswordController, AsyncValue<String?>>(
      ForgotPasswordController.new,
    );

class ForgotPasswordController extends Notifier<AsyncValue<String?>> {
  @override
  AsyncValue<String?> build() => const AsyncData(null);

  Future<void> submit(String email) async {
    if (state.isLoading) return;
    state = const AsyncLoading();
    try {
      final sentTo = await ref.read(requestPasswordResetProvider)(email);
      state = AsyncData(sentTo);
    } catch (error, stack) {
      state = AsyncError(error, stack);
    }
  }

  /// Back to the form to type another email.
  void reset() => state = const AsyncData(null);
}
