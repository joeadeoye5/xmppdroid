import 'package:flutter/material.dart';

class FriendRequestProvider extends ChangeNotifier {
  List<String> requests = [];

  //List<String> get requests => _requests;

  void addRequest(String jid) {
    if (!requests.contains(jid)) {
      requests.add(jid);
      notifyListeners();
    }
  }

  void removeRequest(String jid) {
    requests.remove(jid);
    notifyListeners();
  }
}
