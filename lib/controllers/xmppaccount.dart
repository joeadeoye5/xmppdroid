import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:xmppdroid/controllers/providers/chatprovider.dart';
import 'package:xmppdroid/controllers/database/dbhelper.dart';
import 'package:xmppdroid/controllers/providers/groupprovider.dart';
import 'package:xmppdroid/controllers/providers/messagestore.dart';
import 'package:xmppdroid/controllers/providers/profileprovider.dart';
import 'package:xmppdroid/controllers/providers/requestprovider.dart';
import 'package:xmppdroid/helper.dart';
import 'package:xmppdroid/models/connection.dart';
import 'package:xmppdroid/models/group.dart';
import 'package:xmppdroid/models/message.dart';
import 'package:xmppdroid/models/profile.dart';
import 'package:xmppdroid/models/xmppaccount.dart';
import 'package:xmppdroid/models/xmppcontact.dart';
import 'package:xmppdroid/xmppbridge.dart';

import '../globals.dart';

class XmppAccountLoader {
  final XmppAccount account;
  late MessageStore store;
  late MessageStore mProvider;
  late FriendRequestProvider frProvider;
  late ProfileProvider pProvider;
  late ChatProvider cProvider;
  late GroupProvider gProvider;

  List<Map<String, String?>> bufferedPresence = [];
  XmppAccountLoader({required this.account}) {
    store = MessageStore();
    frProvider = FriendRequestProvider();
    pProvider = ProfileProvider();
    cProvider = ChatProvider();
    gProvider = GroupProvider();
    mProvider = MessageStore();
    currentAccountLoader = this;

    //listen for events from this account
    XmppBridge.listenForEvents(eventCallback);
  }
  Future<bool> login() async {
    //This is called if no account already exist. On a fresh login
    return await XmppBridge.connect(account);
  }

  Future<void> tryLogin() async {
    //This is called if account already exist in shared preference. Old chats already visible while attempting login on background
    while (true) {
      bool success = await XmppBridge.connect(account);
      if (success) {
        //xmppLoggedIn = true;
        //update account page UI set status to green and enable inputs
        break;
      } else {
        await Future.delayed(const Duration(seconds: 10));
      }
    }
  }

  Future<void> init() async {
    WidgetsFlutterBinding.ensureInitialized();
    //print("Connected..........");

    //set online presence
    XmppBridge.sendPresence(account.status, account.mode);

    //initialize local database account
    if (!databaseInitialized) {
      await DatabaseHelper.instance.selectAccount(account.jid);
      databaseInitialized = true;
    }

    dynamic profile = await XmppBridge.getMyProfile();
    if (profile is Map) {
      pProvider.addProfile(
        Profile(jid: profile['jid'], avatarBytes: profile['avatar']),
      );
    }
    /*
    //simulate friend request :: REMOVE IT LATER
    await DatabaseHelper.instance.saveFriendRequest(
      account,
      'testuserdb3@xmpp.jp',
    );
    frProvider.addRequest("testuserdb3@xmpp.jp");
    */
    XmppBridge.getContact();

    XmppBridge.getGroups().then((value) async {
      //gProvider.groupList = value;
      //gProvider.doNotifyListeners();
      print("gotten groups...........${value.length}");

      groupsJoined = value.isNotEmpty;

      final Map<String, XmppGroup> groupMap = {
        for (var c in gProvider.groupList) c.jid: c,
      };
      bool gotNewGroup = false;
      for (XmppGroup group in value) {
        if (!groupMap.containsKey(group.jid)) {
          await DatabaseHelper.instance.insertGroup(group, null);
          gProvider.addGroup(group);
          gotNewGroup = true;
        }
      }
      if (gotNewGroup) {
        getMissedMUC(); //i need it
      }
    });
  }

  MessageStore getMessageStore() => store;
  FriendRequestProvider getFriendRequestProvider() => frProvider;
  ProfileProvider getProfileProvider() => pProvider;
  ChatProvider getChatListProvider() => cProvider;
  GroupProvider getGroupListProvider() => gProvider;
  MessageStore getMessageProvider() => mProvider;

