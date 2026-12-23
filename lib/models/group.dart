import 'dart:typed_data';

import 'package:xmppdroid/xmppbridge.dart';

import '../globals.dart';

class XmppGroup {
  final String jid;
  final String name;
  final bool autoJoin;
  Uint8List? avatarBytes;
  String? stanzaId;
  String? message;
  //String? chatId;
  int timestamp;
  int unread;

  XmppGroup({
    required this.jid,
    required this.name,
    required this.autoJoin,
    required this.timestamp,
    required this.unread,
  }) {
    loadAvatar();
  }

  Future<void> loadAvatar() async {
    while (!xmppLoggedIn) {
      await Future.delayed(Duration(seconds: 1));
    }

    avatarBytes = await XmppBridge.getAvatar(jid);
    currentAccountLoader!.gProvider.doNotifyListeners();
    print("loaded avatar for $jid");
  }
}
