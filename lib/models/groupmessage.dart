import 'package:xmppdroid/models/message.dart';

class GroupMessage {
  final String messageId;
  String msg;
  final String from;
  final String chatId;
  final String nickname;
  //final String jid;
  final DateTime timestamp;
  final bool isMe;
  final MessageStatus status;
  final GroupMessage? replyTo;
  bool isEdited;

  GroupMessage({
    required this.messageId,
    required this.msg,
    required this.from,
    required this.chatId,
    required this.replyTo,
    required this.timestamp,
    required this.nickname,
    //required this.jid,
    required this.isMe,
    this.status = MessageStatus.sent,
    this.isEdited = false,
  });
}
