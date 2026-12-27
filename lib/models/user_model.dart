class UserModel {
  final String id;
  final String name;
  final String? nickname;
  final String email;
  final String major;
  final String? photoPath;

  const UserModel({
    required this.id,
    required this.name,
    this.nickname,
    required this.email,
    required this.major,
    this.photoPath,
  });

  String get displayNickname {
    final cleanNick = nickname?.trim() ?? '';
    if (cleanNick.isNotEmpty) return cleanNick;
    final parts = name.trim().split(RegExp(r'\s+'));
    return parts.isNotEmpty && parts.first.isNotEmpty ? parts.first : name;
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'name': name,
        'nickname': nickname,
        'email': email,
        'major': major,
        'photoPath': photoPath,
      };

  factory UserModel.fromMap(Map<String, dynamic> map) {
    return UserModel(
      id: map['id']?.toString() ?? 'u1',
      name: map['name']?.toString() ?? 'Mahasiswa',
      nickname: map['nickname']?.toString(),
      email: map['email']?.toString() ?? '',
      major: map['major']?.toString() ?? 'Informatika',
      photoPath: map['photoPath']?.toString(),
    );
  }
}
