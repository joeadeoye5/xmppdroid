import 'package:flutter/material.dart';
import 'package:xmppdroid/controllers/friendrequest.dart';
import 'package:xmppdroid/controllers/providers/profileprovider.dart';
import 'package:xmppdroid/controllers/providers/requestprovider.dart';
import 'package:xmppdroid/globals.dart';
import 'package:xmppdroid/models/xmppcontact.dart';
import 'package:xmppdroid/xmppbridge.dart';

class FriendRequestPage extends StatefulWidget {
  const FriendRequestPage({super.key});

  @override
  _FriendRequestPage createState() => _FriendRequestPage();
}

class _FriendRequestPage extends State<FriendRequestPage> {
  final FriendRequestProvider provider = currentAccountLoader!
      .getFriendRequestProvider();
  final ProfileProvider profileProvider = currentAccountLoader!
      .getProfileProvider();
  late Friendrequest frController;
  @override
  void initState() {
    super.initState();
    frController = Friendrequest();
    frController.loadLocalRequests().then((value) {
      provider.requests = value;
      onNotifyListener();
    });
    provider.addListener(onNotifyListener);
    profileProvider.addListener(onNotifyListener);
  }

  void onNotifyListener() {
    setState(() {});
  }

  void showNameDialog(BuildContext context, String jid) {
    final TextEditingController nameController = TextEditingController();

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text(jid),
          content: SizedBox(
            height: 70,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Enter desired name:'),
                TextField(
                  controller: nameController,
                  decoration: const InputDecoration(hintText: 'Your name'),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () {
                String name = nameController.text.trim();
                Navigator.of(context).pop();
                var scaff = ScaffoldMessenger.of(context);
                provider.removeRequest(jid); //remove request from list
                XmppBridge.acceptRequest(jid, name).then((value) {
                  if (value) {
                    frController.removeRequest(
                      jid,
                      currentAccountLoader!.account,
                    );
                    contacts.add(
                      XmppContact(
                        jid: jid,
                        name: name,
                        mode: PresenceMode.unavailable,
                      ),
                    );
                  } else {
                    provider.addRequest(jid); //add it back
                    scaff.showSnackBar(
                      SnackBar(content: Text('Failed! Try again.')),
                    );
                  }
                });
              },
              child: const Text('Accept'),
            ),
          ],
        );
      },
    );
  }

  void showConfirmDialog(BuildContext context, String jid) {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Decline'),
          content: Text('Are you sure ($jid)?'),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
              },
              child: const Text('No'),
            ),
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
                var scaff = ScaffoldMessenger.of(context);
                provider.removeRequest(jid); //remove request from list
                XmppBridge.declineRequest(jid).then((value) {
                  if (value) {
                    frController.removeRequest(
                      jid,
                      currentAccountLoader!.account,
                    );
                  } else {
                    provider.addRequest(jid); //add it back
                    scaff.showSnackBar(
                      SnackBar(content: Text('Failed! Try again.')),
                    );
                  }
                });
              },
              child: const Text('Yes'),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text("Account"),
        actions: [IconButton(icon: Icon(Icons.more_vert), onPressed: () {})],
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 2,
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  // Profile Icon
                  profileProvider.profile == null
                      ? CircleAvatar(
                          radius: 40,
                          child: Icon(Icons.person, size: 40),
                        )
                      : profileProvider.profile!.avatarBytes == null
                      ? CircleAvatar(
                          radius: 40,
                          child: Icon(Icons.person, size: 40),
                        )
                      : Image.memory(
                          profileProvider.profile!.avatarBytes!,
                          width: 80,
                          height: 80,
                        ),

                  const SizedBox(height: 12),

                  // Profile jid
                  Text(
                    currentAccountLoader!.account.jid,
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.w600),
                  ),

                  const SizedBox(height: 8),

                  //Profile status
                  Text(
                    currentAccountLoader!.account.status,
                    style: TextStyle(fontSize: 16),
                  ),

                  const SizedBox(height: 8),

                  // Profile Mode with dot
                  ElevatedButton(
                    onPressed: () {},
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          width: 10,
                          height: 10,
                          decoration: BoxDecoration(
                            color:
                                currentAccountLoader!.account.mode ==
                                    PresenceMode.available
                                ? Colors.green
                                : currentAccountLoader!.account.mode ==
                                      PresenceMode.away
                                ? Colors.orange
                                : currentAccountLoader!.account.mode ==
                                      PresenceMode.dnd
                                ? Colors.deepOrange
                                : currentAccountLoader!.account.mode ==
                                      PresenceMode.xa
                                ? Colors.red
                                : Colors.grey, // change based on status
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          currentAccountLoader!.account.mode ==
                                  PresenceMode.available
                              ? "Online"
                              : currentAccountLoader!.account.mode ==
                                    PresenceMode.away
                              ? "Away"
                              : currentAccountLoader!.account.mode ==
                                    PresenceMode.dnd
                              ? "Do not disturb"
                              : currentAccountLoader!.account.mode ==
                                    PresenceMode.xa
                              ? "Busy"
                              : "Offline",
                          style: TextStyle(fontSize: 14),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          Text('Friend Requests:'),
          Expanded(
            flex: 4,
            child: provider.requests.isEmpty
                ? Center(child: Text('No new request'))
                : ListView.builder(
                    itemCount: provider.requests.length,
                    itemBuilder: (context, index) {
                      final jid = provider.requests[index];

                      return ListTile(
                        leading: CircleAvatar(child: Icon(Icons.person)),
                        title: Text(jid),

                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              icon: Icon(Icons.check, color: Colors.green),
                              onPressed: () => showNameDialog(context, jid),
                            ),
                            IconButton(
                              icon: Icon(Icons.close, color: Colors.red),
                              onPressed: () => showConfirmDialog(context, jid),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
