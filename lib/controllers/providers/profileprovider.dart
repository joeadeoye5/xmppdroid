import 'package:flutter/material.dart';
import 'package:xmppdroid/models/profile.dart';

class ProfileProvider extends ChangeNotifier {
  Profile? profile;

  void addProfile(Profile p) {
    profile = p;
    notifyListeners();
  }

  void doNotifyListeners() {
    notifyListeners();
  }
}
