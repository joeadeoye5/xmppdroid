import 'package:xmppdroid/models/xmppcontact.dart';

class XmppAccount {
  final String jid;
  final String password;
  String status;
  PresenceMode mode;

  XmppAccount({
    required this.jid,
    required this.password,
    required this.status,
    required this.mode,
  });
}
