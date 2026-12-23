package ng.howdy.xmppdroid

import org.jivesoftware.smack.packet.Message
import org.jivesoftware.smackx.delay.packet.DelayInformation
import org.jivesoftware.smackx.mam.element.MamElements

class MamStanza(private val message: Message, private val myJid: String): Stanza(myJid) {
    private var innerMessage: Message
    private lateinit var delayInformation: DelayInformation
    init {
        innerMessage = getInnerMessage()
    }
    fun isDeliveryReport(): Boolean {
        return super.isDeliveryReport(innerMessage)
    }
    fun isReadReport(): Boolean{
        return super.isReadReport(innerMessage)
    }
    fun isRetractMessage(): Boolean {
        return super.isRetractMessage(innerMessage)
    }
    fun getDeliveryReport():Map<String, String>{
        return super.getDeliveryReport(innerMessage)
    }
    fun getReadReport():Map<String, String>{
        return super.getReadReport(innerMessage)
    }
    fun getTo(): String{
        //check if innerMessage is MUC
        if(innerMessage.type == Message.Type.groupchat){
            return innerMessage.from.asBareJid().toString() //I can't send my own jid here, it will conflict flutter logic
        }
        return innerMessage.to.asBareJid().toString()
    }
    fun getIsMe(): Boolean{
        if(innerMessage.type == Message.Type.groupchat){
            return getMucUser(innerMessage) == myJid
        }
        return innerMessage.from.asBareJid().toString() == myJid
    }
    fun getMessageDetails(): Map<String, Any>?{
        return super.getMessageDetails(innerMessage, delayInformation.stamp.time.toString(), getTo(), getIsMe(), true)
    }
    fun getRetractId():Map<String, String>{
        return super.getRetractId(innerMessage)
    }
    private fun getInnerMessage(): Message {
        val mamExt = message.getExtensionElement(
            MamElements.MamResultExtension.ELEMENT,
            MamElements.NAMESPACE
        ) as MamElements.MamResultExtension
        delayInformation = mamExt.forwarded.delayInformation
        val forwarded = mamExt.forwarded.forwardedStanza
        //requireNotNull(forwarded) { "Invalid MAM message" }
        return forwarded
    }
}