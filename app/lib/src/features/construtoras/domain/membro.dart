import '../../../core/contracts.dart';

class Membro {
  final String uid;
  final bool isAdmin;
  final bool isOwner;
  final String role;
  final String email;
  final String displayName;
  final bool isActive;
  final List<String> modules;

  Membro({
    required this.uid,
    required this.isAdmin,
    this.isOwner = false,
    this.role = 'operario',
    this.email = '',
    this.displayName = '',
    this.isActive = true,
    this.modules = const [],
  });

  factory Membro.fromFirestore(Map<String, dynamic> data, String uid) {
    final isOwner = data['isOwner'] == true || data['role'] == 'owner';
    final isAdmin =
        isOwner || data['isAdmin'] == true || data['role'] == 'admin';
    final role =
        (data['role'] as String?) ??
        (isOwner ? 'owner' : (isAdmin ? 'admin' : 'operario'));
    return Membro(
      uid: uid,
      isAdmin: isAdmin,
      isOwner: isOwner,
      role: role,
      email: data['email'] as String? ?? '',
      displayName: data['displayName'] as String? ?? '',
      isActive: data['isActive'] != false,
      modules: normalizeRawModules(data['modules'], data['allowedModules']),
    );
  }
}
