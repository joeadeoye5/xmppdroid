import 'dart:math';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:xmppdroid/controllers/providers/chatprovider.dart';
import 'package:xmppdroid/controllers/database/dbhelper.dart';
import 'package:xmppdroid/controllers/providers/groupprovider.dart';
import 'package:xmppdroid/globals.dart';
import 'package:xmppdroid/models/chatlist.dart';
import 'package:xmppdroid/models/group.dart';
import 'package:xmppdroid/models/groupmessage.dart';
import 'package:xmppdroid/models/message.dart';
import 'package:xmppdroid/models/xmppcontact.dart';

final random = Random();
String generateMessageId() {
  return '${DateTime.now().microsecondsSinceEpoch}-${random.nextInt(1000000)}';
}

String formatTime(DateTime time) {
  final hour = time.hour % 12 == 0 ? 12 : time.hour % 12;
  final minute = time.minute.toString().padLeft(2, '0');
  final period = time.hour >= 12 ? 'PM' : 'AM';

  return "$hour:$minute $period";
}

String formatDate(DateTime date) {
  final now = DateTime.now();
  final yesterday = now.subtract(Duration(days: 1));

  if (date.year == now.year && date.month == now.month && date.day == now.day) {
    return "Today";
  }

  if (date.year == yesterday.year &&
      date.month == yesterday.month &&
      date.day == yesterday.day) {
    return "Yesterday";
  }

  return "${date.day}/${date.month}/${date.year}";
}

Future<void> listGroupChatItems(
  List<Message> groupMessages,
  XmppGroup group,
  GroupProvider provider,
) async {
  Message? lastMessage;
  for (Message gms in groupMessages) {
    bool didInsert = await DatabaseHelper.instance.insertMessage(gms, gms.jid);
    lastMessage = gms;
    if (didInsert) {
      await updateMessageInGroupList(gms, gms.jid, provider);
      //print("inserted.........(${gms.msg} to ${gms.from})");
    } else {
      print("ignored........");
    }
  }
  await DatabaseHelper.instance.insertStanza(lastMessage!.stanzaId, 'muc');
  //update the group chat list view with last message
  DatabaseHelper.instance.insertGroup(group, lastMessage);
}

XmppContact getContactFromJID(String jid) {
  XmppContact? contact;
  for (final c in contacts.contacts) {
    if (c.jid == jid) {
      contact = c;
      break;
    }
  }
  return contact ??
      XmppContact(jid: jid, name: jid, mode: PresenceMode.available);
}

XmppContact? getContactFromJIDNullable(String jid) {
  XmppContact? contact;
  for (final c in contacts.contacts) {
    if (c.jid == jid) {
      contact = c;
      break;
    }
  }
  return contact;
}

XmppContact? getContactFromNicknameNullable(String nickname) {
  XmppContact? contact;
  for (final c in contacts.contacts) {
    if (c.jid.startsWith(nickname)) {
      contact = c;
      break;
    }
  }
  return contact;
}

Future<void> updateMessageInGroupList(
  Message message,
  String from,
  GroupProvider gProvider,
) async {
  bool alreadyInList = false;
  /*
  gProvider.groupList = gProvider.groupList.map((cl) {
    if (cl.jid == from) {
      alreadyInList = true;
      
      cl.unread = message.isMe
          ? 0
          : currentChatScreenContact == null
          ? cl.unread + 1
          : currentChatScreenContact == cl.jid
          ? 0
          : cl.unread + 1;
      cl.timestamp = message.time.millisecondsSinceEpoch;
      cl.message = message.text;
      cl.stanzaId = message.stanzaId;
      cl.avatarBytes = cl.avatarBytes;
      xg = cl;
    }
    return cl;
  }).toList();
*/
  //late XmppGroup xg;
  for (int i = 0; i < gProvider.groupList.length; i++) {
    if (gProvider.groupList[i].jid == from) {
      alreadyInList = true;
      gProvider.groupList[i].unread = message.isMe
          ? 0
          : currentChatScreenContact == null
          ? gProvider.groupList[i].unread + 1
          : currentChatScreenContact == gProvider.groupList[i].jid
          ? 0
          : gProvider.groupList[i].unread + 1;
      gProvider.groupList[i].timestamp = message.time.millisecondsSinceEpoch;
      gProvider.groupList[i].message = message.text;
      gProvider.groupList[i].stanzaId = message.stanzaId;
      await DatabaseHelper.instance.insertGroup(
        gProvider.groupList[i],
        message,
      );
      break;
    }
  }

  if (!alreadyInList) {
    XmppGroup xg = XmppGroup(
      timestamp: message.time.millisecondsSinceEpoch,
      jid: from,
      name: from,
      autoJoin: true,
      unread: 1,
    );
    xg.stanzaId = message.stanzaId;
    xg.message = message.text;
    xg.stanzaId = message.stanzaId;
    gProvider.addGroup(xg);
    await DatabaseHelper.instance.insertGroup(xg, message);
  }
  gProvider.doNotifyListeners();
  print("notified ${message.text}");

  if (currentChatScreenContact != null) {
    if (currentChatScreenContact == from) {
      currentAccountLoader!.getMessageProvider().addMessage(message);
    }
  }
}

