package ng.howdy.xmppdroid

import org.jivesoftware.smack.packet.Message
import org.jivesoftware.smackx.carbons.packet.CarbonExtension

class CarbonStanza(private val message: Message, private val myJid: String): Stanza(myJid) {
    private var innerMessage: Message? = null
    init {
        innerMessage = getInnerMessage()
    }

    fun getMessageDetails(): Map<String, Any>?{
        return if(innerMessage != null){
            getMessageDetails(innerMessage!!,System.currentTimeMillis().toString(), innerMessage!!.to.asBareJid().toString(), true)
        }else{
            null
        }
    }
    private fun getInnerMessage(): Message? {
        val carbon = CarbonExtension.from(message)
        return if (carbon != null) {
            if(carbon.direction == CarbonExtension.Direction.sent){
                carbon.forwarded.forwardedStanza
            }else {
                null
            }
        }else {
            null
        }
    }
}