  Future<void> eventCallback(MethodCall call) async {
    if (call.method == "new_message") {
      saveMessage(
        call.arguments['body'],
        call.arguments['from'],
        call.arguments['reply'],
        call.arguments['chat_id'],
        call.arguments['delay'],
        call.arguments['stanza_id'],
        call.arguments['to'],
        call.arguments['replace'],
        call.arguments["nickname"],
        call.arguments["is_me"],
        call.arguments["is_mam"],
      );
    }
    if (call.method == "new_muc") {
      /*
      saveMuc(
        GroupMessage(
          messageId: call.arguments["message_id"],
          msg: call.arguments["body"],
          from: call.arguments["from"],
          nickname: call.arguments["nickname"],
          //jid: call.arguments["jid"],
          isMe: currentAccountLoader!.account.jid.startsWith(
            call.arguments["nickname"],
          ),
          chatId: call.arguments["chat_id"],
          replyTo: call.arguments["reply"] == ""
              ? null
              : await DatabaseHelper.instance.getGroupMessage(
                  call.arguments['from'],
                  call.arguments["reply"],
                ),
          timestamp: call.arguments['timestamp'] == ""
              ? DateTime.now()
              : DateTime.fromMillisecondsSinceEpoch(
                  call.arguments['timestamp'],
                ),
        ),
      );
      */
    }
    if (call.method == "contact_list") {
      final Map<String, XmppContact> contactMap = {
        for (var c in contacts.contacts) c.jid: c,
      };
      for (dynamic contact in call.arguments) {
        if (!contactMap.containsKey(contact["jid"])) {
          contacts.add(
            XmppContact(
              jid: contact["jid"]!,
              name: contact["name"]!,
              mode: PresenceMode.unavailable,
            ),
          );
        } else {
          contactMap[contact['jid']]!.mode = PresenceMode.unavailable;
        }
      }
      contactsArrived = true;
      for (final p in bufferedPresence) {
        //gotten from presence_event
        contacts.contacts = contacts.contacts.map((c) {
          if (c.jid == p["jid"]) {
            PresenceMode mode = getPresenceMode(p["mode"]);
            c.mode = mode;
            c.status = p['status'] ?? c.status;
            return c;
            /*
            return XmppContact(
              jid: c.jid,
              name: c.name,
              mode: mode,
              status: c.status,
              avatarBytes: c.avatarBytes,
            );
            */
          }
          return c;
        }).toList();
      }
      bufferedPresence.clear();
      DatabaseHelper.instance.syncContacts();
    }
    if (call.method == "presence_event") {
      if (call.arguments["jid"] == account.jid) {
        PresenceMode mode = getPresenceMode(call.arguments["mode"]);
        account.mode = mode;
        account.status = call.arguments["status"] ?? account.status;
        pProvider.doNotifyListeners();
        return;
      }
      //print("updating: ${call.arguments["jid"]} with ${call.arguments["mode"]}",);
      if (contactsArrived) {
        contacts.contacts = contacts.contacts.map((c) {
          if (c.jid == call.arguments["jid"]) {
            PresenceMode mode = getPresenceMode(call.arguments["mode"]);
            c.mode = mode;
            c.status = call.arguments['status'];
            return c;
            /*
            return XmppContact(
              jid: c.jid,
              name: c.name,
              mode: mode,
              status: call.arguments["status"],
              avatarBytes: c.avatarBytes,
            );
            */
          }
          return c;
        }).toList();
        contacts.doNotifyListeners();
      } else {
        bufferedPresence.add({
          'jid': call.arguments['jid'],
          'mode': call.arguments['mode'],
          'status': call.arguments['status'],
        });
      }
    }
    if (call.method == "message_event") {
      updateMessageStatus(
        call.arguments['chat_id'],
        call.arguments['status'],
        call.arguments['from'],
      );
    }
    if (call.method == "new_friend_request") {
      await DatabaseHelper.instance.saveFriendRequest(account, call.arguments);
      frProvider.addRequest(call.arguments);
    }
    if (call.method == "connection_event") {
      XmppConnectionState state = Connection(state: call.arguments).getState();
      if (state == XmppConnectionState.authenticated) {
        if (!databaseInitialized) {
          await DatabaseHelper.instance.selectAccount(account.jid);
          databaseInitialized = true;
        }
        xmppLoggedIn = true;
        getMissedMUC();
        getArchivedMsg();
      } else {
        xmppLoggedIn = false;
      }
      store.doNotifyListeners();
      mProvider.doNotifyListeners();
      String event = call.arguments;
      print("Connection_STat3: $event");
    }
  }

  void getArchivedMsg() async {
    String? stanzaId = await DatabaseHelper.instance.getStanza('chat');
    XmppBridge.getArchivedMessage(stanzaId).then((archivedMessages) async {
      for (Message m in archivedMessages) {
        //if (archivedMessages.isNotEmpty) {
        await updateMessageInChatList(m, m.jid, cProvider);
        //}
      }
    });
  }

  /*
  void getArchivedMsg() async {
    String? stanzaId = await DatabaseHelper.instance.getStanza('chat');
    XmppBridge.getArchivedMessage(stanzaId).then((archivedMessages) async {
      for (Message message in archivedMessages) {
        if (message.insertFlag) {
          await updateMessageInChatList(message, message.jid, cProvider);
          if (currentChatScreenContact != null) {
            if (currentChatScreenContact == message.jid) {
              store.addMessage(message);
            }
          }
        } else {
          print("msg insert ignored......");
        }
      }
    });
  }
*/
  XmppGroup? getGroupFromProvider(String groupJid) {
    for (XmppGroup group in gProvider.groupList) {
      if (group.jid == groupJid) {
        return group;
      }
    }
    return null;
  }

