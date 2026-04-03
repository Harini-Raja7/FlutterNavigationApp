/// Represents an authenticated user
class UserModel {
  final String uid;
  final String phoneNumber;
  final String? displayName;
  final String? photoUrl;

  const UserModel({
    required this.uid,
    required this.phoneNumber,
    this.displayName,
    this.photoUrl,
  });

  factory UserModel.fromFirebase({
    required String uid,
    required String phoneNumber,
    String? displayName,
    String? photoUrl,
  }) {
    return UserModel(
      uid: uid,
      phoneNumber: phoneNumber,
      displayName: displayName,
      photoUrl: photoUrl,
    );
  }

  Map<String, dynamic> toJson() => {
        'uid': uid,
        'phoneNumber': phoneNumber,
        'displayName': displayName,
        'photoUrl': photoUrl,
      };
}
