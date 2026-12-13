class UserModel {
  final String id;
  final String name;
  final String email;
  final String major;
  final String? photoPath;

  const UserModel({
    required this.id,
    required this.name,
    required this.email,
    required this.major,
    this.photoPath,
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'name': name,
        'email': email,
        'major': major,
        'photoPath': photoPath,
      };

  factory UserModel.fromMap(Map<String, dynamic> map) {
    return UserModel(
      id: map['id']?.toString() ?? 'u1',
      name: map['name']?.toString() ?? 'Mahasiswa',
      email: map['email']?.toString() ?? '',
      major: map['major']?.toString() ?? 'Informatika',
      photoPath: map['photoPath']?.toString(),
    );
  }
}
