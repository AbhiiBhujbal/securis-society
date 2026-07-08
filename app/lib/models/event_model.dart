class EventModel {
  final int id;
  final int? societyId;
  final String title;
  final String? description;
  final String? eventType;
  final String? venue;
  final String? startDatetime;
  final String? endDatetime;
  final String? image;
  final int? maxParticipants;
  final bool isRsvpRequired;
  final int? createdBy;
  final String status;
  final int goingCount;
  final int maybeCount;
  final String? myRsvpStatus;

  EventModel({
    required this.id,
    this.societyId,
    required this.title,
    this.description,
    this.eventType,
    this.venue,
    this.startDatetime,
    this.endDatetime,
    this.image,
    this.maxParticipants,
    this.isRsvpRequired = false,
    this.createdBy,
    this.status = 'upcoming',
    this.goingCount = 0,
    this.maybeCount = 0,
    this.myRsvpStatus,
  });

  factory EventModel.fromJson(Map<String, dynamic> json) {
    return EventModel(
      id: json['id'] ?? 0,
      societyId: json['society_id'],
      title: json['title'] ?? '',
      description: json['description'],
      eventType: json['event_type'],
      venue: json['venue'],
      startDatetime: json['start_datetime'],
      endDatetime: json['end_datetime'],
      image: json['image'],
      maxParticipants: json['max_participants'],
      isRsvpRequired:
          json['is_rsvp_required'] == true || json['is_rsvp_required'] == 1,
      createdBy: json['created_by'] is Map
          ? json['created_by']['id']
          : json['created_by'],
      status: json['status'] ?? 'upcoming',
      goingCount: json['rsvp_going_count'] ?? 0,
      maybeCount: json['maybe_count'] ?? 0,
      myRsvpStatus: json['my_rsvp_status'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'society_id': societyId,
      'title': title,
      'description': description,
      'event_type': eventType,
      'venue': venue,
      'start_datetime': startDatetime,
      'end_datetime': endDatetime,
      'image': image,
      'max_participants': maxParticipants,
      'is_rsvp_required': isRsvpRequired,
      'created_by': createdBy,
      'status': status,
      'going_count': goingCount,
      'maybe_count': maybeCount,
      'my_rsvp_status': myRsvpStatus,
    };
  }
}

class EventAttendee {
  final int? id;
  final String? name;
  final String? flatNumber;
  final String? status;

  EventAttendee({this.id, this.name, this.flatNumber, this.status});

  factory EventAttendee.fromJson(Map<String, dynamic> json) {
    return EventAttendee(
      id: json['id'],
      name: json['name'] ?? json['user_name'],
      flatNumber: json['flat_number'],
      status: json['status'],
    );
  }
}

class EventRsvpModel {
  final int id;
  final int eventId;
  final int? userId;
  final int guests;
  final String status;
  final String? userName;
  final String? userAvatar;

  EventRsvpModel({
    required this.id,
    required this.eventId,
    this.userId,
    this.guests = 0,
    this.status = 'going',
    this.userName,
    this.userAvatar,
  });

  factory EventRsvpModel.fromJson(Map<String, dynamic> json) {
    return EventRsvpModel(
      id: json['id'] ?? 0,
      eventId: json['event_id'] ?? 0,
      userId: json['user_id'],
      guests: json['guests'] ?? 0,
      status: json['status'] ?? 'going',
      userName: json['user_name'],
      userAvatar: json['user_avatar'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'event_id': eventId,
      'user_id': userId,
      'guests': guests,
      'status': status,
      'user_name': userName,
      'user_avatar': userAvatar,
    };
  }
}
