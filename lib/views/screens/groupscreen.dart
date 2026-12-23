import 'dart:math';

import 'package:emoji_picker_flutter/emoji_picker_flutter.dart';
import 'package:flutter/material.dart';
import 'package:sticky_headers/sticky_headers/widget.dart';
import 'package:xmppdroid/controllers/database/dbhelper.dart';
import 'package:xmppdroid/controllers/providers/groupprovider.dart';
import 'package:xmppdroid/controllers/providers/messagestore.dart';
import 'package:xmppdroid/helper.dart';
import 'package:xmppdroid/models/chatitem.dart';
import 'package:xmppdroid/models/group.dart';
import 'package:xmppdroid/models/message.dart';
import 'package:xmppdroid/views/widgets/dateseparator.dart';
import 'package:xmppdroid/views/widgets/mucbubble.dart';
import 'package:xmppdroid/xmppbridge.dart';

import '../../globals.dart';

class GroupScreen extends StatefulWidget {
  final XmppGroup _group; // XMPP JID of the contact

  const GroupScreen({super.key, required this._group});

  @override
  _ChatScreenState createState() => _ChatScreenState();
}

class _ChatScreenState extends State<GroupScreen> with WidgetsBindingObserver {
  //late XmppContact contact;
  //List<Message> messages = [];
  final MessageStore store = currentAccountLoader!.getMessageProvider();
  final GroupProvider gProvider = currentAccountLoader!.getGroupListProvider();
  //late Chat chatController;
  TextEditingController controller = TextEditingController();
  final FocusNode _focusNode = FocusNode();
  bool _showEmoji = false;
  final ScrollController _scrollController = ScrollController();
  final _controller = ScrollController();
  String? highlightedMessageId;
  bool _keyboardOpen = false;
  bool _hasText = false;

  Message? replyingTo;
  final random = Random();

  @override
  void initState() {
    super.initState();
    //contact = getContactFromJID(widget.jid);
    //chatController = Chat(jid: contact);
    DatabaseHelper.instance.getMessages(widget._group.jid).then((value) {
      store.messages = value;
      _onMessagesUpdated();
      WidgetsBinding.instance.addPostFrameCallback((_) {
        jumpToBottom();
      });
    });
    controller.addListener(() {
      setState(() {
        _hasText = controller.text.trim().isNotEmpty;
      });
    });
    currentChatScreenContact = widget._group.jid;
    XmppBridge.setCurrentChatScreenJid(widget._group.jid);
    store.addListener(_onMessagesUpdated);

    WidgetsBinding.instance.addObserver(this);
  }

  Future<List<XmppGroup>> resetUnreadCount(XmppGroup contact) async {
    await DatabaseHelper.instance.resetUnread(contact.jid);
    return gProvider.groupList.map((cl) {
      if (cl.jid == contact.jid) {
        cl.unread = 0;
        return cl;
      }
      return cl;
    }).toList();
  }

  @override
  void dispose() {
    store.removeListener(_onMessagesUpdated);
    controller.dispose();
    WidgetsBinding.instance.removeObserver(this);
    currentChatScreenContact = null;
    XmppBridge.setCurrentChatScreenJid(null);
    resetUnreadCount(widget._group).then((groupList) {
      gProvider.groupList = groupList;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      gProvider.doNotifyListeners();
    });
    super.dispose();
  }

  @override
  void didChangeMetrics() {
    final bottomInset = WidgetsBinding.instance.window.viewInsets.bottom;
    final isOpen = bottomInset > 0;

    if (isOpen && !_keyboardOpen) {
      _keyboardOpen = true;

      Future.delayed(Duration(milliseconds: 300)).then((_) {
        jumpToBottom();
      });
    } else if (!isOpen) {
      _keyboardOpen = false;
    }
  }

  void _toggleEmoji() {
    if (_showEmoji) {
      _focusNode.requestFocus(); // show keyboard
    } else {
      _focusNode.unfocus(); // hide keyboard
    }

    setState(() {
      _showEmoji = !_showEmoji;
    });
  }

