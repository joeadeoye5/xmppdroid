import 'package:flutter/material.dart';
import 'package:xmppdroid/models/message.dart';

class MessageStore extends ChangeNotifier {
  List<Message> messages = [];

  void addMessage(Message msg) {
    messages.add(msg);
    notifyListeners();
  }

  void updateMessageStatus(String messageId, MessageStatus newStatus) {
    messages = messages.map((m) {
      if (m.id == messageId) {
        m.status = newStatus;
      }
      return m;
    }).toList();
    notifyListeners();
  }

  void markMessageAsDeleted(String chatId) {
    messages = messages.map((m) {
      if (m.id == chatId) {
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

  void removeMessage(Message msg) {
    messages.removeWhere((m) => m.id == msg.id);
    notifyListeners();
  }

  void doNotifyListeners() {
    notifyListeners();
  }
}
