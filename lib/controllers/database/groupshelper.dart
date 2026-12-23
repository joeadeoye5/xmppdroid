import 'package:sqflite/sqflite.dart';
import 'package:xmppdroid/controllers/database/dbhelper.dart';
import 'package:xmppdroid/models/group.dart';
import 'package:xmppdroid/models/message.dart';

import '../../globals.dart';

class GroupsHelper {
  final DatabaseHelper instance;
  GroupsHelper(this.instance);

  Future<List<XmppGroup>> loadGroups() async {
    final db = await instance.database;
    List<Map<String, dynamic>> result = await db.query(
      "groups",
      where: 'account = ?',
      whereArgs: [currentAccountLoader!.account.jid],
      orderBy: 'timestamp DESC',
    );

    List<XmppGroup> ret = [];
    for (final m in result) {
      var g = XmppGroup(
        jid: m['jid'],
        name: m['name'],
        autoJoin: m['autojoin'] == 0 ? false : true,
        timestamp: m['timestamp'],
        unread: await getUnread(m['jid']),
      );
      g.message = m['last_message'];
      g.stanzaId = m['chat_id'];
      ret.add(g);
    }

    return ret;
  }

  Future<bool> groupExists(Database db, String jid) async {
    List<Map<String, dynamic>> result = await db.query(
      "groups",
      where: 'account = ? AND jid = ?',
      whereArgs: [currentAccountLoader!.account.jid, jid],
      orderBy: 'id ASC',
    );
    if (result.isEmpty) {
      return Future.value(false);
    }
    return Future.value(true);
  }

  Future<void> insertGroup(XmppGroup contact, Message? msg) async {
    if (instance.insertingGroup == false) {
      instance.insertingGroup = true;

      final db = await instance.database;
      Map<String, dynamic> chat = {
        'account': currentAccountLoader!.account.jid,
        'jid': contact.jid,
        'name': contact.name,
        'last_message': contact.message,
        'timestamp': contact.timestamp,
        'chat_id': contact.stanzaId,
        'autojoin': contact.autoJoin ? 1 : 0,
      };
      final exists = await groupExists(db, contact.jid);
      if (exists) {
        if (msg != null) {
          print("inserted ${msg.text}");
        }
        chat = {
          'name': contact.name,
          'last_message': msg == null ? contact.message : msg.text,
          'timestamp': msg == null
              ? contact.timestamp
              : msg.time.millisecondsSinceEpoch,
          'chat_id': msg == null ? contact.stanzaId : msg.stanzaId,
        };
        await db.update(
          'groups',
          chat,
          where: "account = ? AND jid = ?",
          whereArgs: [currentAccountLoader!.account.jid, contact.jid],
          conflictAlgorithm: ConflictAlgorithm.ignore,
        );
      } else {
        await db.insert(
          'groups',
          chat,
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
      /*
      if (currentChatScreenContact != null) {
        if (currentChatScreenContact != contact.jid) {
          await updateUnread(contact);
        }
      } else {
        await updateUnread(contact);
      }
      */
      //instance.createMUCTable(contact.jid);
      instance.createTable(contact.jid);
      instance.insertingGroup = false;
    } else {
      await Future.delayed(Duration(milliseconds: 200));
      await insertGroup(contact, msg);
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

  Future<void> resetUnread(XmppGroup contact) async {
    final db = await instance.database;
    await db.update(
      'unread',
      {'unread_count': 0},
      where: 'account = ? AND jid = ?',
      whereArgs: [currentAccountLoader!.account.jid, contact.jid],
    );
  }

  Future<void> updateUnread(XmppGroup contact) async {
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
