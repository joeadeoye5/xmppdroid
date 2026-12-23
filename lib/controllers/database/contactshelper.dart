import 'package:sqflite/sqflite.dart';
import 'package:xmppdroid/controllers/database/dbhelper.dart';
import 'package:xmppdroid/models/xmppcontact.dart';

import '../../globals.dart';

class ContactsHelper {
  final DatabaseHelper instance;
  ContactsHelper(this.instance);

  Future<bool> contactExists(XmppContact contact) async {
    final db = await instance.database;
    List<Map<String, dynamic>> result = await db.query(
      "contacts",
      where: 'account = ? AND jid = ?',
      whereArgs: [currentAccountLoader!.account.jid, contact.jid],
      orderBy: 'id ASC',
    );
    if (result.isNotEmpty) {
      return Future.value(true);
    }
    return Future.value(false);
  }

  Future<void> insertContact(XmppContact contact) async {
    final db = await instance.database;
    Map<String, dynamic> data = {
      'jid': contact.jid,
      'name': contact.name,
      'mode': contact.mode.index,
      'status': contact.status ?? "",
      'account': currentAccountLoader!.account.jid,
    };
    await db.insert(
      'contacts',
      data,
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> updateContact(XmppContact contact) async {
    final db = await instance.database;
    Map<String, dynamic> data = {
      'name': contact.name,
      'mode': contact.mode.index,
      'status': contact.status ?? "",
    };
    await db.update(
      'contacts',
      data,
      where: 'account = ? AND jid = ?',
      whereArgs: [currentAccountLoader!.account.jid, contact.jid],
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> syncContacts() async {
    for (final c in contacts.contacts) {
      if (await contactExists(c)) {
        updateContact(c);
      } else {
        insertContact(c);
      }
    }
  }

  Future<void> loadContacts() async {
    final db = await instance.database;
    List<Map<String, dynamic>> result = await db.query(
      "contacts",
      where: 'account = ?',
      whereArgs: [currentAccountLoader!.account.jid],
      orderBy: 'id ASC',
    );

    for (final r in result) {
      contacts.add(
        XmppContact(
          jid: r['jid'],
          name: r['name'],
          mode: PresenceMode.values[r['mode']],
          status: r['status'] == "" ? null : r['status'],
        ),
      );
    }
  }
}
