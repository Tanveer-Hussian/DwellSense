import 'package:cloud_firestore/cloud_firestore.dart';

/// Chat room between a hostel owner and a student.
/// Collection: ow_st_chats / roomId = '{ownerId}_{studentId}'
class OwnerStudentChatRoomModel {
  final String id;
  final String ownerId;
  final String ownerName;
  final String studentId;
  final String studentName;
  final String hostelId;
  final String hostelName;
  final String lastMessage;
  final DateTime lastMessageTime;
  final String lastMessageSenderId;
  final int unreadByStudent;
  final int unreadByOwner;

  OwnerStudentChatRoomModel({
    required this.id,
    required this.ownerId,
    required this.ownerName,
    required this.studentId,
    required this.studentName,
    required this.hostelId,
    required this.hostelName,
    required this.lastMessage,
    required this.lastMessageTime,
    required this.lastMessageSenderId,
    this.unreadByStudent = 0,
    this.unreadByOwner = 0,
  });

  static DateTime _parseDateTime(dynamic value) {
    if (value == null) return DateTime.now();
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    if (value is String) return DateTime.tryParse(value) ?? DateTime.now();
    if (value is int) return DateTime.fromMillisecondsSinceEpoch(value);
    return DateTime.now();
  }

  factory OwnerStudentChatRoomModel.fromMap(
      Map<String, dynamic> map, String id) {
    return OwnerStudentChatRoomModel(
      id: id,
      ownerId: map['ownerId']?.toString() ?? '',
      ownerName: map['ownerName']?.toString() ?? '',
      studentId: map['studentId']?.toString() ?? '',
      studentName: map['studentName']?.toString() ?? '',
      hostelId: map['hostelId']?.toString() ?? '',
      hostelName: map['hostelName']?.toString() ?? '',
      lastMessage: map['lastMessage']?.toString() ?? '',
      lastMessageTime: _parseDateTime(map['lastMessageTime']),
      lastMessageSenderId: map['lastMessageSenderId']?.toString() ?? '',
      unreadByStudent:
          map['unreadByStudent'] is int ? map['unreadByStudent'] : 0,
      unreadByOwner: map['unreadByOwner'] is int ? map['unreadByOwner'] : 0,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'ownerId': ownerId,
      'ownerName': ownerName,
      'studentId': studentId,
      'studentName': studentName,
      'hostelId': hostelId,
      'hostelName': hostelName,
      'lastMessage': lastMessage,
      'lastMessageTime': lastMessageTime,
      'lastMessageSenderId': lastMessageSenderId,
      'unreadByStudent': unreadByStudent,
      'unreadByOwner': unreadByOwner,
    };
  }
}
