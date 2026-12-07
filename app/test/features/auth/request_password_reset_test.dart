import 'package:bookia_mobile/core/error/failure.dart';
import 'package:bookia_mobile/features/auth/data/datasources/auth_remote_data_source.dart';
import 'package:bookia_mobile/features/auth/data/repositories/auth_repository_impl.dart';
import 'package:bookia_mobile/features/auth/domain/usecases/request_password_reset.dart';
import 'package:flutter_test/flutter_test.dart';

import 'auth_test_helpers.dart';

void main() {
  test(
    'the repository posts only the email to /auth/forgot-password',
    () async {
      String? path;
      Object? sentBody;
      final repository = AuthRepositoryImpl(
        AuthRemoteDataSource((requestPath, {body}) async {
          path = requestPath;
          sentBody = body;
          return {
            'message': 'If the email is registered, a link to reset the password was sent',
          };
        }),
      );
      await repository.requestPasswordReset('a@b.mx');
      expect(path, '/auth/forgot-password');
      expect(sentBody, {'email': 'a@b.mx'});
    },
  );

  test('the repository lets API failures through', () async {
    final repository = AuthRepositoryImpl(
      AuthRemoteDataSource((_, {body}) async => throw const RateLimitFailure()),
    );
    expect(
      repository.requestPasswordReset('a@b.mx'),
      throwsA(isA<RateLimitFailure>()),
    );
  });

  test('the use case trims the email and returns it', () async {
    final repository = FakeAuthRepository();
    final sentTo = await RequestPasswordReset(repository)('  a@b.mx ');
    expect(sentTo, 'a@b.mx');
    expect(repository.resetEmail, 'a@b.mx');
  });

  test('the use case rejects a malformed email without calling the API', () {
    final repository = FakeAuthRepository();
    expect(
      RequestPasswordReset(repository)('ana@'),
      throwsA(isA<ValidationFailure>()),
    );
    expect(repository.calls, 0);
  });
}