  void getMissedMUC() {
    for (XmppGroup group in gProvider.groupList) {
      if (group.message == null) {
        XmppBridge.getGroupMessage(group.jid, null).then((groupMessages) {
          if (groupMessages.isNotEmpty) {
            updateMessageInGroupList(groupMessages.last, group.jid, gProvider);
          }
        });
      } else {
        XmppBridge.getGroupMessage(group.jid, group.stanzaId).then((
          groupMessages,
        ) {
          if (groupMessages.isNotEmpty) {
            updateMessageInGroupList(groupMessages.last, group.jid, gProvider);
          }
        });
      }
    }
  }

  /*
  void getMissedMUC() {
    for (XmppGroup group in gProvider.groupList) {
      if (group.message == null) {
        XmppBridge.getGroupMessage(group.jid, null).then((groupMessages) async {
          await listGroupChatItems(groupMessages, group, gProvider);
          groupMamLoaded = true;
        });
      } else {
        XmppBridge.getGroupMessage(group.jid, group.chatId).then((
          groupMessages,
        ) async {
          await listGroupChatItems(groupMessages, group, gProvider);
          groupMamLoaded = true;
        });
      }
    }
  }
*/
  void updateMessageStatus(String chatId, String status, String from) async {
    MessageStatus stat = MessageStatus.sent;
    if (status == 'read') {
      stat = MessageStatus.read;
    } else if (status == 'delivered') {
      stat = MessageStatus.delivered;
    } else if (status == 'retract') {
      await DatabaseHelper.instance.markMessageAsDeleted(from, chatId);

      if (currentChatScreenContact != null) {
        if (currentChatScreenContact == from) {
          store.markMessageAsDeleted(chatId);
        }
      }
      return;
    }
    await DatabaseHelper.instance.updateMessageStatus(stat.index, chatId, from);
    if (currentChatScreenContact != null) {
      if (currentChatScreenContact == from) {
        store.updateMessageStatus(chatId, stat);
      }
    }
  }

  /*
  void saveMuc(GroupMessage gm) async {
    bool didInsert = await DatabaseHelper.instance.insertGroupMessage(
      gm,
      gm.from,
    );
    if (didInsert) {
      await updateMessageInGroupList(gm, gm.from, gProvider);
      print("inserted.........(${gm.msg} to ${gm.from})");
    } else {
      print("ignored........");
    }
  }
*/
  void saveMessage(
    String body,
    String from,
    String reply,
    String chatId,
    String delay,
    String stanzaId,
    String to,
    String replaceId,
    String nickname,
    bool isMe,
    bool isMam,
  ) async {
    int stamp = 0;
    if (delay != "") {
      stamp = int.parse(delay);
    }

    //bool isMe = currentAccountLoader!.account.jid == from;
    String vfrom = isMe ? to : from;
    Message message = Message(
      id: chatId,
      jid: vfrom,
      stanzaId: stanzaId,
      nickname: nickname,
      text: body,
      isMe: isMe,
      status: isMe ? MessageStatus.read : MessageStatus.sent,
      time: stamp > 0
          ? DateTime.fromMillisecondsSinceEpoch(stamp)
          : DateTime.now(),
      replyTo: reply == ""
          ? null
          : await DatabaseHelper.instance.getMessage(vfrom, reply),
    );

    if (isMam) {
      //await DatabaseHelper.instance.updateMamTime(message);
      print("gotten mam stanza");
    }
    //print("gotten a stanza");
    bool didInsert = false;
    if (replaceId != "") {
      await DatabaseHelper.instance.updateMessage(
        message,
        isMe ? to : from,
        replaceId,
      );
      didInsert = true;
    } else {
      didInsert = await DatabaseHelper.instance.insertMessage(message, vfrom);
    }
    if (didInsert) {
      bool isMuc = false;
      for (XmppGroup g in gProvider.groupList) {
        if (g.jid == vfrom) {
          isMuc = true;
          break;
        }
      }
      if (isMuc) {
        if (!isMam) {
          await updateMessageInGroupList(message, vfrom, gProvider);
        }
        await DatabaseHelper.instance.insertStanza(stanzaId, 'muc');
      } else {
        if (!isMam) {
          print("updating message in chat list...");
          await updateMessageInChatList(message, vfrom, cProvider);
        }
        await DatabaseHelper.instance.insertStanza(stanzaId, 'chat');
      }
    }
    if (currentChatScreenContact != null) {
      if (currentChatScreenContact == from) {
        store.addMessage(message);
        XmppBridge.sendReadReceipt(from, chatId);
      }
    }
  }
}
