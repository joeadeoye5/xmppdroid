import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:xmppdroid/models/xmppaccount.dart';
import 'package:xmppdroid/models/xmppcontact.dart';

class SecureStorage {
  static final SecureStorage instance = SecureStorage._();

  SecureStorage._();

  final storage = FlutterSecureStorage();

  Future<void> saveUserAccount(XmppAccount act) async {
    final XmppAccount? account = await getUserAccount(act.jid);
    if (account != null) return; //already saved

    List<XmppAccount> accounts = await getUserAccounts();
    accounts.add(act);

    List<Map<String, dynamic>> data = [];
    for (XmppAccount act in accounts) {
      Map<String, dynamic> d = {
        'jid': act.jid,
        'password': act.password,
        'mode': act.mode.index,
        'status': act.status,
      };

      data.add(d);
    }
    String jsonString = jsonEncode(data);
    await storage.write(key: 'user_accounts', value: jsonString);
  }

  Future<List<XmppAccount>> getUserAccounts() async {
    String? jsonString = await storage.read(key: 'user_accounts');
    if (jsonString == null) {
      await storage.write(key: 'user_accounts', value: '[]');
      return Future.value([]);
    }
    List<XmppAccount> accounts = [];
    List<dynamic> obj = jsonDecode(jsonString);
    for (dynamic o in obj) {
      accounts.add(
        XmppAccount(
          jid: o['jid'],
          password: o['password'],
          status: o['status'],
          mode: PresenceMode.values[o['mode']],
        ),
      );
    }
    return accounts;
  }

  Future<XmppAccount?> getUserAccount(String jid) async {
    List<XmppAccount> obj = await getUserAccounts();
    for (XmppAccount o in obj) {
      if (o.jid == jid) {
        return o;
      }
    }
    return null;
  }
}
