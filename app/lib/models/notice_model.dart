class NoticeModel {
  final int id;
  final String title;
  final String? content;
  final String? type;
  final String? postedByName;
  final String? createdAt;
  final String? expiresAt;

  NoticeModel({
    required this.id,
    required this.title,
    this.content,
    this.type,
    this.postedByName,
    this.createdAt,
    this.expiresAt,
  });

  factory NoticeModel.fromJson(Map<String, dynamic> json) {
    return NoticeModel(
      id: json['id'] ?? 0,
      title: json['title'] ?? '',
      content: json['content'],
      type: json['type'],
      postedByName: json['posted_by_name'],
      createdAt: json['created_at'],
      expiresAt: json['expires_at'],
    );
  }

  bool get isExpired {
    if (expiresAt == null) return false;
    try {
      return DateTime.parse(expiresAt!).isBefore(DateTime.now());
    } catch (_) {
      return false;
    }
  }
}

class PollModel {
  final int id;
  final String question;
  final List<PollOptionModel> options;
  final int totalVotes;
  final int? userVotedOption;
  final String? createdAt;
  final String? expiresAt;

  PollModel({
    required this.id,
    required this.question,
    required this.options,
    this.totalVotes = 0,
    this.userVotedOption,
    this.createdAt,
    this.expiresAt,
  });

  factory PollModel.fromJson(Map<String, dynamic> json) {
    List<PollOptionModel> options = [];
    if (json['options'] != null && json['options'] is List) {
      options = (json['options'] as List)
          .map((e) => PollOptionModel.fromJson(Map<String, dynamic>.from(e)))
          .toList();
    }

    return PollModel(
      id: json['id'] ?? 0,
      question: json['question'] ?? '',
      options: options,
      totalVotes: json['total_votes'] ?? 0,
      userVotedOption: json['user_voted_option'],
      createdAt: json['created_at'],
      expiresAt: json['expires_at'],
    );
  }

  bool get hasVoted => userVotedOption != null;

  bool get isExpired {
    if (expiresAt == null) return false;
    try {
      return DateTime.parse(expiresAt!).isBefore(DateTime.now());
    } catch (_) {
      return false;
    }
  }
}

class PollOptionModel {
  final int index;
  final String text;
  final int votes;

  PollOptionModel({
    required this.index,
    required this.text,
    this.votes = 0,
  });

  factory PollOptionModel.fromJson(Map<String, dynamic> json) {
    return PollOptionModel(
      index: json['index'] ?? 0,
      text: json['text'] ?? '',
      votes: json['votes'] ?? 0,
    );
  }
}
