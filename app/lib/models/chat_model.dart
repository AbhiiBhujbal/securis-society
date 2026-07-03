class ChatGroupModel {
  final int id;
  final int? societyId;
  final String name;
  final String? type;
  final int? towerId;
  final String? icon;
  final int? createdBy;
  final bool isActive;
  final int memberCount;
  final String? lastMessage;
  final String? lastMessageAt;
  final int unreadCount;
  final bool isMuted;

  ChatGroupModel({
    required this.id,
    this.societyId,
    required this.name,
    this.type,
    this.towerId,
    this.icon,
    this.createdBy,
    this.isActive = true,
    this.memberCount = 0,
    this.lastMessage,
    this.lastMessageAt,
    this.unreadCount = 0,
    this.isMuted = false,
  });

  factory ChatGroupModel.fromJson(Map<String, dynamic> json) {
    return ChatGroupModel(
      id: json['id'] ?? 0,
      societyId: json['society_id'],
      name: json['name'] ?? '',
      type: json['type'],
      towerId: json['tower_id'],
      icon: json['icon'],
      createdBy: json['created_by'],
      isActive: json['is_active'] == true || json['is_active'] == 1,
      memberCount: json['member_count'] ?? 0,
      lastMessage: json['last_message'],
      lastMessageAt: json['last_message_at'],
      unreadCount: json['unread_count'] ?? 0,
      isMuted: json['is_muted'] == true || json['is_muted'] == 1,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'society_id': societyId,
      'name': name,
      'type': type,
      'tower_id': towerId,
      'icon': icon,
      'created_by': createdBy,
      'is_active': isActive,
      'member_count': memberCount,
      'last_message': lastMessage,
      'last_message_at': lastMessageAt,
      'unread_count': unreadCount,
      'is_muted': isMuted,
    };
  }
}

class ChatMessageModel {
  final int id;
  final int groupId;
  final int senderId;
  final String messageType;
  final String? content;
  final String? filePath;
  final int? replyTo;
  final bool isDeleted;
  final String? createdAt;
  final String? senderName;
  final String? senderAvatar;
  final String? replyToMessage;

  ChatMessageModel({
    required this.id,
    required this.groupId,
    required this.senderId,
    this.messageType = 'text',
    this.content,
    this.filePath,
    this.replyTo,
    this.isDeleted = false,
    this.createdAt,
    this.senderName,
    this.senderAvatar,
    this.replyToMessage,
  });

  factory ChatMessageModel.fromJson(Map<String, dynamic> json) {
    // sender can be a nested object {id, name, avatar} or flat fields
    final sender = json['sender'];
    String? senderName;
    String? senderAvatar;
    int senderId = json['sender_id'] ?? 0;

    if (sender is Map) {
      senderId = sender['id'] ?? senderId;
      senderName = sender['name']?.toString();
      senderAvatar = sender['avatar']?.toString();
    } else {
      senderName = json['sender_name']?.toString();
      senderAvatar = json['sender_avatar']?.toString();
    }

    return ChatMessageModel(
      id: json['id'] ?? 0,
      groupId: json['group_id'] ?? 0,
      senderId: senderId,
      messageType: json['message_type'] ?? 'text',
      content: json['content'],
      filePath: json['file_path'],
      replyTo: json['reply_to'],
      isDeleted: json['is_deleted'] == true || json['is_deleted'] == 1,
      createdAt: json['created_at'],
      senderName: senderName,
      senderAvatar: senderAvatar,
      replyToMessage: json['reply_to_message'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'group_id': groupId,
      'sender_id': senderId,
      'message_type': messageType,
      'content': content,
      'file_path': filePath,
      'reply_to': replyTo,
      'is_deleted': isDeleted,
      'created_at': createdAt,
      'sender_name': senderName,
      'sender_avatar': senderAvatar,
      'reply_to_message': replyToMessage,
    };
  }
}

class ChatMemberModel {
  final int id;
  final int groupId;
  final int userId;
  final String? role;
  final bool isMuted;
  final String? joinedAt;
  final String? userName;
  final String? userAvatar;

  ChatMemberModel({
    required this.id,
    required this.groupId,
    required this.userId,
    this.role,
    this.isMuted = false,
    this.joinedAt,
    this.userName,
    this.userAvatar,
  });

  factory ChatMemberModel.fromJson(Map<String, dynamic> json) {
    return ChatMemberModel(
      id: json['id'] ?? 0,
      groupId: json['group_id'] ?? 0,
      userId: json['user_id'] ?? 0,
      role: json['role'],
      isMuted: json['is_muted'] == true || json['is_muted'] == 1,
      joinedAt: json['joined_at'],
      userName: json['user_name'],
      userAvatar: json['user_avatar'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'group_id': groupId,
      'user_id': userId,
      'role': role,
      'is_muted': isMuted,
      'joined_at': joinedAt,
      'user_name': userName,
      'user_avatar': userAvatar,
    };
  }
}
