import 'dart:typed_data';

import 'package:xmppdroid/xmppbridge.dart';

import '../globals.dart';

enum PresenceMode {
  available,
  away,
  dnd,
  unavailable,
  xa,
} //available = online, away = idle, dnd = do not disturb, unavailable= offline, xa = Extended Away

class XmppContact {
  final String jid;
  final String name;
  PresenceMode mode; // online, offline, away
  String? status;
  Uint8List? avatarBytes;

  XmppContact({
    required this.jid,
    required this.name,
    required this.mode,
    this.status,
    //this.avatarBytes,
  }) {
    loadAvatar();
  }

  void loadAvatar() async {
    while (!xmppLoggedIn) {
      await Future.delayed(Duration(seconds: 1));
    }
    avatarBytes = await XmppBridge.getAvatar(jid);
  }
}
