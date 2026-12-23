package ng.howdy.xmppdroid

import org.jivesoftware.smack.packet.Message

class MucStanza(private val message: Message, private val myJid: String): Stanza(myJid) {
    fun isDeliveryReport(): Boolean {
        return super.isDeliveryReport(message)
    }
    fun isReadReport(): Boolean{
        return super.isReadReport(message)
    }
    fun isRetractMessage(): Boolean {
        return super.isRetractMessage(message)
    }
    fun getDeliveryReport():Map<String, String>{
        return super.getDeliveryReport(message)
    }
    fun getReadReport():Map<String, String>{
        return super.getReadReport(message)
    }
    fun getRetractId():Map<String, String>{
        return super.getRetractId(message)
    }

    fun getMessageDetails(): Map<String, Any>?{
        return if(message.body != null){
            val isMe = myJid.startsWith(message.from.toString().substringAfter("/"), ignoreCase = true)
            getMessageDetails(message, System.currentTimeMillis().toString(), message.from.asBareJid().toString(), isMe)
        }else{
            null
        }
    }
}