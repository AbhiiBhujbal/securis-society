class PollModel {
  final int id;
  final String question;
  final List<PollOptionModel> options;
  final int totalVotes;
  final bool hasVoted;
  final bool isExpired;          // ✅ MUST be parsed
  final int? userVotedOption;
  final String? endDate;
  final Map<String, dynamic>? createdBy;

  PollModel({
    required this.id,
    required this.question,
    required this.options,
    required this.totalVotes,
    this.hasVoted = false,
    this.isExpired = false,
    this.userVotedOption,
    this.endDate,
    this.createdBy,
  });

  factory PollModel.fromJson(Map<String, dynamic> json) {
    final optionsList = (json['options'] as List? ?? [])
        .map((o) => PollOptionModel.fromJson(o))
        .toList();

    return PollModel(
      id: json['id'] as int? ?? 0,
      question: json['question']?.toString() ?? '',
      options: optionsList,
      totalVotes: json['total_votes'] as int? ?? 0,
      hasVoted: json['has_voted'] == true,
      isExpired: json['is_expired'] == true,   // ✅ CRITICAL LINE
      userVotedOption: json['user_voted_option'] as int?,
      endDate: json['end_date']?.toString(),
      createdBy: json['created_by'] as Map<String, dynamic>?,
    );
  }
}

class PollOptionModel {
  final int index;
  final String text;
  final int votes;

  PollOptionModel({required this.index, required this.text, this.votes = 0});

  factory PollOptionModel.fromJson(Map<String, dynamic> json) {
    return PollOptionModel(
      index: json['index'] as int? ?? 0,
      text: json['text']?.toString() ?? '',
      votes: json['votes'] as int? ?? 0,
    );
  }
}