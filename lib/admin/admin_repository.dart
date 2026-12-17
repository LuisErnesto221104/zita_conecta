import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:zita_conecta/users/user_profile_repository.dart';

class Department {
  const Department({required this.id, required this.name});

  final String id;
  final String name;
}

class ManagedUser {
  const ManagedUser({
    required this.uid,
    required this.name,
    required this.email,
    required this.role,
    this.departmentId,
  });

  final String uid;
  final String name;
  final String email;
  final UserRole role;
  final String? departmentId;
}

class AdminRepository {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  Stream<List<Department>> watchDepartments() {
    return _firestore.collection('departments').orderBy('name').snapshots().map(
      (snapshot) {
        return snapshot.docs.map((doc) {
          return Department(id: doc.id, name: doc.data()['name'] as String);
        }).toList();
      },
    );
  }

  Stream<List<ManagedUser>> watchUsers() {
    return _firestore.collection('users').orderBy('email').snapshots().map((
      snapshot,
    ) {
      return snapshot.docs.map((doc) {
        final data = doc.data();

        return ManagedUser(
          uid: doc.id,
          name: data['name'] as String,
          email: data['email'] as String,
          role: UserRole.values.byName(data['role'] as String),
          departmentId: data['departmentId'] as String?,
        );
      }).toList();
    });
  }

  Future<void> saveDepartment(String name, {String? id}) async {
    final departmentName = name.trim();

    if (departmentName.isEmpty || departmentName.length > 100) {
      throw ArgumentError('Nombre de departamento inválido');
    }

    final collection = _firestore.collection('departments');

    if (id == null) {
      await collection.add({'name': departmentName});
    } else {
      await collection.doc(id).update({'name': departmentName});
    }
  }

  Future<void> assignRole(
    String uid,
    UserRole role,
    String? departmentId,
  ) async {
    await _firestore.collection('users').doc(uid).update({
      'role': role.name,
      'departmentId': departmentId,
    });
  }
}
