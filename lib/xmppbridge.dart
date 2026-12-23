import 'package:flutter/services.dart';
import 'package:xmppdroid/helper.dart';
import 'package:xmppdroid/models/group.dart';
import 'package:xmppdroid/models/message.dart';
import 'package:xmppdroid/models/xmppaccount.dart';
import 'package:xmppdroid/models/xmppcontact.dart';

import 'globals.dart';

class XmppBridge {
  static const methodChannel = MethodChannel('xmpp_bridge');
  //static const eventChannel = EventChannel('xmpp_events');

  static Future<bool> connect(XmppAccount account) async {
    try {
      await methodChannel.invokeMethod('connect', {
        'jid': account.jid,
        'password': account.password,
      });
      return Future.value(true);
    } catch (e) {
      return Future.value(false);
    }
  }

  static Future<void> getContact() async {
    await methodChannel.invokeMethod('getContacts');
  }

  static Future<List<XmppGroup>> getGroups() async {
    List<XmppGroup> groups = [];
    try {
      List<dynamic> result = await methodChannel.invokeMethod(
        'getJoinedGroups',
      );

      for (Map<dynamic, dynamic> r in result) {
        groups.add(
          XmppGroup(
            jid: r['jid'],
            name: r['name'],
            autoJoin: r['autojoin'],
            timestamp: DateTime.now().millisecondsSinceEpoch,
            unread: 0,
          ),
        );
      }
    } catch (e) {
      return [];
    }
    return groups;
  }

  static Future<void> sendReadReceipt(String jid, String chatId) async {
    try {
      await methodChannel.invokeMethod('sendReadReceipt', {
        'jid': jid,
        'chat_id': chatId,
      });
    } catch (e) {
      //
    }
  }

  static Future<void> requestRetractMessage(String jid, String chatId) async {
    await methodChannel.invokeMethod('requestRetractMessage', {
      'jid': jid,
      'chat_id': chatId,
    });
  }

  static Future<void> setCurrentChatScreenJid(String? jid) async {
    await methodChannel.invokeMethod('currentChatScreenId', {'jid': jid});
  }

  static Message? getMessageFromList(List<Message> lst, String chatId) {
    for (Message gm in lst) {
      if (gm.id == chatId) {
        return gm;
      }
    }
    return null;
  }

  static DateTime obtainDateTime(String timestamp, String stanzaId) {
    if (timestamp != "") {
      try {
        return DateTime.fromMillisecondsSinceEpoch(int.parse(timestamp));
      } catch (x) {
        //try stanzaId
      }
    }
    if (stanzaId != "") {
      try {
        return DateTime.fromMicrosecondsSinceEpoch(int.parse(stanzaId));
      } catch (x) {
        print(x.toString());
      }
    }
    return DateTime.now();
  }

  static Future<List<Message>> getArchivedMessage(String? msgId) async {
    Map<String, String> args = {};
    if (msgId != null) {
      args['chat_id'] = msgId;
    }
    dynamic data = await methodChannel.invokeMethod(
      'getArchivedMessages',
      args,
    );
    List<Message> r = [];
    for (dynamic d in data) {
      bool isMe = currentAccountLoader!.account.jid == d["from"];
      String from = isMe == true ? d['to'] : d['from'];
      Message m = Message(
        id: d['chat_id'],
        text: d['body'],
        jid: from,
        isMe: isMe,
        nickname: from.substring(0, from.indexOf("@")),
        stanzaId: d["stanza_id"],
        time: obtainDateTime(
          d['timestamp'],
          d['stanza_id'],
        ), //will be replaced in raw stanza result
        status: MessageStatus.read,
        replyTo: d['reply'] == "" ? null : getMessageFromList(r, d['reply']),
      );

      if (d["replace"] != "") {
        r = r.map((gm) {
          if (gm.id == d["replace"]) {
            gm.text = d["body"];
            gm.isEdited = true;
          }
          return gm;
        }).toList();
        continue;
      }
      if (d["retract"] != "") {
        r = r.map((gm) {
          if (gm.id == d["retract"]) {
            gm.text = "This message was deleted";
            gm.isDeleted = true;
          }
          return gm;
        }).toList();
        continue;
      }
      //m.insertFlag = await DatabaseHelper.instance.insertMessage(m, from);
      //await DatabaseHelper.instance.insertStanza(d['stanza_id'], 'chat');
      r.add(m);
    }
    return r;
  }

