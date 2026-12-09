enum PartyType {
  customer,
  farmer,
  supplier,
  dalal,
}

extension PartyTypeLabel on PartyType {
  String get label {
    switch (this) {
      case PartyType.customer:
        return 'Customer';
      case PartyType.farmer:
        return 'Farmer';
      case PartyType.supplier:
        return 'Supplier';
      case PartyType.dalal:
        return 'Dalal';
    }
  }

  String get storageValue {
    switch (this) {
      case PartyType.customer:
        return 'customer';
      case PartyType.farmer:
        return 'farmer';
      case PartyType.supplier:
        return 'supplier';
      case PartyType.dalal:
        return 'dalal';
    }
  }
}

PartyType partyTypeFromStorage(String? value) {
  switch (value) {
    case 'farmer':
      return PartyType.farmer;
    case 'supplier':
      return PartyType.supplier;
    case 'dalal':
      return PartyType.dalal;
    default:
      return PartyType.customer;
  }
}

class Party {
  final int? id;
  final String name;
  final String normalizedName;
  final PartyType type;
  final String? phone;
  final String? address;
  final String? notes;
  final DateTime createdAt;
  final DateTime lastSeenAt;
  final int transactionCount;
  final double totalAmount;
  final bool hasGrainTrade;
  final bool hasCleaningWork;

  Party({
    this.id,
    required this.name,
    required this.normalizedName,
    required this.type,
    this.phone,
    this.address,
    this.notes,
    required this.createdAt,
    required this.lastSeenAt,
    this.transactionCount = 0,
    this.totalAmount = 0,
    this.hasGrainTrade = false,
    this.hasCleaningWork = false,
  });

  factory Party.fromMap(Map<String, dynamic> map) {
    return Party(
      id: map['id'] as int?,
      name: map['name'] as String,
      normalizedName: map['normalizedName'] as String,
      type: partyTypeFromStorage(map['partyType'] as String?),
      phone: map['phone'] as String?,
      address: map['address'] as String?,
      notes: map['notes'] as String?,
      createdAt: DateTime.parse(map['createdAt'] as String),
      lastSeenAt: DateTime.parse(map['lastSeenAt'] as String),
      transactionCount: (map['transactionCount'] as int?) ?? 0,
      totalAmount: ((map['totalAmount'] as num?) ?? 0).toDouble(),
      hasGrainTrade: ((map['hasGrainTrade'] as num?) ?? 0) > 0,
      hasCleaningWork: ((map['hasCleaningWork'] as num?) ?? 0) > 0,
    );
  }

  /// Serializes to JSON for cloud backup. Separate from SQLite column mapping.
  Map<String, dynamic> toJsonMap() => {
        'id': id,
        'name': name,
        'normalizedName': normalizedName,
        'partyType': type.storageValue,
        'phone': phone,
        'address': address,
        'notes': notes,
        'createdAt': createdAt.toIso8601String(),
        'lastSeenAt': lastSeenAt.toIso8601String(),
      };

  /// Deserializes from cloud backup JSON.
  factory Party.fromJsonMap(Map<String, dynamic> json) {
    return Party(
      id: json['id'] as int?,
      name: json['name'] as String,
      normalizedName: json['normalizedName'] as String,
      type: partyTypeFromStorage(json['partyType'] as String?),
      phone: json['phone'] as String?,
      address: json['address'] as String?,
      notes: json['notes'] as String?,
      createdAt: DateTime.parse(json['createdAt'] as String),
      lastSeenAt: DateTime.parse(json['lastSeenAt'] as String),
    );
  }
}
