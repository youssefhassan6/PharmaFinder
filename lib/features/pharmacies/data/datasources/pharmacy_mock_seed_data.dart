import '../../domain/entities/opening_hours.dart';

/// Deterministic reference UTC timestamp used by mock pharmacy fixtures.
final DateTime defaultPharmacyMockNow = DateTime.utc(2026, 1, 1, 12);

/// Deterministic mock JSON payloads for [Pharmacy] organizations.
List<Map<String, Object?>> buildMockPharmacyPayloads() => <Map<String, Object?>>[
  <String, Object?>{
    'id': 'pharmacy-1',
    'displayName': 'Central Pharmacy',
    'description':
        'Community and prescription pharmacy network serving Downtown and East districts.',
    'isActive': true,
  },
  <String, Object?>{
    'id': 'pharmacy-2',
    'displayName': 'North Pharmacy',
    'description':
        'Neighborhood pharmacy group focused on chronic care and family health.',
    'isActive': true,
  },
  <String, Object?>{
    'id': 'pharmacy-3',
    'displayName': 'Nile Care Pharmacy',
    'description': 'Hospital-adjacent and specialty compounding branches.',
    'isActive': true,
  },
  <String, Object?>{
    'id': 'pharmacy-4',
    'displayName': 'Harbor Pharmacy',
    'description': 'Temporarily inactive partner organization.',
    'isActive': false,
  },
];

