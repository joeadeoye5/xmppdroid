package ng.howdy.xmppdroid

class StanzaModel(data: Map<String, Any>) {
    val chatId: String = data["chat_id"] as String
    val fromJid: String = data["from"] as String
    val body: String = data["body"] as String
}