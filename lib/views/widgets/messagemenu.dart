import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:xmppdroid/controllers/database/dbhelper.dart';
import 'package:xmppdroid/globals.dart';
import 'package:xmppdroid/models/message.dart';
import 'package:xmppdroid/xmppbridge.dart';

class MessageMenu extends StatelessWidget {
  final BuildContext parentContext;
  final Message message;
  final Function(Message) onSwipeReply;
  final String jid;
  final store = currentAccountLoader!.getMessageStore();
  MessageMenu({
    super.key,
    required this.parentContext,
    required this.message,
    required this.onSwipeReply,
    required this.jid,
  });

  void _deleteForMe() {
    DatabaseHelper.instance.deleteMessage(jid, message.id);
    store.removeMessage(message);
  }

  Future<bool> _confirmDelete() async {
    return await showDialog(
          context: parentContext,
          builder: (context) => AlertDialog(
            title: Text("Delete message?"),
            content: Text("This will delete the message for everyone."),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: Text("Cancel"),
              ),
              TextButton(
                onPressed: () => Navigator.pop(context, true),
                child: Text("Delete"),
              ),
            ],
          ),
        ) ??
        false;
  }

  bool canDelete() {
    return DateTime.now().difference(message.time).inMinutes < 15;
  }

  void _deleteForEveryone() {
    _confirmDelete().then((result) {
      if (result) {
        //send retract stanza to xmpp
        XmppBridge.requestRetractMessage(jid, message.id);

        //mark message as deleted in database
        DatabaseHelper.instance.markMessageAsDeleted(jid, message.id);

        //mark message as deleted in the display list
        store.markMessageAsDeleted(message.id);
      }
    });
  }

  void _showDeleteOptions(BuildContext context) {
    showModalBottomSheet(
      context: context,
      builder: (context) {
        return SafeArea(
          child: Wrap(
            children: [
              ListTile(
                leading: Icon(Icons.delete_outline),
                title: Text("Delete for me"),
                onTap: () {
                  Navigator.pop(context);
                  _deleteForMe();
                },
              ),
              if (canDelete() && !message.isDeleted && message.isMe)
                ListTile(
                  leading: Icon(Icons.delete),
                  title: Text("Delete for everyone"),
                  onTap: () {
                    Navigator.pop(context);
                    _deleteForEveryone();
                  },
                ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: EdgeInsets.all(12),
      padding: EdgeInsets.symmetric(vertical: 10),
      decoration: BoxDecoration(
        color: Colors.grey[900],
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (!message.isDeleted)
            _menuItem(Icons.reply, "Reply", () {
              Navigator.pop(context);
              onSwipeReply(message);
            }),
          if (!message.isDeleted)
            _menuItem(Icons.copy, "Copy", () {
              Navigator.pop(context);
              Clipboard.setData(ClipboardData(text: message.text));
            }),
          _menuItem(Icons.delete, "Delete", () {
            Navigator.pop(context);
            _showDeleteOptions(context);
          }),
        ],
      ),
    );
  }

  Widget _menuItem(IconData icon, String text, VoidCallback onTap) {
    return ListTile(
      leading: Icon(icon, color: Colors.white),
      title: Text(text, style: TextStyle(color: Colors.white)),
      onTap: onTap,
    );
  }
}
