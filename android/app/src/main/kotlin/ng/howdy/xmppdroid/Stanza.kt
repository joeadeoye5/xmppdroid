package ng.howdy.xmppdroid

import android.util.Log
import org.jivesoftware.smack.packet.ExtensionElement
import org.jivesoftware.smack.packet.Message
import org.jivesoftware.smack.packet.StandardExtensionElement
import org.jivesoftware.smackx.carbons.packet.CarbonExtension
import org.jivesoftware.smackx.chat_markers.element.ChatMarkersElements.DisplayedExtension
import org.jivesoftware.smackx.chatstates.packet.ChatStateExtension
import org.jivesoftware.smackx.mam.element.MamElements
import org.jivesoftware.smackx.muc.packet.MUCUser
import org.jivesoftware.smackx.receipts.DeliveryReceipt
import org.jivesoftware.smackx.sid.element.OriginIdElement
import org.jivesoftware.smackx.sid.element.StanzaIdElement

abstract class Stanza(private val myJid: String){
    companion object {
        fun isMam(msg: Message): Boolean {
            return msg.getExtensionElement(
                MamElements.MamResultExtension.ELEMENT,
                MamElements.NAMESPACE
            ) as? MamElements.MamResultExtension != null
        }
        fun isMuc(msg: Message): Boolean {
            return msg.type == Message.Type.groupchat
        }
        fun from(message: Message, myJid: String): Stanza {
            return when {
                CarbonExtension.from(message) != null -> CarbonStanza(message, myJid)
                isMam(message) -> MamStanza(message, myJid)
                isMuc(message) -> MucStanza(message, myJid)
                else -> MessageStanza(message, myJid)
            }
        }
    }
    fun isDeliveryReport(stanza: Message): Boolean{
        return stanza.getExtensionElement(
            DeliveryReceipt.ELEMENT,
            DeliveryReceipt.NAMESPACE
        ) as? DeliveryReceipt != null
    }
    fun isReadReport(stanza: Message): Boolean {
        return stanza.getExtensionElement(
            DisplayedExtension.ELEMENT,
            DisplayedExtension.QNAME.namespaceURI
        ) as? DisplayedExtension != null
    }
    fun isRetractMessage(stanza: Message): Boolean {
        return stanza.getExtensionElement(
            "retract",
            "urn:xmpp:message-retract:1"
        ) as? StandardExtensionElement != null
    }
    fun isTyping(stanza: Message): Boolean{
        val ext = stanza.getExtension(
            ChatStateExtension.NAMESPACE
        ) as? ChatStateExtension

        return ext?.chatState?.name == "composing"
    }
    fun isChatMarker(stanza: Message): Boolean{
        return isDeliveryReport(stanza) or isReadReport(stanza) or isTyping(stanza)
    }
    fun getDeliveryReport(stanza: Message):Map<String, String>{
        val receipt = stanza.getExtensionElement(
            DeliveryReceipt.ELEMENT,
            DeliveryReceipt.NAMESPACE
        ) as DeliveryReceipt

        return mapOf(
            "chat_id" to receipt.id,
            "jid" to stanza.from.asBareJid().toString()
        )
    }
    fun getReadReport(stanza: Message):Map<String, String>{
        val displayed = stanza.getExtensionElement(
            DisplayedExtension.ELEMENT,
            DisplayedExtension.QNAME.namespaceURI
        ) as DisplayedExtension

        return mapOf(
            "chat_id" to displayed.id,
            "jid" to stanza.from.asBareJid().toString()
        )
    }
    fun getTyping(stanza: Message): String{
        return stanza.from.asBareJid().toString()
    }
    fun getChatId(msg: Message?): String {
        Log.d("MUC-ID", msg?.toXML().toString())
        return msg?.getExtensionElement(OriginIdElement.ELEMENT, OriginIdElement.NAMESPACE)
            ?.let { it as OriginIdElement }?.id
            ?: ""
    }
    fun getStanzaId(msg: Message?): String {
        return msg?.getExtensionElement(StanzaIdElement.ELEMENT, StanzaIdElement.NAMESPACE)
            ?.let { it as StanzaIdElement }?.id
            ?: ""
    }
    fun getMucUser(msg: Message?):String {
        val mucUser = msg?.getExtensionElement(
            "x",
            "http://jabber.org/protocol/muc#user"
        ) as? MUCUser

        return mucUser?.item?.jid?.asBareJid()?.toString() ?: ""
    }
    /*
    fun getDelay(msg: Message?): String {
        val delay = msg?.getExtensionElement(DelayInformation.ELEMENT, DelayInformation.NAMESPACE)
                as? DelayInformation
        return delay?.stamp?.time?.toString() ?: System.currentTimeMillis().toString()
    }
    */
    fun getFromJid(msg: Message?): String {
        return msg?.from?.asBareJid().toString()
    }
    fun getReplyId(msg: Message?): String {
        val replyExt: ExtensionElement? = msg?.getExtensionElement("reply", "urn:xmpp:reply:0")
        var replyToId: String? = null
        if (replyExt != null) {
            val xml = replyExt.toXML().toString()
            replyToId = Regex("id=['\"](.*?)['\"]")
                .find(xml)?.groupValues?.get(1)
        }
        return replyToId ?: ""
    }
    fun getReplaceId(msg: Message): String {
        val replaceExt: ExtensionElement? = msg.getExtensionElement("replace", "urn:xmpp:message-correct:0")
        var replaceWithId: String? = null

        if (replaceExt != null) {
            val xml = replaceExt.toXML().toString()
            replaceWithId = Regex("id=['\"](.*?)['\"]")
                .find(xml)?.groupValues?.get(1)
        }
        return replaceWithId ?: ""
    }
    fun getRetractId(msg: Message): Map<String, String> {
        val retract = msg.getExtensionElement(
            "retract",
            "urn:xmpp:message-retract:1"
        ) as StandardExtensionElement

        val targetId = retract.getAttributeValue("id")
        return mapOf(
            "chat_id" to targetId,
            "jid" to msg.from.asBareJid().toString()
        )
    }
    fun getMessageDetails(innerMessage: Message, delay: String, toJid: String, isMe: Boolean, isMam: Boolean = false): Map<String, Any>?{
        var actualMessage = innerMessage.body ?: return null
        if (actualMessage.startsWith("> ")) {
            val lines = actualMessage.lines()
            if (lines.size >= 2) {
                actualMessage = lines.drop(1).joinToString("\n").trim()
            }
        }
        return mapOf(
                "chat_id" to getChatId(innerMessage),
                "from" to getFromJid(innerMessage),
                "nickname" to innerMessage.from.toString().substringAfter("/"),
                "to" to toJid,
                "is_me" to isMe,
                "body" to actualMessage,
                "stanza_id" to getStanzaId(innerMessage),
                "reply" to getReplyId(innerMessage),
                "replace" to getReplaceId(innerMessage),
                "delay" to delay,
                "is_mam" to isMam
        )
    }
}