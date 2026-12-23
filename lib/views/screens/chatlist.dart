import 'package:flutter/material.dart';
import 'package:xmppdroid/controllers/database/dbhelper.dart';
import 'package:xmppdroid/globals.dart';
import 'package:xmppdroid/helper.dart';
import 'package:xmppdroid/models/xmppcontact.dart';
import 'package:xmppdroid/views/screens/contactlist.dart';
import 'package:xmppdroid/views/widgets/chattile.dart';

class ChatListPage extends StatefulWidget {
  const ChatListPage({super.key});

  @override
  _ChatListPage createState() => _ChatListPage();
}

class _ChatListPage extends State<ChatListPage> {
  final provider = currentAccountLoader!.getChatListProvider();
  @override
  void initState() {
    super.initState();
    provider.addListener(onNotifyListener);
    contacts.addListener(onContactsChanged);
    DatabaseHelper.instance.loadChats().then((chats) {
      provider.chatList = chats;
      onNotifyListener();
    });
  }

  void onNotifyListener() {
    provider.chatList.sort((a, b) => b.timestamp.compareTo(a.timestamp));
    setState(() {});
  }

  void onContactsChanged() {
    for (int i = 0; i < provider.chatList.length; i++) {
      final chat = provider.chatList[i];
      XmppContact? c = getContactFromJIDNullable(chat.contact.jid);
      if (c != null) {
        provider.chatList[i].contact = c;
      }
    }
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text("XmppDroid", style: TextStyle(fontWeight: FontWeight.w600)),
        actions: [
          IconButton(icon: Icon(Icons.search), onPressed: () {}),
          IconButton(icon: Icon(Icons.more_vert), onPressed: () {}),
        ],
      ),
      body: ListView.builder(
        itemCount: provider.chatList.length,
        itemBuilder: (context, index) {
          final chat = provider.chatList[index];
          String date = formatDate(
            DateTime.fromMillisecondsSinceEpoch(chat.timestamp),
          );
          return ChatTile(
            contact: chat.contact,
            lastMessage: chat.message,
            time: date == 'Today'
                ? formatTime(
                    DateTime.fromMillisecondsSinceEpoch(chat.timestamp),
                  )
                : date,
            unreadCount: chat.unread,
            isDeleted: chat.isDeleted,
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: Color.fromARGB(255, 48, 0, 78),
        child: Icon(Icons.add, color: Colors.white),
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => ContactListPage()),
          );
        },
      ),
    );
  }
}
