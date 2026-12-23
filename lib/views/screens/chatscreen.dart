import 'dart:math';

import 'package:emoji_picker_flutter/emoji_picker_flutter.dart';
import 'package:flutter/material.dart';
import 'package:sticky_headers/sticky_headers/widget.dart';
import 'package:xmppdroid/controllers/chat.dart';
import 'package:xmppdroid/controllers/providers/chatprovider.dart';
import 'package:xmppdroid/controllers/providers/messagestore.dart';
import 'package:xmppdroid/helper.dart';
import 'package:xmppdroid/models/chatitem.dart';
import 'package:xmppdroid/models/message.dart';
import 'package:xmppdroid/models/xmppcontact.dart';
import 'package:xmppdroid/views/widgets/dateseparator.dart';
import 'package:xmppdroid/views/widgets/message_bubble.dart';
import 'package:xmppdroid/xmppbridge.dart';

import '../../globals.dart';

class ChatScreen extends StatefulWidget {
  final String jid; // XMPP JID of the contact

  const ChatScreen({super.key, required this.jid});

  @override
  _ChatScreenState createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> with WidgetsBindingObserver {
  late XmppContact contact;
  //List<Message> messages = [];
  final MessageStore store = currentAccountLoader!.getMessageStore();
  final ChatProvider cProvider = currentAccountLoader!.getChatListProvider();
  late Chat chatController;
  TextEditingController controller = TextEditingController();
  final FocusNode _focusNode = FocusNode();
  bool _showEmoji = false;
  final ScrollController _scrollController = ScrollController();
  String? highlightedMessageId;
  bool _keyboardOpen = false;
  final _controller = ScrollController();
  Message? replyingTo;
  final random = Random();
  bool _hasText = false;

  @override
  void initState() {
    super.initState();
    contact = getContactFromJID(widget.jid);
    chatController = Chat(jid: contact);
    chatController.loadLocalMessages().then((value) {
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

    currentChatScreenContact = contact.jid;
    XmppBridge.setCurrentChatScreenJid(contact.jid);
    store.addListener(_onMessagesUpdated);
    chatController.sendReadReceipts(contact, cProvider.chatList).then((
      chatList,
    ) {
      cProvider.chatList = chatList;
    });
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    store.removeListener(_onMessagesUpdated);
    controller.dispose();
    WidgetsBinding.instance.removeObserver(this);
    currentChatScreenContact = null;
    XmppBridge.setCurrentChatScreenJid(null);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      cProvider.doNotifyListeners();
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
      stanzaId: "",
      jid: contact.jid,
      text: text,
      isMe: true,
      time: DateTime.now(),
      status: MessageStatus.sent,
      replyTo: replyingTo,
    );
    // Send via XMPP
    XmppBridge.sendMessage(contact.jid, message);

    //save it locally
    chatController.saveMessageLocal(message);
    updateMessageInChatList(message, contact.jid, cProvider);

    setState(() {
      store.messages.add(message);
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

  @override
  Widget build(BuildContext context) {
    final chatItems = chatController.buildChatItems(store.messages);
    final groupedMessages = chatController.groupMessagesByDate(chatItems);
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
                          } else if (m is MessageItem) {
                            messageKeys.putIfAbsent(
                              m.message.id,
                              () => GlobalKey(),
                            );
                            return Container(
                              key: messageKeys[m.message.id],

                              child: MessageBubble(
                                jid: widget.jid,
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
          buildAvatar(contact.jid, contact.avatarBytes, 18),
        ],
      ),
      titleSpacing: 5,
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(contact.name, style: TextStyle(fontSize: 16)),
          Text(
            xmppLoggedIn
                ? contact.mode != PresenceMode.available
                      ? getPresenceModeString(contact.mode.name)
                      : contact.status ?? '🟢 Online'
                : 'connecting...',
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
