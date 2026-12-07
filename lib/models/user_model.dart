class UserModel {
  final String id;
  final String name;
  final String email;
  final String major;

  const UserModel({
    required this.id,
    required this.name,
    required this.email,
    required this.major,
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'name': name,
        'email': email,
        'major': major,
      };

  factory UserModel.fromMap(Map<String, dynamic> map) {
    return UserModel(
      id: map['id']?.toString() ?? 'u1',
      name: map['name']?.toString() ?? 'Mahasiswa',
      email: map['email']?.toString() ?? '',
      major: map['major']?.toString() ?? 'Informatika',
    );
  }
}
