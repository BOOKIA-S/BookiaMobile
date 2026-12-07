typedef AuthPost = Future<Map<String, dynamic>> Function(
  String path, {
  Object? body,
});

/// Receives ApiClient.post from the feature provider.
class AuthRemoteDataSource {
  const AuthRemoteDataSource(this.post);

  final AuthPost post;

  Future<Map<String, dynamic>> login(
    String email,
    String password, {
    bool staff = false,
  }) => post(
    '/auth/login',
    body: {
      'email': email,
      'password': password,
      'client': 'mobile',
      if (staff) 'portal': 'admin',
    },
  );

  Future<Map<String, dynamic>> register(
    String name,
    String email,
    String password,
  ) => post(
    '/auth/register',
    body: {
      'name': name,
      'email': email,
      'password': password,
      'client': 'mobile',
    },
  );

  /// Always 202 with a generic message: it never says whether the email has
  /// an account. The email links to the web to set the new password.
  Future<Map<String, dynamic>> forgotPassword(String email) =>
      post('/auth/forgot-password', body: {'email': email});
}
