import 'package:flutter/material.dart';
import 'package:xmppdroid/controllers/database/dbhelper.dart';
import 'package:xmppdroid/controllers/providers/chatprovider.dart';
import 'package:xmppdroid/controllers/providers/groupprovider.dart';
import 'package:xmppdroid/controllers/providers/requestprovider.dart';
import 'package:xmppdroid/models/chatlist.dart';
import 'package:xmppdroid/models/group.dart';
import 'package:xmppdroid/views/screens/chatlist.dart';
import 'package:xmppdroid/views/screens/grouplist.dart';
import 'package:xmppdroid/views/screens/requestlist.dart';

import '../../globals.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  _ChatHomePageState createState() => _ChatHomePageState();
}

class _ChatHomePageState extends State<HomePage> {
  int _currentIndex = 0;
  final FriendRequestProvider frProvider = currentAccountLoader!
      .getFriendRequestProvider();
  final ChatProvider cProvider = currentAccountLoader!.getChatListProvider();
  final GroupProvider gProvider = currentAccountLoader!.getGroupListProvider();
  final List<Widget> _pages = [
    ChatListPage(),
    GroupListPage(),
    FriendRequestPage(),
  ];

  @override
  void initState() {
    frProvider.addListener(onNotifyListeners);
    cProvider.addListener(onNotifyListeners);
    gProvider.addListener(onNotifyListeners);
    DatabaseHelper.instance.loadContacts();
    super.initState();
  }

  void onNotifyListeners() {
    setState(() {});
  }

  bool groupHasUnread() {
    int unread = 0;
    for (XmppGroup xg in gProvider.groupList) {
      unread += xg.unread;
    }
    return unread > 0;
  }

  int chatHasUnread() {
    int unread = 0;
    for (ChatList xg in cProvider.chatList) {
      unread += xg.unread;
    }
    return unread;
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      body: IndexedStack(index: _currentIndex, children: _pages),

      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        selectedItemColor: Theme.of(
          context,
        ).colorScheme.primary, //Color.fromARGB(255, 168, 53, 240),
        unselectedItemColor: Theme.of(context).hintColor, //Colors.grey,
        onTap: (index) {
          setState(() {
            _currentIndex = index;
          });
        },
        items: [
          BottomNavigationBarItem(
            icon: Stack(
              children: [
                SizedBox(width: 50, child: Icon(Icons.chat)),
                if (chatHasUnread() > 0)
                  Positioned(
                    right: 0,
                    top: 0,
                    child: CircleAvatar(
                      radius: 8,
                      backgroundColor: isDark
                          ? Color.fromARGB(255, 168, 53, 240)
                          : Color.fromARGB(255, 94, 24, 138),
                      child: Text(
                        chatHasUnread().toString(),
                        style: TextStyle(fontSize: 10, color: Colors.white),
                      ),
                    ),
                  ),
              ],
            ),
            label: "Chats",
          ),
          BottomNavigationBarItem(
            icon: Stack(
              children: [
                SizedBox(width: 50, child: Icon(Icons.group)),
                if (groupHasUnread())
                  Positioned(
                    right: 2,
                    top: 0,
                    child: CircleAvatar(
                      radius: 6,
                      backgroundColor: isDark
                          ? Color.fromARGB(255, 168, 53, 240)
                          : Color.fromARGB(255, 94, 24, 138),
                      child: Text(
                        '',
                        style: TextStyle(fontSize: 1, color: Colors.white),
                      ),
                    ),
                  ),
              ],
            ),
            label: "Groups",
          ),
          BottomNavigationBarItem(
            icon: Stack(
              children: [
                SizedBox(width: 50, child: Icon(Icons.settings)),
                frProvider.requests.isEmpty
                    ? SizedBox()
                    : Positioned(
                        right: 0,
                        top: 0,
                        child: CircleAvatar(
                          radius: 8,
                          backgroundColor: Color.fromARGB(255, 168, 53, 240),
                          child: Text(
                            frProvider.requests.length.toString(),
                            style: TextStyle(fontSize: 10, color: Colors.white),
                          ),
                        ),
                      ),
              ],
            ),
            label: "Account",
          ),
        ],
      ),
    );
  }
}
