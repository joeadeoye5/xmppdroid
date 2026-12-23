import 'package:flutter/material.dart';
import 'package:xmppdroid/models/group.dart';

class GroupProvider extends ChangeNotifier {
  List<XmppGroup> groupList = [];

  void addGroup(XmppGroup chat) {
    _moveToTop(chat);
    doNotifyListeners();
  }

  void removeChat(XmppGroup chat) {
    for (final c in groupList) {
      if (c.jid == chat.jid) {
        groupList.remove(c);
        break;
      }
    }
    doNotifyListeners();
  }

  void doNotifyListeners() {
    notifyListeners();
  }

  void _moveToTop(XmppGroup chat) {
    XmppGroup? found;
    for (final c in groupList) {
      if (c.jid == chat.jid) {
        found = c;
        break;
      }
    }

    if (found != null) {
      groupList.remove(found);
      groupList.insert(0, chat);
    } else {
      groupList.add(chat);
    }
  }
}
