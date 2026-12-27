/// The profile of a signed-in person, from the Firestore `User` collection.
///
/// Older documents also contain a `password` field. The app must never read,
/// keep or write it: Firebase Authentication is what checks passwords.
class User {
  const User({
    required this.id,
    required this.name,
    required this.email,
    required this.role,
  });

  final String id;
  final String name;
  final String email;
  final String role;

  factory User.fromMap(Map<String, dynamic> map, String id) {
    final email = map['email']?.toString() ?? '';
    final name = map['name']?.toString().trim() ?? '';
    return User(
      id: id,
      name: name.isEmpty ? email.split('@').first : name,
      email: email,
      role: map['role']?.toString() ?? '',
    );
  }
}
