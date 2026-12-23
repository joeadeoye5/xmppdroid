import 'package:flutter/material.dart';
import 'package:xmppdroid/controllers/database/dbhelper.dart';
import 'package:xmppdroid/views/widgets/grouptile.dart';

import '../../globals.dart';

class GroupListPage extends StatefulWidget {
  GroupListPage({super.key});

  @override
  _GroupListPage createState() => _GroupListPage();
}

class _GroupListPage extends State<GroupListPage> {
  final provider = currentAccountLoader!.getGroupListProvider();
  @override
  void initState() {
    super.initState();
    provider.addListener(onNotifyListener);
    //contacts.addListener(onContactsChanged);

    DatabaseHelper.instance.loadGroups().then((chats) {
      //
      /**
       * when chat is empty, call getGroups() only once
       * once groups are gotten, get their archived messages
       * when chat is not empty, no need to call getGroups() 
       * if the group messages are empty, get archive messages for the group that has no message
       * any group that has message, get archive from the last message chatId
       */
      if (chats.isNotEmpty) {
        provider.groupList = chats;
      }
      onNotifyListener();
    });
  }

  void onNotifyListener() {
    provider.groupList.sort((a, b) => b.timestamp.compareTo(a.timestamp));
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text("Groups"),
        actions: [
          IconButton(icon: Icon(Icons.search), onPressed: () {}),
          IconButton(icon: Icon(Icons.more_vert), onPressed: () {}),
        ],
      ),
      body: ListView.builder(
        itemCount: provider.groupList.length,
        itemBuilder: (context, index) {
          final group = provider.groupList[index];

          return GroupTile(group: group);
        },
      ),
    );
  }
}
