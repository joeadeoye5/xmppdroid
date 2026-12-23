import 'package:flutter/material.dart';
import 'package:xmppdroid/models/xmppcontact.dart';
import 'package:xmppdroid/views/widgets/contacttile.dart';
import 'package:xmppdroid/xmppbridge.dart';

import '../../globals.dart';

class ContactListPage extends StatefulWidget {
  const ContactListPage({super.key});

  @override
  _ContactListPageState createState() => _ContactListPageState();
}

class _ContactListPageState extends State<ContactListPage> {
  bool isSearching = false;
  TextEditingController searchController = TextEditingController();

  List<XmppContact> filteredContacts = [];

  @override
  void initState() {
    super.initState();

    contacts.contacts.sort((a, b) {
      final p = presencePriority(
        a.mode.name,
      ).compareTo(presencePriority(b.mode.name));

      if (p != 0) return p;

      return a.jid.toLowerCase().compareTo(b.jid.toLowerCase());
    });

    filteredContacts = contacts.contacts;
  }

  int presencePriority(String presence) {
    switch (presence) {
      case "available":
        return 0;
      case "away":
        return 1;
      case "xa":
        return 2;
      case "dnd":
        return 3;
      case "unavailable":
        return 4;
      default:
        return 5;
    }
  }

  void startSearch() {
    setState(() {
      isSearching = true;
    });
  }

  void stopSearch() {
    setState(() {
      isSearching = false;
      searchController.clear();
      filteredContacts = contacts.contacts;
    });
  }

  void onSearchChanged(String value) {
    final results = contacts.contacts.where((contact) {
      final name = contact.name.toLowerCase();
      final query = value.toLowerCase();

      return name.contains(query);
      //return name.contains(query) || contact["jid"].toLowerCase().contains(query); //DO THIS LATER (fiter by name or jid)
    }).toList();

    setState(() {
      filteredContacts = results;
    });
  }

  void showAddContactDialog(BuildContext context) {
    final jidController = TextEditingController();
    final nameController = TextEditingController();

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text("Add Contact"),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: jidController,
                decoration: InputDecoration(
                  labelText: "XMPP JID",
                  hintText: "user@server.com",
                ),
              ),
              SizedBox(height: 10),
              TextField(
                controller: nameController,
                decoration: InputDecoration(labelText: "Name"),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(context);
              },
              child: Text("Cancel"),
            ),
            ElevatedButton(
              onPressed: () async {
                final jid = jidController.text.trim();
                final name = nameController.text.trim();

                if (jid.isEmpty) return;

                showDialog(
                  context: context,
                  barrierDismissible: false,
                  builder: (_) => Center(child: CircularProgressIndicator()),
                );

                var nav = Navigator.of(context);
                var scaff = ScaffoldMessenger.of(context);
                String result = await XmppBridge.addContact(jid, name);
                nav.pop();
                scaff.showSnackBar(SnackBar(content: Text(result)));
              },
              child: Text("Add"),
            ),
          ],
        );
      },
    );
  }

  void handleMenuClick(String value, BuildContext context) {
    switch (value) {
      case "new_contact":
        showAddContactDialog(context);
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: isSearching
            ? TextField(
                controller: searchController,
                autofocus: true,
                onChanged: onSearchChanged,
                decoration: InputDecoration(
                  hintText: "Search contacts...",
                  hintStyle: TextStyle(color: Colors.white60),
                  border: InputBorder.none,
                  suffixIcon: IconButton(
                    icon: Icon(Icons.close),
                    color: Colors.white60,
                    onPressed: () {
                      searchController.clear();
                      onSearchChanged("");
                    },
                  ),
                ),
                style: TextStyle(fontSize: 18, color: Colors.white),
              )
            : Text("Select Contact"),
        leading: isSearching
            ? IconButton(icon: Icon(Icons.arrow_back), onPressed: stopSearch)
            : IconButton(
                icon: Icon(Icons.arrow_back),
                onPressed: () => Navigator.pop(context),
              ),
        actions: [
          if (!isSearching)
            IconButton(icon: Icon(Icons.search), onPressed: startSearch),
          PopupMenuButton<String>(
            onSelected: (value) {
              handleMenuClick(value, context);
            },
            itemBuilder: (context) => [
              PopupMenuItem(
                value: "new_contact",
                child: Row(
                  children: [
                    Icon(Icons.add, size: 20),
                    SizedBox(width: 10),
                    Text("New Contact"),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),

      body: ListView.separated(
        itemCount: filteredContacts.length,
        separatorBuilder: (_, __) => Divider(height: 1),
        itemBuilder: (context, index) {
          final contact = filteredContacts[index];

          return ContactTile(contact: contact);
        },
      ),
    );
  }
}
