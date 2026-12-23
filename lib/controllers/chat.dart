import 'package:xmppdroid/controllers/database/dbhelper.dart';
import 'package:xmppdroid/models/chatitem.dart';
import 'package:xmppdroid/models/chatlist.dart';
import 'package:xmppdroid/models/message.dart';
import 'package:xmppdroid/models/xmppcontact.dart';
import 'package:xmppdroid/xmppbridge.dart';

class Chat {
  final DatabaseHelper dbHelper = DatabaseHelper.instance;
  final XmppContact jid;
  Chat({required this.jid});
  Future<List<Message>> loadLocalMessages() async {
    return dbHelper.getMessages(jid.jid);
  }

  Future<bool> saveMessageLocal(Message message) async {
    return dbHelper.insertMessage(message, jid.jid);
  }

  Future<List<ChatList>> sendReadReceipts(
    XmppContact contact,
    List<ChatList> chatList,
  ) async {
    int unread = await DatabaseHelper.instance.getUnread(jid.jid);
    List<Message> msgs = await DatabaseHelper.instance.getLastMessages(
      jid.jid,
      unread,
    );
    for (Message m in msgs) {
      XmppBridge.sendReadReceipt(jid.jid, m.id);
      print("sent read receipt for ${m.text}");
    }
    return resetUnreadCount(contact, chatList);
  }

  List<ChatList> resetUnreadCount(
    XmppContact contact,
    List<ChatList> chatList,
  ) {
    DatabaseHelper.instance.resetUnread(contact.jid);
    return chatList.map((cl) {
      if (cl.contact.jid == contact.jid) {
        cl.unread = 0;
        return cl;
      }
      return cl;
    }).toList();
  }

  List<ChatItem> buildChatItems(List<Message> messages) {
    List<ChatItem> items = [];

    DateTime? lastDate;

    for (var msg in messages) {
      final msgDate = DateTime(msg.time.year, msg.time.month, msg.time.day);

      if (lastDate == null || msgDate != lastDate) {
        items.add(DateHeaderItem(msgDate));
        lastDate = msgDate;
      }

      items.add(MessageItem(msg));
    }

    return items;
  }

  Map<DateTime, List<ChatItem>> groupMessagesByDate(List<ChatItem> messages) {
    Map<DateTime, List<ChatItem>> grouped = {};

    for (var msg in messages) {
      if (msg is MessageItem) {
        final date = DateTime(
          msg.message.time.year,
          msg.message.time.month,
          msg.message.time.day,
        );

        if (!grouped.containsKey(date)) {
          grouped[date] = [];
        }

        grouped[date]!.add(msg);
      }
    }

    return grouped;
  }
}
