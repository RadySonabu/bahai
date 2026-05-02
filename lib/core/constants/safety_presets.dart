import '../../data/models/safety_item.dart';

/// Preset SafetyItem templates.  The [id] field is a stable slug used as the
/// template key; actual saved items get a UUID id.
class SafetyPresetTemplate {
  final String name;
  final SafetyCategory category;
  final SafetyItemType type;
  final int? checkIntervalDays;
  final bool hasExpiry;
  final bool hasQuantity;

  const SafetyPresetTemplate({
    required this.name,
    required this.category,
    required this.type,
    this.checkIntervalDays,
    this.hasExpiry = false,
    this.hasQuantity = false,
  });
}

const safetyChecklistPresets = <SafetyPresetTemplate>[
  SafetyPresetTemplate(
    name: 'Smoke Detector',
    category: SafetyCategory.fireProtection,
    type: SafetyItemType.safetyChecklist,
    checkIntervalDays: 30,
  ),
  SafetyPresetTemplate(
    name: 'Fire Extinguisher',
    category: SafetyCategory.fireProtection,
    type: SafetyItemType.safetyChecklist,
    checkIntervalDays: 180,
    hasExpiry: true,
  ),
  SafetyPresetTemplate(
    name: 'Carbon Monoxide Detector',
    category: SafetyCategory.fireProtection,
    type: SafetyItemType.safetyChecklist,
    checkIntervalDays: 30,
  ),
  SafetyPresetTemplate(
    name: 'Electrical Panel Label',
    category: SafetyCategory.electricalSafety,
    type: SafetyItemType.safetyChecklist,
    checkIntervalDays: 365,
  ),
  SafetyPresetTemplate(
    name: 'GFCI Outlets Test',
    category: SafetyCategory.electricalSafety,
    type: SafetyItemType.safetyChecklist,
    checkIntervalDays: 30,
  ),
  SafetyPresetTemplate(
    name: 'Water Shut-off Valve',
    category: SafetyCategory.waterSafety,
    type: SafetyItemType.safetyChecklist,
    checkIntervalDays: 180,
  ),
  SafetyPresetTemplate(
    name: 'Gas Shut-off Valve',
    category: SafetyCategory.waterSafety,
    type: SafetyItemType.safetyChecklist,
    checkIntervalDays: 180,
  ),
  SafetyPresetTemplate(
    name: 'Emergency Exit Routes',
    category: SafetyCategory.structuralSafety,
    type: SafetyItemType.safetyChecklist,
    checkIntervalDays: 365,
  ),
  SafetyPresetTemplate(
    name: 'Door Locks & Deadbolts',
    category: SafetyCategory.structuralSafety,
    type: SafetyItemType.safetyChecklist,
    checkIntervalDays: 90,
  ),
  SafetyPresetTemplate(
    name: 'Window Locks',
    category: SafetyCategory.structuralSafety,
    type: SafetyItemType.safetyChecklist,
    checkIntervalDays: 90,
  ),
];

const disasterKitPresets = <SafetyPresetTemplate>[
  SafetyPresetTemplate(
    name: 'Drinking Water',
    category: SafetyCategory.emergencyKit,
    type: SafetyItemType.disasterKit,
    hasExpiry: true,
    hasQuantity: true,
  ),
  SafetyPresetTemplate(
    name: 'Canned Food',
    category: SafetyCategory.emergencyKit,
    type: SafetyItemType.disasterKit,
    hasExpiry: true,
    hasQuantity: true,
  ),
  SafetyPresetTemplate(
    name: 'Flashlight',
    category: SafetyCategory.emergencyKit,
    type: SafetyItemType.disasterKit,
    checkIntervalDays: 90,
  ),
  SafetyPresetTemplate(
    name: 'Extra Batteries',
    category: SafetyCategory.emergencyKit,
    type: SafetyItemType.disasterKit,
    checkIntervalDays: 180,
    hasExpiry: true,
  ),
  SafetyPresetTemplate(
    name: 'First Aid Kit',
    category: SafetyCategory.firstAid,
    type: SafetyItemType.disasterKit,
    checkIntervalDays: 90,
    hasExpiry: true,
  ),
  SafetyPresetTemplate(
    name: 'Medications',
    category: SafetyCategory.firstAid,
    type: SafetyItemType.disasterKit,
    checkIntervalDays: 30,
    hasExpiry: true,
  ),
  SafetyPresetTemplate(
    name: 'Whistle',
    category: SafetyCategory.emergencyKit,
    type: SafetyItemType.disasterKit,
    checkIntervalDays: 365,
  ),
  SafetyPresetTemplate(
    name: 'Dust Masks',
    category: SafetyCategory.naturalDisaster,
    type: SafetyItemType.disasterKit,
    hasExpiry: true,
    hasQuantity: true,
  ),
  SafetyPresetTemplate(
    name: 'Plastic Sheeting & Duct Tape',
    category: SafetyCategory.naturalDisaster,
    type: SafetyItemType.disasterKit,
    checkIntervalDays: 365,
  ),
  SafetyPresetTemplate(
    name: 'Wrench / Pliers',
    category: SafetyCategory.emergencyKit,
    type: SafetyItemType.disasterKit,
    checkIntervalDays: 365,
  ),
  SafetyPresetTemplate(
    name: 'Manual Can Opener',
    category: SafetyCategory.emergencyKit,
    type: SafetyItemType.disasterKit,
    checkIntervalDays: 365,
  ),
  SafetyPresetTemplate(
    name: 'Local Maps',
    category: SafetyCategory.emergencyKit,
    type: SafetyItemType.disasterKit,
    checkIntervalDays: 365,
  ),
  SafetyPresetTemplate(
    name: 'Important Documents Copies',
    category: SafetyCategory.documents,
    type: SafetyItemType.disasterKit,
    checkIntervalDays: 365,
  ),
  SafetyPresetTemplate(
    name: 'Phone Charger / Power Bank',
    category: SafetyCategory.emergencyKit,
    type: SafetyItemType.disasterKit,
    checkIntervalDays: 90,
  ),
];

const allPresets = [...safetyChecklistPresets, ...disasterKitPresets];
