import 'package:sqflite/sqflite.dart';
import 'package:xmppdroid/controllers/database/dbhelper.dart';
import 'package:xmppdroid/models/chatlist.dart';
import 'package:xmppdroid/models/message.dart';
import 'package:xmppdroid/models/xmppcontact.dart';

import '../../globals.dart';

class ChatsHelper {
  final DatabaseHelper instance;
  ChatsHelper(this.instance);

  Future<List<ChatList>> loadChats() async {
    final db = await instance.database;
    List<Map<String, dynamic>> result = await db.query(
      "chats",
      where: 'account = ?',
      whereArgs: [currentAccountLoader!.account.jid],
      orderBy: 'timestamp DESC',
    );

    List<ChatList> ret = [];
    for (final m in result) {
      ret.add(
        ChatList(
          contact: XmppContact(
            jid: m['jid'],
            name: m['name'],
            mode: PresenceMode.available,
          ),
          message: m['last_message'],
          timestamp: m['timestamp'],
          unread: await getUnread(m['jid']),
          isDeleted: m['is_deleted'] == 0 ? false : true,
        ),
      );
    }

    return Future.value(ret);
  }

  Future<bool> chatExists(Database db, Message msg, String jid) async {
    List<Map<String, dynamic>> result = await db.query(
      "chats",
      where: 'account = ? AND jid = ?',
      whereArgs: [currentAccountLoader!.account.jid, jid],
      orderBy: 'id ASC',
    );
    if (result.isEmpty) {
      return Future.value(false);
    }
    return Future.value(true);
  }

  Future<void> insertChat(Message msg, XmppContact contact) async {
    if (instance.insertingChat == false) {
      instance.insertingChat = true;

      final db = await instance.database;
      Map<String, dynamic> chat = {
        'account': currentAccountLoader!.account.jid,
        'jid': contact.jid,
        'name': contact.name,
        'last_message': msg.text,
        'timestamp': msg.time.millisecondsSinceEpoch,
        'chat_id': msg.id,
      };
      final exists = await chatExists(db, msg, contact.jid);
      if (exists) {
        chat = {
          'name': contact.name,
          'last_message': msg.text,
          'timestamp': msg.time.millisecondsSinceEpoch,
          'chat_id': msg.id,
        };
        await db.update(
          'chats',
          chat,
          where: "account = ? AND jid = ?",
          whereArgs: [currentAccountLoader!.account.jid, contact.jid],
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      } else {
        await db.insert(
          'chats',
          chat,
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
      if (currentChatScreenContact != null) {
        if (currentChatScreenContact != contact.jid) {
          await updateUnread(contact);
        }
      } else {
        await updateUnread(contact);
      }
      instance.insertingChat = false;
    } else {
      await Future.delayed(Duration(milliseconds: 200));
      await insertChat(msg, contact);
    }
  }

  Future<int> getUnread(String jid) async {
    final db = await instance.database;
    List<Map<String, dynamic>> result = await db.query(
      "unread",
      where: 'account = ? AND jid = ?',
      whereArgs: [currentAccountLoader!.account.jid, jid],
      orderBy: 'id ASC',
    );
    if (result.isNotEmpty) {
      return Future.value(result[0]['unread_count']);
    }
    return Future.value(0);
  }

  Future<void> resetUnread(String jid) async {
    final db = await instance.database;
    await db.update(
      'unread',
      {'unread_count': 0},
      where: 'account = ? AND jid = ?',
      whereArgs: [currentAccountLoader!.account.jid, jid],
    );
  }

  Future<void> updateUnread(XmppContact contact) async {
    final db = await instance.database;
    List<Map<String, dynamic>> result = await db.query(
      "unread",
      where: 'account = ? AND jid = ?',
      whereArgs: [currentAccountLoader!.account.jid, contact.jid],
      orderBy: 'id ASC',
    );
    if (result.isEmpty) {
      Map<String, dynamic> message = {
        'account': currentAccountLoader!.account.jid,
        'jid': contact.jid,
        'unread_count': 1,
      };

      await db.insert(
        'unread',
        message,
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    } else {
      await db.rawUpdate(
        '''
        UPDATE unread
        SET unread_count = unread_count + 1
        WHERE account = ? AND jid = ?
        ''',
        [currentAccountLoader!.account.jid, contact.jid],
      );
    }
  }
}