  void scrollToBottom() {
    if (_scrollController.hasClients) {
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
    }
  }

  void jumpToBottom() {
    if (_scrollController.hasClients) {
      _scrollController.jumpTo(_scrollController.position.maxScrollExtent);
    }
  }

  bool isNearBottom() {
    if (!_scrollController.hasClients) return true;

    final maxScroll = _scrollController.position.maxScrollExtent;
    final currentScroll = _scrollController.position.pixels;

    return (maxScroll - currentScroll) < 100;
  }

  void sendMessage() {
    String text = controller.text.trim();
    if (text.isEmpty) return;

    Message message = Message(
      id: generateMessageId(),
      jid: widget._group.jid,
      stanzaId: "",
      text: text,
      isMe: true,
      time: DateTime.now(),
      status: MessageStatus.sent,
      replyTo: replyingTo,
      nickname: currentAccountLoader!.account.jid.substring(
        0,
        currentAccountLoader!.account.jid.indexOf('@'),
      ),
      //jid: currentAccountLoader!.account.jid,
      //from: currentAccountLoader!.account.jid,
    );
    // Send via XMPP
    XmppBridge.sendMuc(widget._group.jid, message);

    //save it locally
    //chatController.saveMessageLocal(message);
    //updateMessageInChatList(message, contact.jid, cProvider);

    setState(() {
      //store.messages.add(message);
      replyingTo = null;
    });
    controller.clear();
    //if (isNearBottom()) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      scrollToBottom();
    });
    //}
  }

  void _onMessagesUpdated() {
    setState(() {});
    Future.delayed(Duration(milliseconds: 100)).then((_) {
      scrollToBottom();
    });
  }

  void scrollToMessage(String messageId) {
    final key = messageKeys[messageId];

    if (key != null && key.currentContext != null) {
      setState(() {
        highlightedMessageId = messageId;
      });
      Scrollable.ensureVisible(
        key.currentContext!,
        duration: Duration(milliseconds: 300),
        curve: Curves.easeInOut,
        alignment: 0.5, // center it nicely
      );
      Future.delayed(Duration(milliseconds: 500), () {
        setState(() {
          highlightedMessageId = null;
        });
      });
    }
  }

  List<ChatItem> buildChatItems(List<Message> messages) {
    List<ChatItem> items = [];

    DateTime? lastDate;

    for (var msg in messages) {
      final msgDate = DateTime(msg.time.year, msg.time.month, msg.time.day);

      if (lastDate == null || msgDate != lastDate) {
        items.add(DateHeaderItem(msgDate));
        lastDate = msgDate;
      }

      items.add(MucItem(msg));
    }

    return items;
  }

  Map<DateTime, List<ChatItem>> groupMessagesByDate(List<ChatItem> messages) {
    Map<DateTime, List<ChatItem>> grouped = {};

    for (var msg in messages) {
      if (msg is MucItem) {
        final date = DateTime(
          msg.message.time.year,
          msg.message.time.month,
          msg.message.time.day,
        );

        if (!grouped.containsKey(date)) {
          grouped[date] = [];
        }

        grouped[date]!.add(msg);
      }
    }

    return grouped;
  }

  @override
  Widget build(BuildContext context) {
    final chatItems = buildChatItems(store.messages);
    final groupedMessages = groupMessagesByDate(chatItems);
    final dates = groupedMessages.keys.toList();
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return PopScope(
      canPop: !_showEmoji,
      child: Scaffold(
        appBar: buildChatAppBar(),
        body: Container(
          decoration: BoxDecoration(
            image: DecorationImage(
              image: AssetImage(
                isDark
                    ? "assets/images/chat_bg_dark.png"
                    : "assets/images/chat_bg.png",
              ),
              fit: BoxFit.cover,
            ),
          ),
          child: Column(
            children: [
              Expanded(
                child: ListView.builder(
                  controller: _scrollController,
                  itemCount: dates.length,
                  itemBuilder: (context, index) {
                    final date = dates[index];
                    final msgs = groupedMessages[date]!;

                    return StickyHeader(
                      header: DateSeparator(date: date),
                      content: Column(
                        children: msgs.map((m) {
                          //return MessageBubble(message: m);
                          if (m is DateHeaderItem) {
                            return DateSeparator(date: m.date);
                          } else if (m is MucItem) {
                            messageKeys.putIfAbsent(
                              m.message.id,
                              () => GlobalKey(),
                            );
                            return Container(
                              key: messageKeys[m.message.id],

                              child: MucBubble(
                                jid: widget._group.jid,
                                message: m.message,
                                onSwipeReply: onSwipeReply,
                                isHighlighted:
                                    m.message.id == highlightedMessageId,
                                scrollToMessage: scrollToMessage,
                              ),
                            );
                          }
                          return SizedBox();
                        }).toList(),
                      ),
                    );
                  },
                ),
              ),
              buildReplyPreview(isDark),
              //buildInputBar(),
              Opacity(
                opacity: xmppLoggedIn ? 1 : 0.5,
                child: AbsorbPointer(
                  absorbing: !xmppLoggedIn,
                  child: buildInputBar(isDark),
                ),
              ),
            ],
          ),
        ),
      ),

      onPopInvokedWithResult: (didPop, result) {
        if (_showEmoji) {
          setState(() {
            _showEmoji = false; // close emoji picker
          });
        }
      },
    );
  }

  void onSwipeReply(Message message) {
    setState(() {
      replyingTo = message;
    });
  }

  Widget buildReplyPreview(bool isDark) {
    if (replyingTo == null) return SizedBox();

    return Container(
      padding: EdgeInsets.all(8),
      margin: EdgeInsets.symmetric(horizontal: 8),
      decoration: BoxDecoration(
        color: isDark ? Color.fromARGB(255, 28, 28, 30) : Colors.grey[200],
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          Container(width: 4, height: 40, color: Colors.green),
          SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  replyingTo!.isMe ? "You" : "Contact",
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                Text(
                  replyingTo!.text,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          IconButton(
            icon: Icon(Icons.close),
            onPressed: () {
              setState(() {
                replyingTo = null;
              });
            },
          ),
        ],
      ),
    );
  }

  Widget buildInputBar(bool isDark) {
    return SafeArea(
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        child: Column(
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Expanded(
                  child: Container(
                    padding: EdgeInsets.symmetric(horizontal: 12),
                    decoration: BoxDecoration(
                      color: isDark
                          ? Color.fromARGB(255, 28, 28, 30)
                          : Colors.white,
                      borderRadius: BorderRadius.circular(30),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        IconButton(
                          icon: _showEmoji
                              ? Icon(Icons.keyboard_alt_outlined)
                              : Icon(Icons.emoji_emotions_outlined),
                          onPressed: _toggleEmoji,
                        ),
                        Expanded(
                          child: Scrollbar(
                            controller: _controller,
                            thumbVisibility: false,
                            child: TextField(
                              minLines: 1,
                              maxLines: 10,
                              keyboardType: TextInputType.multiline,
                              scrollController: _controller,
                              controller: controller,
                              focusNode: _focusNode,
                              onTap: () {
                                setState(() {
                                  _showEmoji = false; // hide emoji when typing
                                });
                              },
                              decoration: InputDecoration(
                                hintText: "Message",
                                border: InputBorder.none,
                              ),
                            ),
                          ),
                        ),
                        IconButton(
                          icon: Icon(Icons.attach_file),
                          onPressed: () {
                            // open file picker
                          },
                        ),
                        if (!_hasText)
                          IconButton(
                            icon: Icon(Icons.camera_alt),
                            onPressed: () {
                              // open camera
                            },
                          ),
                      ],
                    ),
                  ),
                ),
                SizedBox(width: 6),
                CircleAvatar(
                  radius: 24,
                  backgroundColor: isDark ? Colors.white : Colors.green,
                  child: IconButton(
                    icon: Icon(
                      Icons.send_rounded,
                      size: 20,
                      color: isDark ? Colors.black : Colors.white,
                    ),
                    onPressed: sendMessage,
                  ),
                ),
              ],
            ),
            SizedBox(height: 6),
            // 👇 Emoji Picker
            _showEmoji ? _buildEmojiPicker(isDark) : SizedBox(),
          ],
        ),
      ),
    );
  }

  AppBar buildChatAppBar() {
    return AppBar(
      leadingWidth: 90,
      leading: Row(
        children: [
          IconButton(
            icon: Icon(Icons.arrow_back),
            onPressed: () => Navigator.pop(context),
          ),
          SizedBox(width: 4),
          buildAvatar(widget._group.jid, widget._group.avatarBytes, 18),
        ],
      ),
      titleSpacing: 5,
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(widget._group.name, style: TextStyle(fontSize: 16)),
          Text(
            xmppLoggedIn ? '' : 'connecting...',
            style: TextStyle(fontSize: 12),
          ),
        ],
      ),
      actions: [
        IconButton(icon: Icon(Icons.videocam), onPressed: () {}),
        IconButton(icon: Icon(Icons.call), onPressed: () {}),
        IconButton(icon: Icon(Icons.more_vert), onPressed: () {}),
      ],
    );
  }

  Widget _buildEmojiPicker(bool isDark) {
    return SizedBox(
      height: 300,
      width: MediaQuery.of(context).size.width,
      child: Offstage(
        offstage: !_showEmoji,
        child: EmojiPicker(
          onEmojiSelected: (category, emoji) {
            controller.text += emoji.emoji;
            controller.selection = TextSelection.fromPosition(
              TextPosition(offset: controller.text.length),
            );
          },

          config: Config(
            height: 256,
            checkPlatformCompatibility: true,
            viewOrderConfig: const ViewOrderConfig(
              top: EmojiPickerItem.searchBar,
              middle: EmojiPickerItem.emojiView,
              bottom: EmojiPickerItem.categoryBar,
            ),
            //emojiTextStyle: _textStyle,
            emojiViewConfig: EmojiViewConfig(
              backgroundColor: isDark ? Colors.black : Colors.white,
              noRecents: Text(
                'No Recents',
                style: TextStyle(fontSize: 20),
                textAlign: TextAlign.center,
              ),
            ),
            skinToneConfig: const SkinToneConfig(),
            categoryViewConfig: CategoryViewConfig(
              backgroundColor: isDark
                  ? Color.fromARGB(255, 28, 28, 30)
                  : Colors.white,
              dividerColor: Colors.white,
              indicatorColor: Colors.blue,
              iconColorSelected: isDark ? Colors.grey[200]! : Colors.black,
              iconColor: isDark ? Colors.grey[500]! : Colors.grey,
              categoryIcons: const CategoryIcons(
                recentIcon: Icons.access_time_outlined,
                smileyIcon: Icons.emoji_emotions_outlined,
                animalIcon: Icons.cruelty_free_outlined,
                foodIcon: Icons.coffee_outlined,
                activityIcon: Icons.sports_soccer_outlined,
                travelIcon: Icons.directions_car_filled_outlined,
                objectIcon: Icons.lightbulb_outline,
                symbolIcon: Icons.emoji_symbols_outlined,
                flagIcon: Icons.flag_outlined,
              ),
            ),
            bottomActionBarConfig: BottomActionBarConfig(
              backgroundColor: isDark
                  ? Color.fromARGB(255, 28, 28, 30)
                  : Colors.white,
              buttonColor: isDark
                  ? Color.fromARGB(255, 28, 28, 30)
                  : Colors.white,
              buttonIconColor: Colors.grey,
            ),
            searchViewConfig: SearchViewConfig(
              backgroundColor: isDark
                  ? Color.fromARGB(255, 28, 28, 30)
                  : Colors.white,
              buttonIconColor: Colors.grey[400]!,
            ),
          ),
        ),
      ),
    );
  }
}
