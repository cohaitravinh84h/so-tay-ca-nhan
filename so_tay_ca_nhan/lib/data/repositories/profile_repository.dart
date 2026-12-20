import 'package:drift/drift.dart';

import '../../core/db/app_database.dart';

class ProfileRepository {
  ProfileRepository(this._db);
  final AppDatabase _db;

  Stream<Profile?> watch() =>
      (_db.select(_db.profiles)..where((t) => t.id.equals('me'))).watchSingleOrNull();

  Future<void> save({
    required String fullName,
    required String title,
    required String organization,
    DateTime? dob,
    required String phone,
    required String email,
    required String address,
    required String bloodType,
    required String emergencyContactName,
    required String emergencyContactPhone,
    required String bio,
  }) =>
      _db.into(_db.profiles).insertOnConflictUpdate(ProfilesCompanion(
        id: const Value('me'),
        fullName: Value(fullName),
        title: Value(title),
        organization: Value(organization),
        dob: Value(dob),
        phone: Value(phone),
        email: Value(email),
        address: Value(address),
        bloodType: Value(bloodType),
        emergencyContactName: Value(emergencyContactName),
        emergencyContactPhone: Value(emergencyContactPhone),
        bio: Value(bio),
        updatedAt: Value(DateTime.now()),
      ));
}
