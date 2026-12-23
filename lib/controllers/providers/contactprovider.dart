import 'package:flutter/material.dart';
import 'package:xmppdroid/models/xmppcontact.dart';

class ContactProvider extends ChangeNotifier {
  List<XmppContact> contacts = [];

  void add(XmppContact contact) {
    contacts.add(contact);
    //notifyListeners();
  }

  void remove(XmppContact contact) {
    contacts.remove(contact);
    //notifyListeners();
  }

  void doNotifyListeners() {
    notifyListeners();
  }
}
