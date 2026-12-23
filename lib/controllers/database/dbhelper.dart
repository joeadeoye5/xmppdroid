import 'dart:convert';

import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import 'package:xmppdroid/controllers/database/chatshelper.dart';
import 'package:xmppdroid/controllers/database/contactshelper.dart';
import 'package:xmppdroid/controllers/database/frequesthelper.dart';
import 'package:xmppdroid/controllers/database/groupshelper.dart';
import 'package:xmppdroid/controllers/database/messageshelper.dart';
import 'package:xmppdroid/globals.dart';
import 'package:xmppdroid/models/chatlist.dart';
import 'package:xmppdroid/models/group.dart';
import 'package:xmppdroid/models/groupmessage.dart';
import 'package:xmppdroid/models/message.dart';
import 'package:xmppdroid/models/xmppaccount.dart';
import 'package:xmppdroid/models/xmppcontact.dart';

class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._init();

  static Database? _database;

  DatabaseHelper._init();
  bool insertingChat = false;
  bool insertingGroup = false;
  late MessagesHelper _messagesHelper;
  late ChatsHelper _chatsHelper;
  late GroupsHelper _groupsHelper;
  late ContactsHelper _contactsHelper;
  late FriendRequestsHelper _friendRequestsHelper;
  Future<Database> get database async {
    if (_database == null) {
      throw Exception("Database object cannot be null");
    }
    return _database!;
  }

  Future<void> selectAccount(String accountJID) async {
    if (_database != null) _database!.close();
    String dbName = getUidFromJid(accountJID);
    _database = await _initDB('$dbName.db');
    _messagesHelper = MessagesHelper(instance);
    _chatsHelper = ChatsHelper(instance);
    _groupsHelper = GroupsHelper(instance);
    _contactsHelper = ContactsHelper(instance);
    _friendRequestsHelper = FriendRequestsHelper(instance);
  }

  Future<Database> _initDB(String filePath) async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, filePath);

    return await openDatabase(path, version: 1, onCreate: _createDefaultTable);
  }

  Future _createDefaultTable(Database db, int version) async {
    await db.execute('''
    CREATE TABLE IF NOT EXISTS requests (
      id INTEGER PRIMARY KEY AUTOINCREMENT NOT NULL,
      account TEXT,
      jid TEXT
    )
  ''');

    await db.execute('''
    CREATE TABLE IF NOT EXISTS chats (
      id INTEGER PRIMARY KEY AUTOINCREMENT NOT NULL,
      account TEXT,
      jid TEXT,
      name TEXT,
      chat_id TEXT,
      last_message TEXT,
      timestamp INTEGER,
      is_deleted INTEGER NOT NULL DEFAULT 0
    )
  ''');

    await db.execute('''
    CREATE TABLE IF NOT EXISTS groups (
      id INTEGER PRIMARY KEY AUTOINCREMENT NOT NULL,
      account TEXT,
      jid TEXT,
      name TEXT,
      avatar TEXT,
      chat_id TEXT UNIQUE,
      last_message TEXT,
      timestamp INTEGER,
      autojoin INTEGER,
      is_deleted INTEGER NOT NULL DEFAULT 0
    )
  ''');

    await db.execute('''
    CREATE TABLE IF NOT EXISTS unread (
      id INTEGER PRIMARY KEY AUTOINCREMENT NOT NULL,
      account TEXT,
      jid TEXT,
      unread_count INTEGER
    )
  ''');

    await db.execute('''
    CREATE TABLE IF NOT EXISTS stanza (
      id INTEGER PRIMARY KEY AUTOINCREMENT NOT NULL,
      last_stanza_id TEXT,
      stanza_type TEXT UNIQUE
    )
  ''');

    await db.execute('''
    CREATE TABLE IF NOT EXISTS contacts (
      id INTEGER PRIMARY KEY AUTOINCREMENT NOT NULL,
      jid TEXT,
      name TEXT,
      mode INTEGER,
      status TEXT,
      account TEXT
    )
  ''');
  }

  String getUidFromJid(String jid) {
    return base64Url.encode(utf8.encode(jid)).replaceAll('=', '');
  }

  Future<void> createTable(String jid) async {
    final db = await instance.database;
    await db.execute('''
    CREATE TABLE IF NOT EXISTS ${getUidFromJid(jid)} (
      id INTEGER PRIMARY KEY AUTOINCREMENT NOT NULL,
      chat_id TEXT UNIQUE,
      stanza_id TEXT,
      text TEXT,
      is_me INTEGER,
      timestamp INTEGER,
      status INTEGER,
      reply_to_id TEXT,
      nickname TEXT,
      jid TEXT,
      is_deleted INTEGER NOT NULL DEFAULT 0,
      is_edited INTEGER NOT NULL DEFAULT 0
    )
  ''');
  }

  /*
  Future<void> createMUCTable(String jid) async {
    final db = await instance.database;
    await db.execute('''
    CREATE TABLE IF NOT EXISTS ${getUidFromJid(jid)} (
      id INTEGER PRIMARY KEY AUTOINCREMENT NOT NULL,
      chat_id TEXT UNIQUE,
      text TEXT,
      is_me INTEGER,
      timestamp INTEGER,
      status INTEGER,
      reply_to_id TEXT,
      nickname TEXT,
      jid TEXT,
      is_deleted INTEGER NOT NULL DEFAULT 0,
      is_edited INTEGER NOT NULL DEFAULT 0
    )
  ''');
  }
*/

  Future<void> insertStanza(String stanza, String stanzaType) async {
    if (stanza == "") {
      return;
    }
    final db = await instance.database;
    await db.insert('stanza', {
      'last_stanza_id': stanza,
      'stanza_type': stanzaType,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<String?> getStanza(String stanzaType) async {
    final db = await instance.database;
    List<Map<String, dynamic>> result = await db.query(
      'stanza',
      where: 'stanza_type = ?',
      whereArgs: [stanzaType],
      orderBy: 'id DESC',
    );
    if (result.isNotEmpty) {
      return result[0]['last_stanza_id'];
    }
    return null;
  }

  Future<void> updateMamTime(Message stanza) async {
    while (true) {
      if (groupMamLoaded) {
        break;
      }
      await Future.delayed(Duration(seconds: 1));
    }
    final db = await instance.database;
    Map<String, dynamic> values = {
      'timestamp': stanza.time.millisecondsSinceEpoch,
    };

    await db.update(
      getUidFromJid(stanza.jid),
      values,
      where: "chat_id = ?",
      whereArgs: [stanza.id],
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<bool> contactExists(XmppContact contact) async {
    return await _contactsHelper.contactExists(contact);
  }

  Future<void> insertContact(XmppContact contact) async {
    await _contactsHelper.insertContact(contact);
  }

  Future<void> updateContact(XmppContact contact) async {
    await _contactsHelper.updateContact(contact);
  }

  Future<void> syncContacts() async {
    await _contactsHelper.syncContacts();
  }

  Future<void> loadContacts() async {
    await _contactsHelper.loadContacts();
  }

  Future<void> removeFriendRequest(XmppAccount account, String jid) async {
    await _friendRequestsHelper.removeFriendRequest(account, jid);
  }

  Future<void> saveFriendRequest(XmppAccount account, String jid) async {
    await _friendRequestsHelper.saveFriendRequest(account, jid);
  }

  Future<List<String>> loadFriendRequests(XmppAccount account) async {
    return await _friendRequestsHelper.loadFriendRequests(account);
  }

  Future<List<ChatList>> loadChats() async {
    return await _chatsHelper.loadChats();
  }

  Future<List<XmppGroup>> loadGroups() async {
    return await _groupsHelper.loadGroups();
  }

  Future<bool> chatExists(Database db, Message msg, String jid) async {
    return await _chatsHelper.chatExists(db, msg, jid);
  }

  Future<void> insertChat(Message msg, XmppContact contact) async {
    await _chatsHelper.insertChat(msg, contact);
  }

  Future<void> insertGroup(XmppGroup contact, Message? msg) async {
    await _groupsHelper.insertGroup(contact, msg);
  }

  Future<int> getUnread(String jid) async {
    return await _chatsHelper.getUnread(jid);
  }

  Future<void> resetUnread(String contact) async {
    await _chatsHelper.resetUnread(contact);
  }

  Future<void> updateUnread(XmppContact contact) async {
    await _chatsHelper.updateUnread(contact);
  }

  Future<void> markMessageAsDeleted(String jid, String msgId) async {
    return await _messagesHelper.markMessageAsDeleted(jid, msgId);
  }

  Future<bool> insertMessage(Message msg, String jid) async {
    return await _messagesHelper.insertMessage(msg, jid);
  }

  Future<void> updateMessage(Message msg, String jid, String replaceId) async {
    await _messagesHelper.updateMessage(msg, jid, replaceId);
  }

  Future<bool> insertGroupMessage(GroupMessage msg, String jid) async {
    return await _messagesHelper.insertGroupMessage(msg, jid);
  }

  Future<void> updateMessageStatus(
    int status,
    String chatId,
    String jid,
  ) async {
    await _messagesHelper.updateMessageStatus(status, chatId, jid);
  }

  Future<List<Message>> getMessages(String contact) async {
    return await _messagesHelper.getMessages(contact);
  }

  Future<List<GroupMessage>> getGroupMessages(XmppGroup contact) async {
    return await _messagesHelper.getGroupMessages(contact);
  }

  Future<List<Message>> getLastMessages(String jid, int count) async {
    return await _messagesHelper.getLastMessages(jid, count);
  }

  Future<void> deleteMessage(String jid, String msgId) async {
    await _messagesHelper.deleteMessage(jid, msgId);
  }

  Future<Message?> getMessage(String jid, String msgId) async {
    return await _messagesHelper.getMessage(jid, msgId);
  }

  Future<GroupMessage?> getGroupMessage(String jid, String msgId) async {
    return await _messagesHelper.getGroupMessage(jid, msgId);
  }
}
