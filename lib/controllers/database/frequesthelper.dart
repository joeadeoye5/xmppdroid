import 'package:sqflite/sqflite.dart';
import 'package:xmppdroid/controllers/database/dbhelper.dart';
import 'package:xmppdroid/models/xmppaccount.dart';

class FriendRequestsHelper {
  final DatabaseHelper instance;
  FriendRequestsHelper(this.instance);

  Future<void> removeFriendRequest(XmppAccount account, String jid) async {
    final db = await instance.database;
    await db.delete(
      "requests",
      where: 'account = ? AND jid = ?',
      whereArgs: [account.jid, jid],
    );
  }

  Future<void> saveFriendRequest(XmppAccount account, String jid) async {
    final db = await instance.database;
    List<Map<String, dynamic>> result = await db.query(
      "requests",
      where: 'account = ? AND jid = ?',
      whereArgs: [account.jid, jid],
    );
    if (result.isEmpty) {
      Map<String, dynamic> request = {'account': account.jid, 'jid': jid};

      await db.insert(
        'requests',
        request,
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    }
  }

  Future<List<String>> loadFriendRequests(XmppAccount account) async {
    final db = await instance.database;
    List<Map<String, dynamic>> result = await db.query(
      "requests",
      where: 'account = ?',
      whereArgs: [account.jid],
      orderBy: 'id ASC',
    );
    List<String> ret = result.map((m) {
      return m['jid'].toString();
    }).toList();
    return Future.value(ret);
  }
}
