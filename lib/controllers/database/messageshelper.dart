import 'package:sqflite/sqflite.dart';
import 'package:xmppdroid/controllers/database/dbhelper.dart';
import 'package:xmppdroid/models/group.dart';
import 'package:xmppdroid/models/groupmessage.dart';
import 'package:xmppdroid/models/message.dart';

class MessagesHelper {
  final DatabaseHelper instance;
  MessagesHelper(this.instance);

  Future<void> markMessageAsDeleted(String jid, String msgId) async {
    final db = await instance.database;

    await db.update(
      instance.getUidFromJid(jid),
      {'text': 'This message was deleted', 'is_deleted': 1},
      where: 'chat_id = ?',
      whereArgs: [msgId],
    );

    await db.update(
      'chats',
      {'last_message': 'This message was deleted', 'is_deleted': 1},
      where: 'chat_id = ?',
      whereArgs: [msgId],
    );
  }

  Future<void> updateMessage(Message msg, String jid, String replaceId) async {
    instance.createTable(jid);
    final db = await instance.database;
    Map<String, dynamic> message = {
      'chat_id': msg.id,
      'text': msg.text,
      'is_edited': 1,
    };

    await db.update(
      instance.getUidFromJid(jid),
      message,
      where: 'chat_id = ?',
      whereArgs: [replaceId],
    );
  }

  Future<bool> insertMessage(Message msg, String jid) async {
    instance.createTable(jid);
    final db = await instance.database;
    Map<String, dynamic> message = {
      'chat_id': msg.id,
      'stanza_id': msg.stanzaId,
      'nickname': msg.nickname,
      'jid': jid,
      'text': msg.text,
      'is_me': msg.isMe ? 1 : 0,
      'timestamp': msg.time.millisecondsSinceEpoch,
      'status': msg.status.index,
      'reply_to_id': msg.replyTo == null ? "" : msg.replyTo!.id,
    };

    return await db.insert(
          instance.getUidFromJid(jid),
          message,
          conflictAlgorithm: ConflictAlgorithm.ignore,
        ) >
        0;
  }

  Future<bool> insertGroupMessage(GroupMessage msg, String jid) async {
    //instance.createMUCTable(jid);
    final db = await instance.database;
    Map<String, dynamic> message = {
      'chat_id': msg.chatId,
      'text': msg.msg,
      'is_me': msg.isMe ? 1 : 0,
      'is_edited': msg.isEdited ? 1 : 0,
      'timestamp': msg.timestamp.millisecondsSinceEpoch,
      'status': msg.status.index,
      'nickname': msg.nickname,
      //'jid': msg.jid,
      'reply_to_id': msg.replyTo == null ? "" : msg.replyTo!.chatId,
    };

    return await db.insert(
          instance.getUidFromJid(jid),
          message,
          conflictAlgorithm: ConflictAlgorithm.ignore,
        ) >
        0;
  }

