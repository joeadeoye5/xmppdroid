import 'package:xmppdroid/models/message.dart';

abstract class ChatItem {}

class MessageItem extends ChatItem {
  final Message message;
  MessageItem(this.message);
}

class MucItem extends ChatItem {
  final Message message;
  MucItem(this.message);
}

class DateHeaderItem extends ChatItem {
  final DateTime date;
  DateHeaderItem(this.date);
}
