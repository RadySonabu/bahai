import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import '../data/models/emergency_info.dart';
import '../data/models/activity_log.dart';
import '../data/repositories/emergency_repository.dart';
import '../services/activity_log_service.dart';

const _uuid = Uuid();
final _emergRepo = EmergencyRepository.instance;

// ── Household Emergency Info ───────────────────────────────────────────────

class EmergencyInfoNotifier
    extends AsyncNotifier<HouseholdEmergencyInfo?> {
  @override
  Future<HouseholdEmergencyInfo?> build() =>
      _emergRepo.getHouseholdInfo();

  Future<void> save(HouseholdEmergencyInfo info) async {
    await _emergRepo.saveHouseholdInfo(info);
    await ActivityLogService().log(
      action: ActivityAction.emergencyInfoUpdated,
      entityType: EntityType.emergencyInfo,
      entityId: info.id,
      entityName: 'Household Emergency Info',
      metadata: {},
    );
    state = AsyncData(info);
  }

  Future<HouseholdEmergencyInfo> getOrCreate() async {
    final existing = await _emergRepo.getHouseholdInfo();
    if (existing != null) return existing;
    final info = HouseholdEmergencyInfo(
      id: _uuid.v4(),
      updatedAt: DateTime.now(),
    );
    await _emergRepo.saveHouseholdInfo(info);
    state = AsyncData(info);
    return info;
  }
}

final emergencyInfoProvider =
    AsyncNotifierProvider<EmergencyInfoNotifier, HouseholdEmergencyInfo?>(
        EmergencyInfoNotifier.new);

// ── Member Emergency Profiles ──────────────────────────────────────────────

class MemberProfilesNotifier
    extends AsyncNotifier<List<MemberEmergencyProfile>> {
  @override
  Future<List<MemberEmergencyProfile>> build() =>
      _emergRepo.getAllProfiles();

  Future<void> save(MemberEmergencyProfile profile) async {
    await _emergRepo.saveProfile(profile);
    state = AsyncData(await _emergRepo.getAllProfiles());
  }

  Future<MemberEmergencyProfile> getOrCreateForUser(
      String userId, String userName) async {
    final existing = await _emergRepo.getProfileForUser(userId);
    if (existing != null) return existing;
    final profile = MemberEmergencyProfile(
      id: _uuid.v4(),
      userId: userId,
      userName: userName,
      updatedAt: DateTime.now(),
    );
    await _emergRepo.saveProfile(profile);
    state = AsyncData(await _emergRepo.getAllProfiles());
    return profile;
  }

  Future<void> delete(String userId) async {
    await _emergRepo.deleteProfile(userId);
    state = AsyncData(await _emergRepo.getAllProfiles());
  }
}

final memberProfilesProvider =
    AsyncNotifierProvider<MemberProfilesNotifier, List<MemberEmergencyProfile>>(
        MemberProfilesNotifier.new);
