import 'package:flutter/material.dart';
import 'package:xmppdroid/models/groupmessage.dart';

class MessageProvider extends ChangeNotifier {
  List<GroupMessage> messages = [];

  void addMessage(GroupMessage msg) {
    messages.add(msg);
    notifyListeners();
  }

  /*
  void updateMessageStatus(String messageId, MessageStatus newStatus) {
    messages = messages.map((m) {
      if (m.id == messageId) {
        return Message(
          id: m.id,
          text: m.text,
          isMe: m.isMe,
          time: m.time,
          status: newStatus,
          replyTo: m.replyTo,
        );
      }
      return m;
    }).toList();
    notifyListeners();
  }
  

  void markMessageAsDeleted(GroupMessage msg) {
    messages = messages.map((m) {
      if (m.id == msg.id) {
        m.text = "This message was deleted";
        m.isDeleted = true;
        return m;
        /*
        return Message(
          id: m.id,
          text: "This message was deleted",
          isMe: m.isMe,
          time: m.time,
          status: m.status,
          replyTo: m.replyTo,
        );
        */
      }
      return m;
    }).toList();
    notifyListeners();
  }
*/
  void removeMessage(GroupMessage msg) {
    messages.removeWhere((m) => m.chatId == msg.chatId);
    notifyListeners();
  }

  void doNotifyListeners() {
    notifyListeners();
  }
}