  Future<void> updateMessageStatus(
    int status,
    String chatId,
    String jid,
  ) async {
    instance.createTable(jid);
    final db = await instance.database;
    Map<String, dynamic> values = {'status': status};

    await db.update(
      instance.getUidFromJid(jid),
      values,
      where: "chat_id = ?",
      whereArgs: [chatId],
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<List<Message>> getMessages(String jid) async {
    final db = await instance.database;
    try {
      List<Map<String, dynamic>> result = await db.query(
        instance.getUidFromJid(jid),
        orderBy: 'timestamp ASC',
      );
      List<Message> msgs = [];
      for (Map<String, dynamic> r in result) {
        msgs.add(await getMessageFromResult(r, jid));
      }
      return Future.value(msgs);
    } catch (e) {
      return Future.value([]);
    }
  }

  Future<List<GroupMessage>> getGroupMessages(XmppGroup contact) async {
    final db = await instance.database;
    try {
      List<Map<String, dynamic>> result = await db.query(
        instance.getUidFromJid(contact.jid),
        orderBy: 'id ASC',
      );
      List<GroupMessage> msgs = [];
      for (Map<String, dynamic> r in result) {
        msgs.add(
          GroupMessage(
            messageId: r["chat_id"],
            chatId: r["chat_id"],
            msg: r["text"],
            isMe: r["is_me"] == 1,
            isEdited: r["is_edited"] == 1,
            timestamp: DateTime.fromMillisecondsSinceEpoch(r["timestamp"]),
            status: MessageStatus.values[r["status"]],
            replyTo: await getGroupMessage(contact.jid, r["reply_to_id"]),
            nickname: r["nickname"],
            //jid: r["jid"],
            from: contact.jid,
          ),
        );
      }
      return Future.value(msgs);
    } catch (e) {
      return Future.value([]);
    }
  }

  Future<List<Message>> getLastMessages(String jid, int count) async {
    try {
      final db = await instance.database;
      final result = await db.query(
        instance.getUidFromJid(jid),
        orderBy: 'id DESC',
        limit: count,
      );

      List<Message> msgs = [];
      for (Map<String, dynamic> r in result) {
        msgs.add(
          Message(
            jid: jid,
            id: r["chat_id"],
            stanzaId: r["stanza_id"],
            text: r["text"],
            isMe: r["is_me"] == 1,
            time: DateTime.fromMillisecondsSinceEpoch(r["timestamp"]),
          ),
        );
      }
      return Future.value(msgs);
    } catch (e) {
      return [];
    }
  }

  Future<void> deleteMessage(String jid, String msgId) async {
    final db = await instance.database;

    await db.delete(
      instance.getUidFromJid(jid),
      where: 'chat_id = ?',
      whereArgs: [msgId],
    );

    await db.update(
      'chats',
      {'last_message': '...', 'is_deleted': 1},
      where: 'chat_id = ?',
      whereArgs: [msgId],
    );
  }

  Future<Message> getMessageFromResult(
    Map<String, dynamic> r,
    String jid,
  ) async {
    return Message(
      id: r["chat_id"],
      stanzaId: r["stanza_id"],
      jid: r["jid"],
      text: r["text"],
      isMe: r["is_me"] == 1,
      nickname: r["nickname"],
      time: DateTime.fromMillisecondsSinceEpoch(r["timestamp"]),
      status: MessageStatus.values[r["status"]],
      replyTo: await getMessage(jid, r["reply_to_id"]),
      isDeleted: r["is_deleted"] == 1,
      isEdited: r["is_edited"] == 1,
    );
  }

  Future<Message?> getMessage(String jid, String msgId) async {
    if (msgId == "") {
      return Future.value(null);
    }
    final db = await instance.database;
    String tbl = instance.getUidFromJid(jid);
    List<Map<String, dynamic>> result = await db.query(
      tbl,
      where: 'chat_id = ?',
      whereArgs: [msgId],
    );
    if (result.isNotEmpty) {
      return await getMessageFromResult(result[0], jid);
    }
    return Future.value(null);
  }

  Future<GroupMessage?> getGroupMessage(String jid, String msgId) async {
    if (msgId == "") {
      return Future.value(null);
    }
    final db = await instance.database;
    String tbl = instance.getUidFromJid(jid);
    List<Map<String, dynamic>> result = await db.query(
      tbl,
      where: 'chat_id = ?',
      whereArgs: [msgId],
    );
    if (result.isNotEmpty) {
      Map<String, dynamic> r = result[0];
      GroupMessage msgs = GroupMessage(
        messageId: r["chat_id"],
        chatId: r["chat_id"],
        msg: r["text"],
        isMe: r["is_me"] == 1,
        timestamp: DateTime.fromMillisecondsSinceEpoch(r["timestamp"]),
        status: MessageStatus.values[r["status"]],
        replyTo: await getGroupMessage(jid, r["reply_to_id"]),
        nickname: r["nickname"],
        //jid: r["jid"],
        from: jid,
      );

      return Future.value(msgs);
    }
    return Future.value(null);
  }
}
