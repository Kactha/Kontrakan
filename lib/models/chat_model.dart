import 'auth_session.dart';

class ChatMessageModel {
  final String id;
  final String senderId;
  final String senderName;
  final UserRole senderRole;
  final String text;
  final DateTime timestamp;
  final bool isRead;

  const ChatMessageModel({
    required this.id,
    required this.senderId,
    required this.senderName,
    required this.senderRole,
    required this.text,
    required this.timestamp,
    this.isRead = false,
  });

  ChatMessageModel copyWith({bool? isRead}) => ChatMessageModel(
        id: id,
        senderId: senderId,
        senderName: senderName,
        senderRole: senderRole,
        text: text,
        timestamp: timestamp,
        isRead: isRead ?? this.isRead,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'senderId': senderId,
        'senderName': senderName,
        'senderRole': senderRole.name,
        'text': text,
        'timestamp': timestamp.toIso8601String(),
        'isRead': isRead,
      };

  factory ChatMessageModel.fromJson(Map<String, dynamic> json) =>
      ChatMessageModel(
        id: json['id'] as String,
        senderId: json['senderId'] as String,
        senderName: json['senderName'] as String,
        senderRole: (json['senderRole'] as String) == 'owner'
            ? UserRole.owner
            : UserRole.buyer,
        text: json['text'] as String,
        timestamp: DateTime.parse(json['timestamp'] as String),
        isRead: (json['isRead'] as bool?) ?? false,
      );

  factory ChatMessageModel.fromSupabaseJson(Map<String, dynamic> json) =>
      ChatMessageModel(
        id: json['id'].toString(),
        senderId: json['sender_id'].toString(),
        senderName: json['sender_name'].toString(),
        senderRole: json['sender_role'].toString() == 'owner'
            ? UserRole.owner
            : UserRole.buyer,
        text: json['message'].toString(),
        timestamp: DateTime.tryParse(json['created_at'].toString()) ?? DateTime.now(),
        isRead: (json['is_read'] as bool?) ?? false,
      );
}

class ChatConversationModel {
  final String id;
  final String kontrakanId;
  final String kontrakanTitle;
  final String buyerId;
  final String buyerName;
  final String buyerPhone;
  final String ownerId;
  final String ownerName;
  final String ownerPhone;
  final List<ChatMessageModel> messages;

  ChatConversationModel({
    required this.id,
    required this.kontrakanId,
    required this.kontrakanTitle,
    required this.buyerId,
    required this.buyerName,
    required this.buyerPhone,
    required this.ownerId,
    required this.ownerName,
    required this.ownerPhone,
    required this.messages,
  });

  ChatMessageModel? get lastMessage => messages.isNotEmpty ? messages.last : null;

  int unreadCountFor(UserRole role) =>
      messages.where((m) => m.senderRole != role && !m.isRead).length;

  Map<String, dynamic> toJson() => {
        'id': id,
        'kontrakanId': kontrakanId,
        'kontrakanTitle': kontrakanTitle,
        'buyerId': buyerId,
        'buyerName': buyerName,
        'buyerPhone': buyerPhone,
        'ownerId': ownerId,
        'ownerName': ownerName,
        'ownerPhone': ownerPhone,
        'messages': messages.map((m) => m.toJson()).toList(),
      };

  factory ChatConversationModel.fromJson(Map<String, dynamic> json) =>
      ChatConversationModel(
        id: json['id'] as String,
        kontrakanId: json['kontrakanId'] as String,
        kontrakanTitle: json['kontrakanTitle'] as String,
        buyerId: json['buyerId'] as String,
        buyerName: json['buyerName'] as String,
        buyerPhone: json['buyerPhone'] as String,
        ownerId: json['ownerId'] as String,
        ownerName: json['ownerName'] as String,
        ownerPhone: json['ownerPhone'] as String,
        messages: (json['messages'] as List)
            .map((e) => ChatMessageModel.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
}
