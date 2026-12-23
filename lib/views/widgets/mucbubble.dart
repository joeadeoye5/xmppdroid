import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:xmppdroid/helper.dart';
import 'package:xmppdroid/models/message.dart';
import 'package:xmppdroid/models/xmppcontact.dart';

class MucBubble extends StatefulWidget {
  final Message message;
  final Function(Message) onSwipeReply;
  final bool isHighlighted;
  final Function(String) scrollToMessage;
  final String jid;

  const MucBubble({
    super.key,
    required this.message,
    required this.onSwipeReply,
    required this.isHighlighted,
    required this.scrollToMessage,
    required this.jid,
  });

  @override
  _MessageBubbleState createState() => _MessageBubbleState();
}

class _MessageBubbleState extends State<MucBubble> {
  double _dragOffset = 0.0;
  bool isSelected = false;
  XmppContact? _xmppContact;

  @override
  void initState() {
    super.initState();
    _xmppContact = getContactFromNicknameNullable(
      widget.message.nickname ?? "",
    );
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onLongPress: () {
        setState(() {
          isSelected = true;
        });
        /*
        _showMessageMenu(context, widget.message).then((_) {
          setState(() {
            isSelected = false;
          });
        });
        */
      },
      onHorizontalDragUpdate: (details) {
        setState(() {
          _dragOffset += details.delta.dx * 0.6;
          _dragOffset = _dragOffset.clamp(0, 100);
        });
      },
      onHorizontalDragEnd: (details) {
        //if (details.primaryVelocity! > 250) {
        if (_dragOffset > 80) {
          // swipe right
          HapticFeedback.mediumImpact();
          widget.onSwipeReply(widget.message);
        }
        setState(() {
          _dragOffset = 0;
        });
      },
      child: Container(
        decoration: BoxDecoration(
          color: widget.isHighlighted
              ? Colors.blueGrey.withValues(alpha: 0.3)
              : isSelected
              ? Colors.grey.withValues(alpha: 0.3)
              : Colors.transparent,
          //borderRadius: BorderRadius.circular(12),
        ),
        child: Stack(
          alignment: Alignment.centerLeft,
          children: [
            // 👇 Reply Icon (revealed while swiping)
            Positioned(
              left: 10,
              child: Builder(
                builder: (_) {
                  double progress = (_dragOffset / 80).clamp(0, 1);

                  return Transform.scale(
                    scale: 0.8 + (progress * 0.2),
                    child: Opacity(
                      opacity: progress,
                      child: Icon(Icons.reply, color: Colors.grey),
                    ),
                  );
                },
              ),
            ),

            // 💬 Sliding Bubble
            AnimatedContainer(
              duration: Duration(milliseconds: 150),
              transform: Matrix4.translationValues(_dragOffset, 0, 0),
              child: buildBubble(context),
            ),
          ],
        ),
      ),
    );
  }

  /*
  Future<void> _showMessageMenu(BuildContext context, Message message) {
    return showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (_) {
        return MessageMenu(
          parentContext: context,
          message: message,
          onSwipeReply: widget.onSwipeReply,
          jid: widget.jid,
        );
      },
    );
  }
*/
  Widget buildBubble(BuildContext context) {
    final isMe = widget.message.isMe;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    double pad = 70;

    if (widget.message.replyTo != null) {
      pad = 10;
    }
    if (!isMe) {
      pad = 55;
    }
    if (widget.message.isEdited) {
      pad = 90;
    }
    if (widget.message.text.length > 40) {
      pad = 10;
    }

    final screenWidth = MediaQuery.of(context).size.width;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 8),
      child: Row(
        //crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: isMe
            ? MainAxisAlignment.end
            : MainAxisAlignment.start,
        children: [
          // 👤 AVATAR (only for others)
          if (!isMe)
            Padding(
              padding: const EdgeInsets.only(right: 6),
              child: CircleAvatar(
                radius: 16,
                backgroundColor: _xmppContact != null
                    ? _xmppContact!.avatarBytes != null
                          ? null
                          : getColor(_xmppContact!.jid)
                    : getColor(widget.message.nickname ?? widget.message.jid),
                backgroundImage: _xmppContact != null
                    ? _xmppContact!.avatarBytes != null
                          ? MemoryImage(_xmppContact!.avatarBytes!)
                          : null
                    : null,
                child: _xmppContact != null
                    ? _xmppContact!.avatarBytes != null
                          ? null
                          : Text(
                              widget.message.nickname![0].toUpperCase(),
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                              ),
                            )
                    : Text(
                        widget.message.nickname![0].toUpperCase(),
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
              ),
            ),

          // 💬 MESSAGE COLUMN
          Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: isMe
                ? CrossAxisAlignment.end
                : CrossAxisAlignment.start,
            children: [
              // 🏷️ SENDER NAME (only for others)
              if (!isMe)
                Padding(
                  padding: const EdgeInsets.only(bottom: 2),
                  child: Text(
                    widget.message.nickname!,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                      color: _xmppContact == null
                          ? getColor(widget.message.nickname!)
                          : getColor(_xmppContact!.jid),
                    ),
                  ),
                ),

              // 💬 BUBBLE
              Stack(
                children: [
                  Container(
                    padding: EdgeInsets.only(
                      left: 10,
                      top: 6,
                      bottom: 6,
                      right: pad,
                    ),
                    constraints: BoxConstraints(
                      maxWidth: screenWidth > 350 ? 300 : 270,
                      minWidth: 100,
                    ),
                    decoration: BoxDecoration(
                      color: isMe
                          ? isDark
                                ? Color.fromARGB(255, 0, 65, 53)
                                : Color(0xFFDCF8C6)
                          : isDark
                          ? Color.fromARGB(255, 28, 28, 30)
                          : Colors.white,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // 🔁 REPLY
                        if (widget.message.replyTo != null)
                          GestureDetector(
                            onTap: () {
                              widget.scrollToMessage(
                                widget.message.replyTo!.id,
                              );
                            },
                            child: Container(
                              margin: EdgeInsets.only(bottom: 6),
                              padding: EdgeInsets.only(
                                left: 6,
                                top: 6,
                                bottom: 6,
                                right: 40,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.black12,
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Container(
                                    width: 4,
                                    height: 40,
                                    color: Colors.green,
                                  ),
                                  SizedBox(width: 8),
                                  Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        widget.message.replyTo!.isMe
                                            ? "You"
                                            : widget.message.replyTo!.nickname!,
                                        style: TextStyle(
                                          fontWeight: FontWeight.bold,
                                          fontSize: 12,
                                        ),
                                      ),
                                      Text(
                                        widget.message.replyTo!.text,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(fontSize: 12),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ),

                        // 📝 MESSAGE TEXT
                        Text(
                          widget.message.text,
                          style: TextStyle(fontSize: 15),
                        ),

                        SizedBox(height: 4),
                      ],
                    ),
                  ),
                  // ⏱️ TIME + STATUS
                  Positioned(
                    bottom: 2,
                    right: 2,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        if (widget.message.isEdited)
                          Text(
                            'Edited   ',
                            style: TextStyle(
                              fontSize: 10,
                              color: Colors.grey[600],
                              fontStyle: FontStyle.italic,
                            ),
                          ),
                        Text(
                          formatTime(widget.message.time),
                          style: TextStyle(
                            fontSize: 10,
                            color: Colors.grey[600],
                          ),
                        ),
                        SizedBox(width: 5),
                        if (isMe) buildStatusIcon(widget.message.status),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget buildStatusIcon(MessageStatus status) {
    switch (status) {
      case MessageStatus.sent:
        return Icon(Icons.check, size: 16, color: Colors.grey);
      case MessageStatus.delivered:
        return Icon(Icons.done_all, size: 16, color: Colors.grey);
      case MessageStatus.read:
        return Icon(Icons.done_all, size: 16, color: Colors.blue);
    }
  }
}
