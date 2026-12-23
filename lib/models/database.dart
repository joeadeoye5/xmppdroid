import 'package:xmppdroid/models/message.dart';

class DBMessage {
  final String id;
  final String text;
  final bool isMe;
  final DateTime time;
  final MessageStatus status;
  final Message? replyTo;

  DBMessage({
    required this.id,
    required this.text,
    required this.isMe,
    required this.time,
    this.status = MessageStatus.sent,
    this.replyTo,
  });

  factory DBMessage.fromMap(Map<String, dynamic> map) {
    return DBMessage(
      id: map['id'],
      text: map['text'],
      isMe: map['is_me'] == 1,
      time: DateTime.fromMillisecondsSinceEpoch(map['timestamp']),
      status: MessageStatus.values[map['status']],
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'text': text,
      'is_me': isMe ? 1 : 0,
      'timestamp': time.millisecondsSinceEpoch,
    };
  }
}