/// Deterministic mock JSON payloads for [PharmacyBranch] records.
List<Map<String, Object?>> buildMockBranchPayloads() => <Map<String, Object?>>[
  <String, Object?>{
    'id': 'branch-1',
    'pharmacyId': 'pharmacy-1',
    'displayName': 'Central Downtown',
    'location': <String, Object?>{'latitude': 30.0444, 'longitude': 31.2357},
    'addressLabel': '14 Tahrir Square, Downtown',
    'phoneNumber': '+20 2 2574 1100',
    'openingHours': <String, Object?>{
      'timezone': 'Africa/Cairo',
      'weeklyPeriods': <String, Object?>{
        Weekday.monday.name: <Map<String, Object?>>[
          <String, Object?>{'opensAt': '08:00', 'closesAt': '22:00'},
        ],
        Weekday.tuesday.name: <Map<String, Object?>>[
          <String, Object?>{'opensAt': '08:00', 'closesAt': '22:00'},
        ],
        Weekday.wednesday.name: <Map<String, Object?>>[
          <String, Object?>{'opensAt': '08:00', 'closesAt': '22:00'},
        ],
        Weekday.thursday.name: <Map<String, Object?>>[
          <String, Object?>{'opensAt': '08:00', 'closesAt': '22:00'},
        ],
        Weekday.friday.name: <Map<String, Object?>>[
          <String, Object?>{'opensAt': '09:00', 'closesAt': '22:00'},
        ],
        Weekday.saturday.name: <Map<String, Object?>>[
          <String, Object?>{'opensAt': '09:00', 'closesAt': '20:00'},
        ],
        Weekday.sunday.name: <Map<String, Object?>>[],
      },
      'specialDays': <Map<String, Object?>>[
        <String, Object?>{
          'date': '2026-01-01',
          'label': 'New Year Schedule',
          'periods': <Map<String, Object?>>[
            <String, Object?>{'opensAt': '10:00', 'closesAt': '16:00'},
          ],
        },
        <String, Object?>{
          'date': '2026-01-07',
          'label': 'Public Holiday',
          'periods': <Map<String, Object?>>[],
        },
      ],
    },
    'isActive': true,
  },
  <String, Object?>{
    'id': 'branch-2',
    'pharmacyId': 'pharmacy-1',
    'displayName': 'Central East',
    'location': <String, Object?>{'latitude': 30.0500, 'longitude': 31.2400},
    'addressLabel': '88 Abbas El-Akkad St, East District',
    'phoneNumber': '+20 2 2271 3320',
    'openingHours': <String, Object?>{
      'timezone': 'Africa/Cairo',
      'weeklyPeriods': <String, Object?>{
        for (final day in Weekday.values)
          day.name: <Map<String, Object?>>[
            <String, Object?>{'opensAt': '09:00', 'closesAt': '21:00'},
          ],
      },
      'specialDays': <Map<String, Object?>>[],
    },
    'isActive': true,
  },
  <String, Object?>{
    'id': 'branch-3',
    'pharmacyId': 'pharmacy-2',
    'displayName': 'North Main',
    'location': <String, Object?>{'latitude': 30.0700, 'longitude': 31.2500},
    'addressLabel': '21 Corniche El-Nile, North District',
    'phoneNumber': '+20 2 2430 8890',
    'openingHours': <String, Object?>{
      'timezone': 'Africa/Cairo',
      'weeklyPeriods': <String, Object?>{
        Weekday.monday.name: <Map<String, Object?>>[
          <String, Object?>{'opensAt': '08:30', 'closesAt': '20:30'},
        ],
        Weekday.tuesday.name: <Map<String, Object?>>[
          <String, Object?>{'opensAt': '08:30', 'closesAt': '20:30'},
        ],
        Weekday.wednesday.name: <Map<String, Object?>>[
          <String, Object?>{'opensAt': '08:30', 'closesAt': '20:30'},
        ],
        Weekday.thursday.name: <Map<String, Object?>>[
          <String, Object?>{'opensAt': '08:30', 'closesAt': '20:30'},
        ],
        Weekday.friday.name: <Map<String, Object?>>[
          <String, Object?>{'opensAt': '13:00', 'closesAt': '21:00'},
        ],
        Weekday.saturday.name: <Map<String, Object?>>[
          <String, Object?>{'opensAt': '09:00', 'closesAt': '18:00'},
        ],
      },
      'specialDays': <Map<String, Object?>>[],
    },
    'isActive': true,
  },
  <String, Object?>{
    'id': 'branch-4',
    'pharmacyId': 'pharmacy-2',
    'displayName': 'North West',
    'location': <String, Object?>{'latitude': 30.1000, 'longitude': 31.2800},
    'addressLabel': '5 Orouba Ave, Northwest District',
    'isActive': true,
  },
  <String, Object?>{
    'id': 'branch-5',
    'pharmacyId': 'pharmacy-3',
    'displayName': 'Nile Care Maadi',
    'location': <String, Object?>{'latitude': 29.9602, 'longitude': 31.2569},
    'addressLabel': '12 Road 9, Maadi',
    'phoneNumber': '+20 2 2358 4412',
    'openingHours': <String, Object?>{
      'timezone': 'Africa/Cairo',
      'weeklyPeriods': <String, Object?>{
        Weekday.monday.name: <Map<String, Object?>>[
          <String, Object?>{'opensAt': '09:00', 'closesAt': '18:00'},
        ],
        Weekday.tuesday.name: <Map<String, Object?>>[
          <String, Object?>{'opensAt': '09:00', 'closesAt': '18:00'},
        ],
        Weekday.wednesday.name: <Map<String, Object?>>[
          <String, Object?>{'opensAt': '09:00', 'closesAt': '18:00'},
        ],
        Weekday.thursday.name: <Map<String, Object?>>[
          <String, Object?>{'opensAt': '09:00', 'closesAt': '18:00'},
        ],
        Weekday.saturday.name: <Map<String, Object?>>[
          <String, Object?>{'opensAt': '10:00', 'closesAt': '14:00'},
          <String, Object?>{'opensAt': '16:00', 'closesAt': '20:00'},
        ],
      },
      'specialDays': <Map<String, Object?>>[],
    },
    'isActive': true,
  },
  <String, Object?>{
    'id': 'branch-6',
    'pharmacyId': 'pharmacy-3',
    'displayName': 'Nile Care Zamalek',
    'location': <String, Object?>{'latitude': 30.0609, 'longitude': 31.2197},
    'addressLabel': '3 26th of July Corridor, Zamalek',
    'phoneNumber': '+20 2 2735 9011',
    'isActive': false,
  },
  <String, Object?>{
    'id': 'branch-7',
    'pharmacyId': 'pharmacy-4',
    'displayName': 'Harbor Port',
    'location': <String, Object?>{'latitude': 30.0850, 'longitude': 31.3200},
    'addressLabel': '42 Port Said Rd, Harbor District',
    'isActive': false,
  },
];

