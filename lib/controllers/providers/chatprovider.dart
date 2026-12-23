import 'package:flutter/material.dart';
import 'package:xmppdroid/models/chatlist.dart';

class ChatProvider extends ChangeNotifier {
  List<ChatList> chatList = [];

  void addChat(ChatList chat) {
    _moveToTop(chat);
    doNotifyListeners();
  }

  void removeChat(ChatList chat) {
    for (final c in chatList) {
      if (c.contact.jid == chat.contact.jid) {
        chatList.remove(c);
        break;
      }
    }
    doNotifyListeners();
  }

  void doNotifyListeners() {
    notifyListeners();
  }

  void _moveToTop(ChatList chat) {
    ChatList? found;
    for (final c in chatList) {
      if (c.contact.jid == chat.contact.jid) {
        found = c;
        break;
      }
    }

    if (found != null) {
      chatList.remove(found);
      chatList.insert(0, chat);
    } else {
      chatList.add(chat);
    }
  }
}