Future<void> updateMessageInChatList(
  Message message,
  String from,
  ChatProvider cProvider,
) async {
  bool alreadyInList = false;
  cProvider.chatList = cProvider.chatList.map((cl) {
    if (cl.contact.jid == from) {
      alreadyInList = true;
      XmppContact xc = getContactFromJID(from);
      DatabaseHelper.instance.insertChat(message, xc);
      return ChatList(
        timestamp: message.time.millisecondsSinceEpoch,
        contact: xc,
        message: message.text,
        unread: message.isMe
            ? 0
            : currentChatScreenContact == null
            ? cl.unread + 1
            : currentChatScreenContact == xc.jid
            ? 0
            : cl.unread + 1,
      );
    }
    return cl;
  }).toList();

  if (!alreadyInList) {
    XmppContact c = getContactFromJID(from);
    ChatList chatListItem = ChatList(
      timestamp: message.time.millisecondsSinceEpoch,
      contact: c,
      message: message.text,
      unread: message.isMe ? 0 : 1,
    );
    cProvider.addChat(chatListItem);
    await DatabaseHelper.instance.insertChat(message, chatListItem.contact);
    print("Chat inserted..........");
  }
  cProvider.doNotifyListeners();
}

Color getColor(String text) {
  final colors = [
    Colors.blue,
    Colors.green,
    Colors.orange,
    Colors.purple,
    Colors.red,
  ];

  return colors[text.hashCode % colors.length];
}

Widget buildAvatar(String jid, Uint8List? avatarBytes, double size) {
  if (avatarBytes != null && avatarBytes.isNotEmpty) {
    return CircleAvatar(
      radius: size,
      backgroundImage: MemoryImage(avatarBytes),
    );
  }

  final username = jid.split('@').first;
  final initial = username.isNotEmpty ? username[0].toUpperCase() : "?";

  return CircleAvatar(
    radius: size,
    backgroundColor: getColor(jid),
    child: Text(
      initial,
      style: const TextStyle(
        color: Colors.white,
        fontWeight: FontWeight.bold,
        fontSize: 20,
      ),
    ),
  );
}

bool isValidEmail(String email) {
  final emailRegex = RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$');
  return emailRegex.hasMatch(email);
}

PresenceMode getPresenceMode(String? modeName) {
  PresenceMode mode = PresenceMode.unavailable;
  if (modeName != null) {
    if (modeName == "available") {
      mode = PresenceMode.available;
    } else if (modeName == "away") {
      mode = PresenceMode.away;
    } else if (modeName == "dnd") {
      mode = PresenceMode.dnd;
    } else if (modeName == "xa") {
      mode = PresenceMode.xa;
    }
  }
  return mode;
}

String getPresenceModeString(String? modeName) {
  String mode = '⚫ Offline';
  if (modeName != null) {
    if (modeName == "available") {
      mode = '🟢 Online';
    } else if (modeName == "away") {
      mode = '🟡 Away';
    } else if (modeName == "dnd") {
      mode = '⛔ Do not disturb';
    } else if (modeName == "xa") {
      mode = '🌙 Inactive';
    }
  }
  return mode;
}

bool contactListHasContact(XmppContact contact) {
  bool result = false;
  contacts.contacts.map((c) {
    if (c.jid == contact.jid) {
      result = true;
      return;
    }
  });
  return result;
}
