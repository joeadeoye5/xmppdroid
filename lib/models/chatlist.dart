import 'package:xmppdroid/models/xmppcontact.dart';

class ChatList {
  XmppContact contact;
  final String message;
  bool isDeleted;
  int unread;
  final int timestamp;

  ChatList({
    required this.contact,
    required this.message,
    required this.unread,
    required this.timestamp,
    this.isDeleted = false,
  });
}
