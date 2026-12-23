import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:xmppdroid/models/xmppaccount.dart';
import 'package:xmppdroid/models/xmppcontact.dart';

class LocalStorage {
  static final LocalStorage instance = LocalStorage._();

  LocalStorage._();

  Future<SharedPreferences> get _prefs async =>
      await SharedPreferences.getInstance();

  Future<void> saveUserAccount(XmppAccount act) async {
    final XmppAccount? account = await getUserAccount(act.jid);
    if (account != null) return;
    final prefs = await _prefs;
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
    await prefs.setString('user_accounts', jsonString);
  }

  Future<List<XmppAccount>> getUserAccounts() async {
    final prefs = await _prefs;
    String? jsonString = prefs.getString('user_accounts');
    if (jsonString == null) {
      await prefs.setString('user_accounts', '[]');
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
        return Future.value(o);
      }
    }
    return Future.value(null);
  }
}