/// Deterministic mock JSON payloads for [MedicineAvailability] records.
List<Map<String, Object?>> buildMockAvailabilityPayloads({DateTime? now}) {
  final reference = (now ?? defaultPharmacyMockNow).toUtc();
  return <Map<String, Object?>>[
    <String, Object?>{
      'medicineId': 'medicine-1',
      'pharmacyBranchId': 'branch-1',
      'status': 'available',
      'observedAt': reference.subtract(const Duration(minutes: 15)).toIso8601String(),
      'validUntil': reference.add(const Duration(hours: 1)).toIso8601String(),
      'lastUpdatedAt': reference.subtract(const Duration(minutes: 15)).toIso8601String(),
    },
    <String, Object?>{
      'medicineId': 'medicine-1',
      'pharmacyBranchId': 'branch-2',
      'status': 'unavailable',
      'observedAt': reference.subtract(const Duration(minutes: 10)).toIso8601String(),
      'validUntil': reference.add(const Duration(hours: 1)).toIso8601String(),
      'lastUpdatedAt': reference.subtract(const Duration(minutes: 10)).toIso8601String(),
    },
    <String, Object?>{
      'medicineId': 'medicine-1',
      'pharmacyBranchId': 'branch-3',
      'status': 'unknown',
      'observedAt': reference.subtract(const Duration(minutes: 20)).toIso8601String(),
      'validUntil': reference.add(const Duration(hours: 1)).toIso8601String(),
    },
    <String, Object?>{
      'medicineId': 'medicine-1',
      'pharmacyBranchId': 'branch-5',
      'status': 'available',
      'observedAt': reference.subtract(const Duration(hours: 3)).toIso8601String(),
      'validUntil': reference.subtract(const Duration(minutes: 30)).toIso8601String(),
    },
    <String, Object?>{
      'medicineId': 'medicine-2',
      'pharmacyBranchId': 'branch-1',
      'status': 'available',
      'observedAt': reference.subtract(const Duration(hours: 2)).toIso8601String(),
      'validUntil': reference.subtract(const Duration(hours: 1)).toIso8601String(),
    },
    <String, Object?>{
      'medicineId': 'medicine-2',
      'pharmacyBranchId': 'branch-2',
      'status': 'available',
      'observedAt': reference.subtract(const Duration(minutes: 5)).toIso8601String(),
      'validUntil': reference.add(const Duration(hours: 2)).toIso8601String(),
    },
    <String, Object?>{
      'medicineId': 'medicine-2',
      'pharmacyBranchId': 'branch-3',
      'status': 'unavailable',
      'observedAt': reference.subtract(const Duration(minutes: 30)).toIso8601String(),
      'validUntil': reference.add(const Duration(minutes: 30)).toIso8601String(),
    },
    <String, Object?>{
      'medicineId': 'medicine-2',
      'pharmacyBranchId': 'branch-5',
      'status': 'unknown',
      'observedAt': reference.subtract(const Duration(minutes: 45)).toIso8601String(),
      'validUntil': reference.add(const Duration(minutes: 45)).toIso8601String(),
    },
    <String, Object?>{
      'medicineId': 'medicine-3',
      'pharmacyBranchId': 'branch-1',
      'status': 'available',
      'observedAt': reference.subtract(const Duration(minutes: 20)).toIso8601String(),
    },
    <String, Object?>{
      'medicineId': 'medicine-3',
      'pharmacyBranchId': 'branch-3',
      'status': 'available',
      'observedAt': reference.subtract(const Duration(minutes: 10)).toIso8601String(),
      'validUntil': reference.add(const Duration(hours: 1)).toIso8601String(),
    },
  ];
}

/// Default known medicine IDs for deterministic mock availability lookups.
const Set<String> defaultMockMedicineIds = <String>{
  'medicine-1',
  'medicine-2',
  'medicine-3',
};
