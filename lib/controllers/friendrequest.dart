import 'package:xmppdroid/controllers/database/dbhelper.dart';
import 'package:xmppdroid/globals.dart';
import 'package:xmppdroid/models/xmppaccount.dart';

class Friendrequest {
  final DatabaseHelper dbHelper = DatabaseHelper.instance;

  Future<List<String>> loadLocalRequests() async {
    return dbHelper.loadFriendRequests(currentAccountLoader!.account);
  }

  Future<void> removeRequest(String jid, XmppAccount account) async {
    return dbHelper.removeFriendRequest(account, jid);
  }
}
