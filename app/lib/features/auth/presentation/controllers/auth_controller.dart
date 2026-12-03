import 'package:bookia_mobile/core/di/providers.dart';
import 'package:bookia_mobile/core/session/session_providers.dart';
import 'package:bookia_mobile/core/session/session_status.dart';
import 'package:bookia_mobile/features/auth/domain/entities/auth_session.dart';
import 'package:bookia_mobile/features/auth/presentation/providers.dart';
import 'package:bookia_mobile/features/notifications/presentation/controllers/push_registration_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final authControllerProvider =
    NotifierProvider<AuthController, AsyncValue<AuthSession?>>(
      AuthController.new,
    );

class AuthController extends Notifier<AsyncValue<AuthSession?>> {
  @override
  AsyncValue<AuthSession?> build() => const AsyncData(null);

  Future<void> login(String email, String password, {bool staff = false}) =>
      _authenticate(
        () => ref
            .read(authRepositoryProvider)
            .login(email, password, staff: staff),
      );

  Future<void> register(String name, String email, String password) =>
      _authenticate(
        () => ref.read(authRepositoryProvider).register(name, email, password),
      );

  Future<void> _authenticate(Future<AuthSession> Function() request) async {
    if (state.isLoading) return;
    state = const AsyncLoading();
    try {
      final session = await request();
      await ref.read(tokenStorageProvider).saveToken(session.token);
      final user = session.user;
      ref
          .read(currentSessionProvider.notifier)
          .set(
            SignedInSession(
              id: user.id,
              email: user.email,
              name: user.name,
              role: user.role,
              storeId: user.storeId,
              mustChangePassword: user.mustChangePassword,
              createdAt: user.createdAt,
            ),
          );
      state = AsyncData(session);
    } catch (error, stack) {
      state = AsyncError(error, stack);
    }
  }

  Future<void> logout() async {
    // The device token is removed first, while the API still accepts us.
    await ref.read(pushRegistrationProvider.notifier).unregister();
    await ref.read(tokenStorageProvider).clearToken();
    ref.read(currentSessionProvider.notifier).set(const GuestSession());
    state = const AsyncData(null);
  }

  /// Ends the session on this phone without calling the API: used after the
  /// account was deleted, when the server already removed its devices.
  Future<void> forgetSession() async {
    ref.read(pushRegistrationProvider.notifier).forget();
    await ref.read(tokenStorageProvider).clearToken();
    ref.read(currentSessionProvider.notifier).set(const GuestSession());
    state = const AsyncData(null);
  }
}
