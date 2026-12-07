/// Official BOOKIA contact. The one place to change it in the app.
abstract final class BookiaContact {
  static const email = 'contacto.bookia@gmail.com';

  /// `mailto:` link to [email], with an optional subject.
  static Uri mailto({String? subject}) => Uri(
    scheme: 'mailto',
    path: email,
    query: subject == null ? null : 'subject=${Uri.encodeComponent(subject)}',
  );
}
