import 'dart:typed_data';

class Profile {
  final String? jid;
  final Uint8List? avatarBytes;

  Profile({required this.jid, required this.avatarBytes});
}
