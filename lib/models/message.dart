enum MessageStatus { sent, delivered, read }

class Message {
  final String id;
  final String jid; //fromJid
  //String? mucUser;  //needed only to check isMe value
  String? nickname;
  String text;
  final String stanzaId;
  final bool isMe;
  final DateTime time;
  MessageStatus status;
  final Message? replyTo;
  bool isDeleted;
  bool isEdited;
  //bool insertFlag;

  Message({
    required this.id,
    required this.text,
    required this.isMe,
    required this.time,
    required this.jid,
    required this.stanzaId,
    this.status = MessageStatus.sent,
    this.replyTo,
    //this.mucUser,
    this.nickname,
    this.isDeleted = false,
    this.isEdited = false,
    //this.insertFlag = false,
  });
}
