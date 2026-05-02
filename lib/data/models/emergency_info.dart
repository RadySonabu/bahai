import 'dart:convert';

class HouseholdEmergencyInfo {
  final String id;
  String homeAddress;
  String emergencyNumber; // local emergency number (e.g. 911)
  String? nearestHospitalName;
  String? nearestHospitalAddress;
  String? nearestHospitalPhone;
  String? nearestPoliceStation;
  String? nearestPolicePhone;
  String? nearestFireStation;
  String? nearestFirePhone;
  String? insurancePolicyNumber;
  String? insuranceProvider;
  String? insurancePhone;
  Map<String, String> utilityEmergencyNumbers; // {'Electric':'xxx', ...}
  String? additionalNotes;
  DateTime updatedAt;

  HouseholdEmergencyInfo({
    required this.id,
    this.homeAddress = '',
    this.emergencyNumber = '911',
    this.nearestHospitalName,
    this.nearestHospitalAddress,
    this.nearestHospitalPhone,
    this.nearestPoliceStation,
    this.nearestPolicePhone,
    this.nearestFireStation,
    this.nearestFirePhone,
    this.insurancePolicyNumber,
    this.insuranceProvider,
    this.insurancePhone,
    Map<String, String>? utilityEmergencyNumbers,
    this.additionalNotes,
    required this.updatedAt,
  }) : utilityEmergencyNumbers = utilityEmergencyNumbers ?? {};

  bool get isMinimallyFilled => homeAddress.isNotEmpty;

  Map<String, dynamic> toJson() => {
        'id': id,
        'homeAddress': homeAddress,
        'emergencyNumber': emergencyNumber,
        'nearestHospitalName': nearestHospitalName,
        'nearestHospitalAddress': nearestHospitalAddress,
        'nearestHospitalPhone': nearestHospitalPhone,
        'nearestPoliceStation': nearestPoliceStation,
        'nearestPolicePhone': nearestPolicePhone,
        'nearestFireStation': nearestFireStation,
        'nearestFirePhone': nearestFirePhone,
        'insurancePolicyNumber': insurancePolicyNumber,
        'insuranceProvider': insuranceProvider,
        'insurancePhone': insurancePhone,
        'utilityEmergencyNumbers': utilityEmergencyNumbers,
        'additionalNotes': additionalNotes,
        'updatedAt': updatedAt.toIso8601String(),
      };

  static HouseholdEmergencyInfo fromJson(Map<String, dynamic> j) =>
      HouseholdEmergencyInfo(
        id: j['id'] as String,
        homeAddress: (j['homeAddress'] as String?) ?? '',
        emergencyNumber: (j['emergencyNumber'] as String?) ?? '911',
        nearestHospitalName: j['nearestHospitalName'] as String?,
        nearestHospitalAddress: j['nearestHospitalAddress'] as String?,
        nearestHospitalPhone: j['nearestHospitalPhone'] as String?,
        nearestPoliceStation: j['nearestPoliceStation'] as String?,
        nearestPolicePhone: j['nearestPolicePhone'] as String?,
        nearestFireStation: j['nearestFireStation'] as String?,
        nearestFirePhone: j['nearestFirePhone'] as String?,
        insurancePolicyNumber: j['insurancePolicyNumber'] as String?,
        insuranceProvider: j['insuranceProvider'] as String?,
        insurancePhone: j['insurancePhone'] as String?,
        utilityEmergencyNumbers:
            (j['utilityEmergencyNumbers'] as Map?)?.cast<String, String>() ??
                {},
        additionalNotes: j['additionalNotes'] as String?,
        updatedAt: DateTime.parse(j['updatedAt'] as String),
      );

  String toJsonString() => jsonEncode(toJson());
  static HouseholdEmergencyInfo fromJsonString(String s) =>
      fromJson(jsonDecode(s) as Map<String, dynamic>);
}

class MemberEmergencyProfile {
  final String id;
  final String userId;
  String userName;
  String? bloodType; // A+, A−, B+, B−, AB+, AB−, O+, O−, Unknown
  List<String> allergies;
  List<String> medicalConditions;
  List<String> currentMedications;
  String? emergencyContactName;
  String? emergencyContactRelation;
  String? emergencyContactPhone;
  String? emergencyContactName2;
  String? emergencyContactRelation2;
  String? emergencyContactPhone2;
  String? doctorName;
  String? doctorPhone;
  String? insuranceId;
  String? specialNotes;
  DateTime updatedAt;

  MemberEmergencyProfile({
    required this.id,
    required this.userId,
    required this.userName,
    this.bloodType,
    List<String>? allergies,
    List<String>? medicalConditions,
    List<String>? currentMedications,
    this.emergencyContactName,
    this.emergencyContactRelation,
    this.emergencyContactPhone,
    this.emergencyContactName2,
    this.emergencyContactRelation2,
    this.emergencyContactPhone2,
    this.doctorName,
    this.doctorPhone,
    this.insuranceId,
    this.specialNotes,
    required this.updatedAt,
  })  : allergies = allergies ?? [],
        medicalConditions = medicalConditions ?? [],
        currentMedications = currentMedications ?? [];

  Map<String, dynamic> toJson() => {
        'id': id,
        'userId': userId,
        'userName': userName,
        'bloodType': bloodType,
        'allergies': allergies,
        'medicalConditions': medicalConditions,
        'currentMedications': currentMedications,
        'emergencyContactName': emergencyContactName,
        'emergencyContactRelation': emergencyContactRelation,
        'emergencyContactPhone': emergencyContactPhone,
        'emergencyContactName2': emergencyContactName2,
        'emergencyContactRelation2': emergencyContactRelation2,
        'emergencyContactPhone2': emergencyContactPhone2,
        'doctorName': doctorName,
        'doctorPhone': doctorPhone,
        'insuranceId': insuranceId,
        'specialNotes': specialNotes,
        'updatedAt': updatedAt.toIso8601String(),
      };

  static MemberEmergencyProfile fromJson(Map<String, dynamic> j) =>
      MemberEmergencyProfile(
        id: j['id'] as String,
        userId: j['userId'] as String,
        userName: j['userName'] as String,
        bloodType: j['bloodType'] as String?,
        allergies: (j['allergies'] as List?)?.cast<String>() ?? [],
        medicalConditions:
            (j['medicalConditions'] as List?)?.cast<String>() ?? [],
        currentMedications:
            (j['currentMedications'] as List?)?.cast<String>() ?? [],
        emergencyContactName: j['emergencyContactName'] as String?,
        emergencyContactRelation: j['emergencyContactRelation'] as String?,
        emergencyContactPhone: j['emergencyContactPhone'] as String?,
        emergencyContactName2: j['emergencyContactName2'] as String?,
        emergencyContactRelation2: j['emergencyContactRelation2'] as String?,
        emergencyContactPhone2: j['emergencyContactPhone2'] as String?,
        doctorName: j['doctorName'] as String?,
        doctorPhone: j['doctorPhone'] as String?,
        insuranceId: j['insuranceId'] as String?,
        specialNotes: j['specialNotes'] as String?,
        updatedAt: DateTime.parse(j['updatedAt'] as String),
      );

  String toJsonString() => jsonEncode(toJson());
  static MemberEmergencyProfile fromJsonString(String s) =>
      fromJson(jsonDecode(s) as Map<String, dynamic>);
}

const bloodTypes = ['A+', 'A−', 'B+', 'B−', 'AB+', 'AB−', 'O+', 'O−', 'Unknown'];
