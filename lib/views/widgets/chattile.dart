import 'package:flutter/material.dart';
import 'package:xmppdroid/helper.dart';
import 'package:xmppdroid/models/xmppcontact.dart';
import 'package:xmppdroid/views/screens/chatscreen.dart';

class ChatTile extends StatelessWidget {
  final XmppContact contact;
  final String lastMessage;
  final String time;
  final int unreadCount;
  final bool isDeleted;

  const ChatTile({
    super.key,
    required this.contact,
    required this.lastMessage,
    required this.time,
    this.unreadCount = 0,
    required this.isDeleted,
  });

  @override
  Widget build(BuildContext context) {
    //print(isDeleted);
    return ListTile(
      leading: buildAvatar(contact.jid, contact.avatarBytes, 25),
      title: Text(contact.name, style: TextStyle(fontWeight: FontWeight.bold)),
      subtitle: Text(
        lastMessage,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontStyle: isDeleted ? FontStyle.italic : FontStyle.normal,
        ),
      ),
      trailing: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(time, style: TextStyle(fontSize: 12)),
          if (unreadCount > 0)
            Container(
              margin: EdgeInsets.only(top: 5),
              padding: EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: Color.fromARGB(255, 168, 53, 240),
                shape: BoxShape.circle,
              ),
              child: Text(
                unreadCount.toString(),
                style: TextStyle(color: Colors.white, fontSize: 12),
              ),
            ),
        ],
      ),
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) {
              return ChatScreen(jid: contact.jid);
            },
          ),
        );
      },
    );
  }
}