  static Future<List<Message>> getGroupMessage(
    String jid,
    String? msgId,
  ) async {
    while (!groupsJoined) {
      await Future.delayed(Duration(seconds: 1));
    }
    Map<String, String> args = {'jid': jid};
    if (msgId != null) {
      args['chat_id'] = msgId;
    }
    dynamic data = await methodChannel.invokeMethod('getGroupMessages', args);
    List<Message> r = [];
    for (dynamic d in data) {
      //print("Msg: ${d['body']} ChatID: ${d['chat_id']} ReplyID: ${d['reply']}");
      if (d["replace"] != "") {
        r = r.map((gm) {
          if (gm.id == d["replace"]) {
            gm.text = d["body"];
            gm.isEdited = true;
          }
          return gm;
        }).toList();
        continue;
      }
      if (d["retract"] != "") {
        r = r.map((gm) {
          if (gm.id == d["retract"]) {
            gm.text = "This message was deleted";
            gm.isDeleted = true;
          }
          return gm;
        }).toList();
        continue;
      }
      r.add(
        Message(
          id: d["chat_id"],
          text: d["body"],
          jid: d["from"],
          nickname: d["nickname"],
          status: MessageStatus.read,
          isMe: currentAccountLoader!.account.jid == d["muc_user"],
          stanzaId: d["stanza_id"],
          replyTo: d["reply"] == "" ? null : getMessageFromList(r, d["reply"]),
          time: obtainDateTime(
            "",
            d['stanza_id'],
          ), //will be replaced in raw stanza result
        ),
      );
    }
    return r;
  }

  static Future<Uint8List?> getAvatar(String jid) async {
    return await methodChannel.invokeMethod('getAvatar', {'jid': jid});
  }

  static Future<String> addContact(String jid, String name) async {
    if (isValidEmail(jid)) {
      return await methodChannel.invokeMethod('addContact', {
        'jid': jid,
        'name': name,
      });
    }
    return Future.value("Invalid XMPP ID supplied");
  }

  static Future<bool> acceptRequest(String jid, String name) async {
    try {
      await methodChannel.invokeMethod('acceptRequest', {
        'jid': jid,
        'name': name,
      });
      return Future.value(true);
    } catch (e) {
      return Future.value(false);
    }
  }

  static Future<dynamic> getMyProfile() async {
    try {
      return Future.value(await methodChannel.invokeMethod('getMyProfile'));
    } catch (e) {
      return Future.value(false);
    }
  }

  static Future<bool> declineRequest(String jid) async {
    try {
      await methodChannel.invokeMethod('declineRequest', {'jid': jid});
      return Future.value(true);
    } catch (e) {
      return Future.value(false);
    }
  }

  static Future<void> sendPresence(String status, PresenceMode mode) async {
    await methodChannel.invokeMethod('updatePresence', {
      'status': status,
      'mode': mode.name,
    });
  }

  static Future<void> sendMuc(String to, Message message) async {
    Map<String, String> args = {
      'to': to,
      'chat_id': message.id,
      'message': message.text,
      'muc': 'isMuc',
    };
    if (message.replyTo != null) {
      args['reply_to_id'] = message.replyTo!.id;
      if (message.replyTo!.text.length > 50) {
        //args['reply_to_preview'] = message.replyTo!.text.substring(0, 50);
      } else {
        //args['reply_to_preview'] = message.replyTo!.text;
      }
    }
    await methodChannel.invokeMethod('sendMessage', args);
  }

  static Future<void> sendMessage(String to, Message message) async {
    Map<String, String> args = {
      'to': to,
      'chat_id': message.id,
      'message': message.text,
    };
    if (message.replyTo != null) {
      args['reply_to_id'] = message.replyTo!.id;
      if (message.replyTo!.text.length > 50) {
        //args['reply_to_preview'] = message.replyTo!.text.substring(0, 50);
      } else {
        //args['reply_to_preview'] = message.replyTo!.text;
      }
    }
    await methodChannel.invokeMethod('sendMessage', args);
  }

  static void listenForEvents(
    Future<dynamic> Function(MethodCall call) callback,
  ) {
    methodChannel.setMethodCallHandler(callback);
  }
}
