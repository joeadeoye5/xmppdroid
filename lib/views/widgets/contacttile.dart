import 'package:flutter/material.dart';
import 'package:xmppdroid/helper.dart';
import 'package:xmppdroid/models/xmppcontact.dart';
import 'package:xmppdroid/views/screens/chatscreen.dart';

class ContactTile extends StatelessWidget {
  final XmppContact contact;

  const ContactTile({super.key, required this.contact});

  @override
  Widget build(BuildContext context) {
    final isOnline = contact.mode == PresenceMode.available;
    final isAway = contact.mode == PresenceMode.away;
    final isGone = contact.mode == PresenceMode.xa;
    final isBusy = contact.mode == PresenceMode.dnd;

    return ListTile(
      leading: Stack(
        children: [
          buildAvatar(contact.jid, contact.avatarBytes, 25),

          // Online indicator
          Positioned(
            bottom: 0,
            right: 0,
            child: Container(
              width: 12,
              height: 12,
              decoration: BoxDecoration(
                color: isOnline
                    ? Colors.green
                    : isAway
                    ? Colors.orange
                    : isGone
                    ? Colors.deepOrange
                    : isBusy
                    ? Colors.red
                    : Colors.grey,
                shape: BoxShape.circle,
                border: Border.all(
                  color: Theme.of(context).scaffoldBackgroundColor,
                  width: 2,
                ),
              ),
            ),
          ),
        ],
      ),

      title: Text(contact.name, style: Theme.of(context).textTheme.titleMedium),

      subtitle: Text(contact.jid, style: Theme.of(context).textTheme.bodySmall),

      onTap: () {
        Navigator.pop(context);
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
