import 'package:cloud_firestore/cloud_firestore.dart';

/// Modèle de notification pour le système
class NotificationModel {
  final int id;
  final String title;
  final String body;
  final String type; // 'stock', 'user', 'product', 'vente', 'transfert', etc.
  final Map<String, dynamic> data;
  final DateTime timestamp;
  final bool isRead;
  final String storeId; // ID du magasin concerné
  final String storeName; // Nom du magasin concerné
  final String? userId; // ID de l'utilisateur concerné (si applicable)
  final String? userName; // Nom de l'utilisateur concerné (si applicable)

  NotificationModel({
    required this.id,
    required this.title,
    required this.body,
    required this.type,
    required this.data,
    required this.timestamp,
    required this.storeId,
    required this.storeName,
    this.userId,
    this.userName,
    this.isRead = false,
  });

  factory NotificationModel.fromJson(Map<String, dynamic> json) {
    return NotificationModel(
      id: json['id'],
      title: json['title'],
      body: json['body'],
      type: json['type'],
      data: json['data'] is Map ? Map<String, dynamic>.from(json['data']) : {},
      timestamp: json['timestamp'] is String
          ? DateTime.parse(json['timestamp'])
          : (json['timestamp'] is Timestamp
              ? json['timestamp'].toDate()
              : DateTime.now()),
      storeId: json['storeId'] ?? '',
      storeName: json['storeName'] ?? '',
      userId: json['userId'],
      userName: json['userName'],
      isRead: json['isRead'] ?? false,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'body': body,
      'type': type,
      'data': data,
      'timestamp': timestamp.toIso8601String(),
      'storeId': storeId,
      'storeName': storeName,
      'userId': userId,
      'userName': userName,
      'isRead': isRead,
    };
  }

  Map<String, dynamic> toFirestore() {
    return {
      'id': id,
      'title': title,
      'body': body,
      'type': type,
      'data': data,
      'timestamp': Timestamp.fromDate(timestamp),
      'storeId': storeId,
      'storeName': storeName,
      'userId': userId,
      'userName': userName,
      'isRead': isRead,
    };
  }

  NotificationModel copyWith({
    int? id,
    String? title,
    String? body,
    String? type,
    Map<String, dynamic>? data,
    DateTime? timestamp,
    String? storeId,
    String? storeName,
    String? userId,
    String? userName,
    bool? isRead,
  }) {
    return NotificationModel(
      id: id ?? this.id,
      title: title ?? this.title,
      body: body ?? this.body,
      type: type ?? this.type,
      data: data ?? this.data,
      timestamp: timestamp ?? this.timestamp,
      storeId: storeId ?? this.storeId,
      storeName: storeName ?? this.storeName,
      userId: userId ?? this.userId,
      userName: userName ?? this.userName,
      isRead: isRead ?? this.isRead,
    );
  }
}
