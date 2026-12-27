/// Email, password and the sign-in button, as `LoginForm`.
///
/// On the web this is a real page form. Flutter's own fields pull the cursor
/// back when a password manager or a phone keyboard's "next" key moves it to
/// the password, and then the password cannot be typed.
library;

export 'login_form_flutter.dart'
    if (dart.library.js_interop) 'login_form_web.dart';
