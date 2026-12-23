import 'package:flutter/material.dart';
import 'package:xmppdroid/helper.dart';
import 'package:xmppdroid/models/group.dart';
import 'package:xmppdroid/views/screens/groupscreen.dart';

class GroupTile extends StatelessWidget {
  /*
  final String jid;
  final String name;
  final bool autoJoin;
  final String lastMessage;
  final String time;
  final int unreadCount;
  final Uint8List? avatarBytes;
  final bool isDeleted;
*/
  final XmppGroup group;
  bool isDeleted = false;
  GroupTile({super.key, required this.group});

  @override
  Widget build(BuildContext context) {
    //print(isDeleted);
    String date = formatDate(
      DateTime.fromMillisecondsSinceEpoch(group.timestamp),
    );
    String time = date == 'Today'
        ? formatTime(DateTime.fromMillisecondsSinceEpoch(group.timestamp))
        : date;
    return ListTile(
      leading: buildAvatar(group.jid, group.avatarBytes, 25),
      title: Text(group.name, style: TextStyle(fontWeight: FontWeight.bold)),
      subtitle: Text(
        group.message ?? "",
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
          if (group.unread > 0)
            Container(
              margin: EdgeInsets.only(top: 5),
              padding: EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: Color.fromARGB(255, 168, 53, 240),
                shape: BoxShape.circle,
              ),
              child: Text(
                group.unread.toString(),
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
              return GroupScreen(group: group);
            },
          ),
        );
      },
    );
  }
}
