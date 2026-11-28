// lib/models/RoomModel.dart
// ─────────────────────────────────────────────────────────────────────────────
// Represents an individual room in a hostel with vacancy tracking.
// ─────────────────────────────────────────────────────────────────────────────

class RoomModel {
  final String id;
  final String roomNumber;             // e.g. "Room 101"
  final String type;                   // 'Single', 'Double', 'Triple', 'Dormitory'
  final int capacity;                  // Total bed/vacancy count
  final List<String> assignedStudents; // Student/manual IDs indexed per bed slot (empty string if vacant)
  final List<String> assignedStudentNames; // Student names indexed per bed slot (empty string if vacant)

  RoomModel({
    required this.id,
    required this.roomNumber,
    required this.type,
    required this.capacity,
    int? vacancies,
    List<String> assignedStudents = const [],
    List<String> assignedStudentNames = const [],
  })  : assignedStudents = _normalizeList(assignedStudents, capacity),
        assignedStudentNames = _normalizeList(assignedStudentNames, capacity);

  // Pad or trim list to match capacity exactly so each bed index has its own slot
  static List<String> _normalizeList(List<String> list, int cap) {
    if (cap <= 0) return const [];
    final result = List<String>.filled(cap, '');
    for (int i = 0; i < cap && i < list.length; i++) {
      result[i] = list[i].trim();
    }
    return result;
  }

  // ── Helper Bed-Slot Getters & Methods ───────────────────────────────────────
  bool isBedOccupied(int bedIndex) {
    if (bedIndex < 0 || bedIndex >= assignedStudents.length) return false;
    return assignedStudents[bedIndex].trim().isNotEmpty;
  }

  String? getBedStudentId(int bedIndex) {
    if (!isBedOccupied(bedIndex)) return null;
    return assignedStudents[bedIndex].trim();
  }

  String? getBedStudentName(int bedIndex) {
    if (bedIndex < 0 || bedIndex >= assignedStudentNames.length) {
      return isBedOccupied(bedIndex) ? 'Resident' : null;
    }
    final name = assignedStudentNames[bedIndex].trim();
    if (name.isNotEmpty) return name;
    return isBedOccupied(bedIndex) ? 'Resident' : null;
  }

  bool isBedManual(int bedIndex) {
    final id = getBedStudentId(bedIndex);
    return id != null && id.startsWith('manual_');
  }

  int get occupied =>
      assignedStudents.where((s) => s.trim().isNotEmpty).length;

  int get vacancies => (capacity - occupied).clamp(0, capacity);

  bool get isFilled => occupied >= capacity;
  bool get hasVacancy => occupied < capacity;

  // Helper to determine default capacity from room type
  static int defaultCapacityForType(String type) {
    switch (type.toLowerCase()) {
      case 'single':
        return 1;
      case 'double':
        return 2;
      case 'triple':
        return 3;
      case 'dormitory':
        return 4;
      default:
        return 2;
    }
  }

  // ── fromMap: parse from Firestore map ─────────────────────────────────────
  factory RoomModel.fromMap(Map<String, dynamic> map, [String? fallbackId]) {
    final cap = (map['capacity'] is num)
        ? (map['capacity'] as num).toInt()
        : defaultCapacityForType(map['type']?.toString() ?? 'Single');

    final students = List<String>.from(map['assignedStudents'] ?? []);
    final studentNames = List<String>.from(map['assignedStudentNames'] ?? []);

    return RoomModel(
      id: map['id']?.toString() ?? fallbackId ?? '',
      roomNumber: map['roomNumber']?.toString() ?? 'Room 101',
      type: map['type']?.toString() ?? 'Single',
      capacity: cap,
      assignedStudents: students,
      assignedStudentNames: studentNames,
    );
  }

  // ── toMap: convert to map for Firestore storage ───────────────────────────
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'roomNumber': roomNumber,
      'type': type,
      'capacity': capacity,
      'vacancies': vacancies,
      'assignedStudents': assignedStudents,
      'assignedStudentNames': assignedStudentNames,
    };
  }

  // ── copyWith: returns a copy with updated fields ──────────────────────────
  RoomModel copyWith({
    String? id,
    String? roomNumber,
    String? type,
    int? capacity,
    int? vacancies,
    List<String>? assignedStudents,
    List<String>? assignedStudentNames,
  }) {
    return RoomModel(
      id: id ?? this.id,
      roomNumber: roomNumber ?? this.roomNumber,
      type: type ?? this.type,
      capacity: capacity ?? this.capacity,
      vacancies: vacancies ?? this.vacancies,
      assignedStudents: assignedStudents ?? this.assignedStudents,
      assignedStudentNames: assignedStudentNames ?? this.assignedStudentNames,
    );
  }
}
