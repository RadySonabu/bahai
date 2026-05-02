import 'package:hive/hive.dart';
import '../models/emergency_info.dart';
import '../../core/constants/app_constants.dart';

class EmergencyRepository {
  EmergencyRepository._();
  static final EmergencyRepository instance = EmergencyRepository._();

  static const _householdKey = 'household';

  Box<String> get _infoBox =>
      Hive.box<String>(AppConstants.householdEmergencyBox);
  Box<String> get _profilesBox =>
      Hive.box<String>(AppConstants.memberProfilesBox);

  // ── Household Info ────────────────────────────────────────

  Future<HouseholdEmergencyInfo?> getHouseholdInfo() async {
    final s = _infoBox.get(_householdKey);
    if (s == null) return null;
    return HouseholdEmergencyInfo.fromJsonString(s);
  }

  Future<void> saveHouseholdInfo(HouseholdEmergencyInfo info) async {
    info.updatedAt = DateTime.now();
    await _infoBox.put(_householdKey, info.toJsonString());
  }

  // ── Member Profiles ───────────────────────────────────────

  Future<List<MemberEmergencyProfile>> getAllProfiles() async {
    return _profilesBox.values
        .map((s) => MemberEmergencyProfile.fromJsonString(s))
        .toList();
  }

  Future<MemberEmergencyProfile?> getProfileForUser(String userId) async {
    final s = _profilesBox.get(userId);
    if (s == null) return null;
    return MemberEmergencyProfile.fromJsonString(s);
  }

  Future<void> saveProfile(MemberEmergencyProfile profile) async {
    profile.updatedAt = DateTime.now();
    await _profilesBox.put(profile.userId, profile.toJsonString());
  }

  Future<void> deleteProfile(String userId) async {
    await _profilesBox.delete(userId);
  }
}
