import 'package:authentication_repository/authentication_repository.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'dart:async';

enum UserRole { citizen, admin, departmentHead, municipalWorker }

class UserProfile {
  const UserProfile({required this.role, this.departmentId});

  final UserRole role;
  final String? departmentId;
}

class UserProfileRepository {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  Future<UserProfile> getOrCreateProfile(User user) async {
    final reference = _firestore.collection('users').doc(user.id);

    UserProfile parseProfile(Map<String, dynamic> data) {
      return UserProfile(
        role: UserRole.values.byName(data['role'] as String),
        departmentId: data['departmentId'] as String?,
      );
    }

    DocumentSnapshot<Map<String, dynamic>> document;

    try {
      document = await reference
          .get(const GetOptions(source: Source.server))
          .timeout(const Duration(seconds: 4));
    } on TimeoutException {
      document = await reference.get(const GetOptions(source: Source.cache));
    } on FirebaseException catch (error) {
      if (error.code != 'unavailable' && error.code != 'deadline-exceeded') {
        rethrow;
      }
      document = await reference.get(const GetOptions(source: Source.cache));
    }

    final data = document.data();
    if (data != null) return parseProfile(data);

    if (document.metadata.isFromCache) {
      throw StateError('El primer acceso necesita conexión a internet.');
    }

    return _firestore.runTransaction<UserProfile>((transaction) async {
      final current = await transaction.get(reference);
      final existing = current.data();

      if (existing != null) return parseProfile(existing);

      transaction.set(reference, {
        'uid': user.id,
        'email': user.email ?? '',
        'name': user.name ?? '',
        'role': UserRole.citizen.name,
        'departmentId': null,
        'createdAt': FieldValue.serverTimestamp(),
      });

      return const UserProfile(role: UserRole.citizen);
    });
  }
}
