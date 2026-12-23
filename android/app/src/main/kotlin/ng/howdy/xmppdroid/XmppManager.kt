package ng.howdy.xmppdroid

import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.graphics.BitmapFactory
import android.os.Handler
import android.os.Looper
import android.util.Log
import androidx.core.app.NotificationCompat
import io.flutter.plugin.common.MethodChannel
import org.jivesoftware.smack.AbstractXMPPConnection
import org.jivesoftware.smack.ConnectionConfiguration
import org.jivesoftware.smack.ConnectionListener
import org.jivesoftware.smack.ReconnectionManager
import org.jivesoftware.smack.XMPPConnection
import org.jivesoftware.smack.chat2.ChatManager
import org.jivesoftware.smack.filter.StanzaTypeFilter
import org.jivesoftware.smack.packet.ExtensionElement
import org.jivesoftware.smack.packet.Message
import org.jivesoftware.smack.packet.MessageBuilder
import org.jivesoftware.smack.packet.Presence
import org.jivesoftware.smack.packet.PresenceBuilder
import org.jivesoftware.smack.packet.StandardExtensionElement
import org.jivesoftware.smack.packet.XmlEnvironment
import org.jivesoftware.smack.roster.Roster
import org.jivesoftware.smack.roster.RosterListener
import org.jivesoftware.smack.tcp.XMPPTCPConnection
import org.jivesoftware.smack.tcp.XMPPTCPConnectionConfiguration
import org.jivesoftware.smack.util.XmlStringBuilder
import org.jivesoftware.smackx.bookmarks.BookmarkManager
import org.jivesoftware.smackx.bookmarks.BookmarkedConference
import org.jivesoftware.smackx.carbons.CarbonManager
import org.jivesoftware.smackx.chat_markers.element.ChatMarkersElements
import org.jivesoftware.smackx.delay.packet.DelayInformation
import org.jivesoftware.smackx.mam.MamManager
import org.jivesoftware.smackx.muc.MultiUserChatManager
import org.jivesoftware.smackx.muc.packet.MUCUser
import org.jivesoftware.smackx.ping.PingManager
import org.jivesoftware.smackx.receipts.DeliveryReceiptManager
import org.jivesoftware.smackx.receipts.DeliveryReceiptRequest
import org.jivesoftware.smackx.sid.element.OriginIdElement
import org.jivesoftware.smackx.sid.element.StanzaIdElement
import org.jivesoftware.smackx.vcardtemp.VCardManager
import org.jxmpp.jid.EntityBareJid
import org.jxmpp.jid.Jid
import org.jxmpp.jid.impl.JidCreate
import org.jxmpp.jid.parts.Resourcepart
import java.util.UUID

class XmppManager(private val context: XmppService) {
    //var methodChannel = channel
    private var connection: AbstractXMPPConnection? = null

    fun showNotification(sender: String, message: String) {
        val intent = Intent(context, MainActivity::class.java)

        val pendingIntent = PendingIntent.getActivity(
            context,
            0,
            intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )
        val notification = NotificationCompat.Builder(context, "xmpp_messages")
            .setContentTitle(sender)
            .setContentText(message)
            .setSmallIcon(R.drawable.ic_notification) // replace later
            .setLargeIcon(
                BitmapFactory.decodeResource(context.resources, R.mipmap.ic_launcher)
            )
            .setPriority(NotificationCompat.PRIORITY_HIGH)
            .setAutoCancel(true)
            .setContentIntent(pendingIntent)
            .build()

        val manager = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager

        manager.notify(System.currentTimeMillis().toInt(), notification)
    }

    fun setupConnectionListener() {
        connection?.addConnectionListener(object : ConnectionListener {

            override fun connected(connection: XMPPConnection?) {
                sendConnectionEvent("connected")
            }

            override fun authenticated(connection: XMPPConnection?, resumed: Boolean) {
                sendConnectionEvent("authenticated")
            }

            override fun connectionClosed() {
                sendConnectionEvent("Disconnected.")
            }

            override fun connecting(connection: XMPPConnection) {
                sendConnectionEvent("Connecting...")
            }
        })
    }

    fun parseMucMessage(msg: Message): Map<String, Any>?{
        var body: String? = msg.body
        val stanzaIdExt = msg.getExtensionElement(StanzaIdElement.ELEMENT, StanzaIdElement.NAMESPACE)
                as? StanzaIdElement

        val archiveId = stanzaIdExt?.id

        val from = msg.from.toString()

        val replaceExt: ExtensionElement? = msg.getExtensionElement("replace", "urn:xmpp:message-correct:0")
        var replaceWithId: String? = null

        if (replaceExt != null) {
            val xml = replaceExt.toXML().toString()
            replaceWithId = Regex("id=['\"](.*?)['\"]")
                .find(xml)?.groupValues?.get(1)
        }

        val replyExt: ExtensionElement? = msg.getExtensionElement("reply", "urn:xmpp:reply:0")
        var replyToId: String? = null

        if (replyExt != null) {
            val xml = replyExt.toXML().toString()
            replyToId = Regex("id=['\"](.*?)['\"]")
                .find(xml)?.groupValues?.get(1)
        }

        val retract: ExtensionElement? = msg.getExtensionElement(
            "retract",
            "urn:xmpp:message-retract:1"
        )
        var retractId: String? = null
        if (retract != null) {
            val xml = retract.toXML().toString()
            retractId = Regex("id=['\"](.*?)['\"]")
                .find(xml)?.groupValues?.get(1)
        }


        if(body != null) {
            if (body.startsWith("> ")) {
                val lines = body.lines()
                if (lines.size >= 2) {
                    body = lines.drop(1).joinToString("\n").trim()
                }
            }
        }
        /*
        val delay = msg.getExtensionElement(
            "delay",
            "urn:xmpp:delay"
        ) as? DelayInformation
        val timestamp = (delay?.stamp?.time?.toString() ?: "")
        */
        if(body != null){
            //Log.d("MUC", "body is not null $body")
            val frm = from.substring(from.lastIndexOf("/") + 1)
            val mucUser = msg.getExtensionElement(
                "x",
                "http://jabber.org/protocol/muc#user"
            ) as? MUCUser

            val realJid: String? = mucUser?.item?.jid?.asBareJid()?.toString()

            return mapOf(
                "chat_id" to msg.stanzaId,
                "from" to from.substring(0, from.lastIndexOf("/")),
                "nickname" to frm,
                "muc_user" to (realJid ?: ""),
                "body" to body,
                "stanza_id" to (archiveId ?: msg.stanzaId),
                "reply" to (replyToId ?: ""),
                "replace" to (replaceWithId ?: ""),
                "retract" to (retractId ?: "")
            )
        }

        return null
    }

    fun getGroupMessages(jid: String, msgId: String?): List<Map<String, Any>> {
        val muc = MultiUserChatManager.getInstanceFor(connection)
            .getMultiUserChat(JidCreate.entityBareFrom(jid))
        val mamManager = MamManager.getInstanceFor(muc)
        val isSupported = mamManager.isSupported
        if(isSupported){
            val queryArgBuilder = MamManager.MamQueryArgs.builder()
            if(msgId == null){
                queryArgBuilder.setResultPageSize(50)
                queryArgBuilder.queryLastPage()
            }else{
                queryArgBuilder.afterUid(msgId)
                Log.d("MUC", "AfterUID $msgId")
            }

            //queryArgBuilder.afterUid("1764019393266592")
            val mamQuery = mamManager.queryArchive(
                queryArgBuilder.build()
            )

            val messages = mamQuery.messages
            Log.d("MUC", "ARCHIVE QUERIED ${messages.size}")
            val data = mutableListOf<Map<String, Any>>()

            for (msg in messages) {
                val d = parseMucMessage(msg)
                if(d != null){
                    data.add(d)
                }
            }
            return data
        }else{
            return emptyList()
        }
    }
    fun sendConnectionEvent(message: String) {
        Handler(Looper.getMainLooper()).post {
            ServiceBridge.methodChannel.invokeMethod("connection_event", message)
        }
    }

    fun sendMessageEvent(message: Map<String, String>) {
        Handler(Looper.getMainLooper()).post {
            ServiceBridge.methodChannel.invokeMethod("message_event", message)
        }
    }
    fun parseMessages(message: Message) {
        val chatManager = ChatManager.getInstanceFor(connection)

        chatManager.addIncomingListener { from, message, chat ->
            //if(from.toString().contains("@conference", true)){
                //return@addIncomingListener
            //}
            Log.d("MUCZ", message.toXML().toString())
            val replyExt: ExtensionElement? = message.getExtension("reply", "urn:xmpp:reply:0")
            var replyToId: String? = null
            var actualMessage: String
            if (replyExt != null) {
                val xml = replyExt.toXML().toString()
                replyToId = Regex("id=['\"](.*?)['\"]")
                    .find(xml)?.groupValues?.get(1)
            }
            if (message.body.startsWith("> ")) {
                val lines = message.body.lines()

                if (lines.size >= 2) {
                    actualMessage = lines.drop(1).joinToString("\n").trim()
                } else {
                    actualMessage = message.body
                }
            } else {
                actualMessage = message.body
            }
            val delay = message.getExtension(
                "delay",
                "urn:xmpp:delay"
            ) as? DelayInformation

            val stanzaIdExt = message.getExtension(StanzaIdElement.ELEMENT, StanzaIdElement.NAMESPACE)
                    as? StanzaIdElement

            val archiveId = stanzaIdExt?.id

            val data = mapOf<String, String>(
                "chat_id" to message.stanzaId,
                "from" to from.toString(),
                "body" to actualMessage,
                "stanza_id" to (archiveId ?: ""),
                "reply" to (replyToId ?: ""),
                "delay" to (delay?.stamp?.time?.toString() ?: "")
            )

            Handler(Looper.getMainLooper()).post {
                ServiceBridge.methodChannel.invokeMethod("new_message", data)
            }
            showNotification(
                from.toString().substring(0, from.toString().indexOf("@")),
                actualMessage
            )
            sendDeliveredReceipt(from.toString(), message.stanzaId)
        }
    }
    fun getArchivedMessages(msgId: String?): List<Map<String, Any>> {
        val mamManager = MamManager.getInstanceFor(connection)
        val isSupported = mamManager.isSupported
        if(isSupported){
            val queryArgBuilder = MamManager.MamQueryArgs.builder()
            if(msgId == null){
                queryArgBuilder.setResultPageSize(100)
                queryArgBuilder.queryLastPage()
            }else{
                queryArgBuilder.afterUid(msgId)
                Log.d("MUC", "AfterUID(arc) $msgId")
            }

            val mamQuery = mamManager.queryArchive(
                queryArgBuilder.build()
            )

            val messages = mamQuery.messages
            Log.d("MUC", "ARCHIVE QUERIED(arc) ${messages.size}")
            val data = mutableListOf<Map<String, Any>>()

            for (msg in messages) {

                var body: String? = msg.body
                //Log.d("MUC", msg.toXML().toString())

                val stanzaIdExt = msg.getExtension(StanzaIdElement.ELEMENT, StanzaIdElement.NAMESPACE)
                        as? StanzaIdElement

                val archiveId = stanzaIdExt?.id
                //Log.d("MUC", "Msg: $body, ID: $archiveId")

                val from = msg.from.asBareJid().toString()
                val to = msg.to.asBareJid().toString()
                Log.d("MUCxx", "From: $from, To: $to")
                if(from.contains("@conference", true) or to.contains("@conference", true)){
                    continue
                }

                val replaceExt: ExtensionElement? = msg.getExtension("replace", "urn:xmpp:message-correct:0")
                var replaceWithId: String? = null

                if (replaceExt != null) {
                    val xml = replaceExt.toXML().toString()
                    replaceWithId = Regex("id=['\"](.*?)['\"]")
                        .find(xml)?.groupValues?.get(1)
                }

                val replyExt: ExtensionElement? = msg.getExtension("reply", "urn:xmpp:reply:0")
                var replyToId: String? = null

                if (replyExt != null) {
                    val xml = replyExt.toXML().toString()
                    replyToId = Regex("id=['\"](.*?)['\"]")
                        .find(xml)?.groupValues?.get(1)
                }
                if(body != null) {
                    if (body.startsWith("> ")) {
                        val lines = body.lines()
                        if (lines.size >= 2) {
                            body = lines.drop(1).joinToString("\n").trim()
                        }
                    }
                }
                val delay = msg.getExtension(
                    "delay",
                    "urn:xmpp:delay"
                ) as? DelayInformation
                val timestamp = (delay?.stamp?.time?.toString() ?: "")

                val retract: ExtensionElement? = msg.getExtensionElement(
                    "retract",
                    "urn:xmpp:message-retract:1"
                )
                var retractId: String? = null
                if (retract != null) {
                    val xml = retract.toXML().toString()
                    retractId = Regex("id=['\"](.*?)['\"]")
                        .find(xml)?.groupValues?.get(1)
                }

                if(body != null){

                    data.add(mapOf(
                        "chat_id" to msg.stanzaId,
                        "from" to from,
                        "to" to to,
                        "body" to body,
                        "stanza_id" to (archiveId ?: ""),
                        "reply" to (replyToId ?: ""),
                        "replace" to (replaceWithId ?: ""),
                        "timestamp" to timestamp,
                        "retract" to (retractId ?: "")
                    ))
                }

            }
            return data
        }else{
            return emptyList()
        }
    }
    fun getConferences(): List<BookmarkedConference> {
        //val pubSubManager = PubSubManager.getInstance(connection)
        //val node = pubSubManager.getLeafNode("urn:xmpp:bookmarks:1")
        //val items = node.getItems<Item>()
        //Log.d("MUC", "Bookmarks count: ${items.size}")

        val bookmarkManager = BookmarkManager.getBookmarkManager(connection)

        return try {
            bookmarkManager.bookmarkedConferences
        } catch (e: Exception) {
            e.printStackTrace()
            emptyList()
        }
    }

    fun joinGroup(roomJid: EntityBareJid) {
        val mucManager = MultiUserChatManager.getInstanceFor(connection)
        val muc = mucManager.getMultiUserChat(roomJid)
        val me = connection?.user?.asEntityBareJidString()
        val nickname = Resourcepart.from(me?.substring(0, me.indexOf("@")))
        val mec = muc.getEnterConfigurationBuilder(nickname)
        mec.requestNoHistory()

        muc.join(mec.build())
        Log.d("MUC", "Joined group ${roomJid.asBareJid().toString()}")
    }

    fun getJoinedGroups(): List<Map<String, Any>> {
        val groups = getConferences()
        val result = mutableListOf<Map<String, Any>>()
        for (g in groups){
            joinGroup(g.jid)
            result.add(mapOf<String, Any>(
                "jid" to g.jid.asBareJid().toString(),
                "name" to g.name,
                "autojoin" to g.isAutoJoin
                //"entity_bare_jid" to it.jid.toString()
            ))
        }
        return result
    }

    fun acceptRequest(jidString: String, name: String) {
        val presence = PresenceBuilder.buildPresence()
            .ofType(Presence.Type.subscribed)
            .to(JidCreate.bareFrom(jidString))

        //presence.to = JidCreate.bareFrom(jidString)

        connection?.sendStanza(presence.build())
        addContact(jidString, name)
    }
    fun declineRequest(jidString: String) {
        val presence = PresenceBuilder.buildPresence()
            .ofType(Presence.Type.unsubscribed)
            .to(JidCreate.bareFrom(jidString))

        connection?.sendStanza(presence.build())
    }

    fun getAvatar(jid: String): ByteArray? {
        try {
            val vCardManager = VCardManager.getInstanceFor(connection)

            val entityBareJid = JidCreate.entityBareFrom(jid)
            val vCard = vCardManager.loadVCard(entityBareJid)

            return vCard.avatar
        }catch (e: Exception){
            return null
        }

    }

    fun getMyProfile(): Map<String, Any> {
        try {
            val vCardManager = VCardManager.getInstanceFor(connection)

            val vCard = vCardManager.loadVCard()

            val email = vCard.jabberId
            val avatar = vCard.avatar
            return mapOf(
                "jid" to email,
                "avatar" to avatar
            )
        }catch (e: Exception){
            return mapOf("jid" to "error")
        }

    }
    fun addContact(jid: String, name: String){
        val roster = Roster.getInstanceFor(connection)

        // Ensure roster is loaded
        if (!roster.isLoaded) {
            roster.reloadAndWait()
        }

        val bareJid = JidCreate.bareFrom(jid)

        roster.createItemAndRequestSubscription(
            bareJid,
            name,
            null // groups (optional)
        )

    }
    fun getContacts(){
        val roster = Roster.getInstanceFor(connection)
        //roster.rosterLoadedAtLogin = true
        roster.reloadAndWait()
        val entries = roster.entries

        val contacts = entries.map {
            val jid = it.jid.toString()
            val name = it.name ?: jid

            mapOf(
                "jid" to jid,
                "name" to name
            )
        }

        listenToPresenceChange(roster)

        Handler(Looper.getMainLooper()).post {
            ServiceBridge.methodChannel.invokeMethod("contact_list", contacts)
        }
    }

    fun updatePresence(status: String, mode: String){
        val modeType: Presence.Mode = when (mode) {
            "xa" -> {
                Presence.Mode.xa
            }
            "away" -> {
                Presence.Mode.away
            }
            "dnd" -> {
                Presence.Mode.dnd
            }
            "available" -> {
                Presence.Mode.available
            }
            else -> {
                Presence.Mode.chat
            }
        }

        val presence = PresenceBuilder.buildPresence()
            .ofType(Presence.Type.available)
            .setMode(modeType)

        if(status != ""){
            presence.setStatus(status)
        }

        connection?.sendStanza(presence.build())
    }
    fun listenToPresenceChange(roster: Roster){
        roster.addRosterListener(object : RosterListener {

            override fun presenceChanged(presence: Presence) {
                val jid = presence.from.asBareJid().toString()
                val mode = presence.mode
                val status = presence.status
                //val isOnline = presence.isAvailable
                val args = mutableMapOf("jid" to jid)
                if(mode != null){
                    args["mode"] = mode.name
                }
                if(status != null){
                    args["status"] = status
                }
                Handler(Looper.getMainLooper()).post {
                    ServiceBridge.methodChannel.invokeMethod("presence_event", args)
                }
            }

            override fun entriesAdded(addresses: MutableCollection<Jid>) {}
            override fun entriesUpdated(addresses: MutableCollection<Jid>) {}
            override fun entriesDeleted(addresses: MutableCollection<Jid>) {}
        })
    }
    fun listenForFriendRequests() {
        connection?.addAsyncStanzaListener({ packet ->
            if (packet is Presence) {
                val fromJid = packet.from.asBareJid().toString()
                if(packet.type == Presence.Type.subscribe){
                    Handler(Looper.getMainLooper()).post {
                        ServiceBridge.methodChannel.invokeMethod("new_friend_request", fromJid)
                    }
                }else{
                    val mode = packet.mode
                    val status = packet.status
                    //val isOnline = presence.isAvailable
                    val args = mutableMapOf("jid" to fromJid)
                    if(mode != null){
                        args["mode"] = mode.name
                    }
                    if(status != null){
                        args["status"] = status
                    }
                    Handler(Looper.getMainLooper()).post {
                        ServiceBridge.methodChannel.invokeMethod("presence_event", args)
                    }
                }
            }

        }, StanzaTypeFilter(Presence::class.java))
    }
    /*
    fun listenToMyPresenceChangex(){
        connection.addAsyncStanzaListener({ packet ->
            if (packet is Presence) {
                val jid = packet.from.asBareJid().toString()
                val mode = packet.mode
                val status = packet.status
                //val isOnline = presence.isAvailable
                val args = mutableMapOf("jid" to jid)
                if(mode != null){
                    args["mode"] = mode.name
                }
                if(status != null){
                    args["status"] = status
                }
                Handler(Looper.getMainLooper()).post {
                    methodChannel.invokeMethod("presence_event", args)
                }
            }
        }, StanzaTypeFilter(Presence::class.java))
    }
    */
    private fun sendMessageToFlutter(data: Map<String, Any>, notify: Boolean, delivery: Boolean){
        Handler(Looper.getMainLooper()).post {
            ServiceBridge.methodChannel.invokeMethod("new_message", data)
        }
        val model = StanzaModel(data)
        if(notify) {
            if(model.fromJid != ServiceBridge.currentScreenJid){
                showNotification(
                    model.fromJid.substringBefore("@"),
                    model.body
                )
            }
        }
        if(delivery) {
            sendDeliveredReceipt(model.fromJid, model.chatId)
        }
    }
    fun startStanzaListener(){
        connection?.addAsyncStanzaListener({ packet ->
            if (packet is Message) {
                if(packet.body != null){
                    Log.d("MUC", packet.body.take(50))
                    //Log.d("MUC", packet.toXML().toString())
                }
                Log.d("MUC", packet.toXML().toString())
                when(val stanza = Stanza.from(packet, connection?.user?.asBareJid().toString())){
                    is CarbonStanza -> {
                        val msg = stanza.getMessageDetails()
                        if (msg != null){
                            sendMessageToFlutter(msg, notify = false, delivery = false)
                        }
                        return@addAsyncStanzaListener
                    }
                    is MamStanza -> {
                        if(stanza.isDeliveryReport()){
                            val report = stanza.getDeliveryReport()
                            sendMessageEvent(mapOf("chat_id" to report["chat_id"]!!, "from" to report["jid"]!!, "status" to "delivered"))
                        }else if(stanza.isReadReport()){
                            val report = stanza.getReadReport()
                            sendMessageEvent(mapOf("chat_id" to report["chat_id"]!!, "from" to report["jid"]!!, "status" to "read"))
                        }else if(stanza.isRetractMessage()){
                            val retractId = stanza.getRetractId()
                            sendMessageEvent(mapOf("chat_id" to retractId["chat_id"]!!, "from" to retractId["jid"]!!, "status" to "retract"))
                        }else{
                            val msg = stanza.getMessageDetails()
                            if (msg != null){
                                sendMessageToFlutter(msg, notify = false, delivery = false)
                            }
                        }
                        //Log.d("MUC-MAM", packet.toXML().toString())
                        return@addAsyncStanzaListener
                    }
                    is MessageStanza -> {
                        if(stanza.isDeliveryReport()){
                            val report = stanza.getDeliveryReport()
                            sendMessageEvent(mapOf("chat_id" to report["chat_id"]!!, "from" to report["jid"]!!, "status" to "delivered"))
                        }else if(stanza.isReadReport()){
                            val report = stanza.getReadReport()
                            sendMessageEvent(mapOf("chat_id" to report["chat_id"]!!, "from" to report["jid"]!!, "status" to "read"))
                        }else if(stanza.isRetractMessage()){
                            val retractId = stanza.getRetractId()
                            sendMessageEvent(mapOf("chat_id" to retractId["chat_id"]!!, "from" to retractId["jid"]!!, "status" to "retract"))
                        }else{
                            val msg = stanza.getMessageDetails()
                            if (msg != null){
                                sendMessageToFlutter(msg, notify = true, delivery = true)
                            }
                        }
                    }
                    is MucStanza -> {
                        val msg = stanza.getMessageDetails()
                        if(msg != null){
                            sendMessageToFlutter(msg, notify = true, delivery = true)
                        }
                        //Log.d("MUC_RAWx", packet.toXML().toString())
                    }
                }

                //Log.d("MUCY", packet.toXML().toString())
            }
        }, StanzaTypeFilter(Message::class.java))
    }

    fun listenForMessageDelivered(){
        val receiptManager = DeliveryReceiptManager.getInstanceFor(connection)
        receiptManager.autoReceiptMode = DeliveryReceiptManager.AutoReceiptMode.always
        receiptManager.addReceiptReceivedListener { fromJid, toJid, receiptId, stanza ->
            sendMessageEvent(mapOf("chat_id" to receiptId, "from" to fromJid.asBareJid().toString(), "status" to "delivered"))
        }
    }
    fun disconnect(){
       try {
           connection?.disconnect()
       }catch (e: Exception) {

        }
    }
    fun getResourceIdentifier(): String {
        val chars = "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789"
        return (1..15).map {chars.random()}.joinToString("")
    }
    fun connect(jid: String, password: String) {

        val config = XMPPTCPConnectionConfiguration.builder()
            .setXmppDomain(jid.split("@")[1])
            .setUsernameAndPassword(jid.split("@")[0], password)
            .setSecurityMode(ConnectionConfiguration.SecurityMode.required)
            .setResource("XmppDroid.${getResourceIdentifier()}")
            .build()

        if(connection != null){
            if(connection?.isAuthenticated as Boolean){
                Log.d("MUC", "account still connected")
                sendConnectionEvent("authenticated")
                return
            }
        }
        disconnect()
        connection = XMPPTCPConnection(config)
        connection?.connect()
        setupConnectionListener()
        connection?.login()
        val pingManager = PingManager.getInstanceFor(connection)
        pingManager.pingInterval = 10  // seconds
        val reconnectionManager = ReconnectionManager.getInstanceFor(connection)
        reconnectionManager.enableAutomaticReconnection()
        val carbonManager = CarbonManager.getInstanceFor(connection)
        carbonManager.enableCarbons()

        startStanzaListener()
        //listenForMessages()
        //listenForMessageDelivered()
        //listenForMessageRead()
        listenForFriendRequests()
    }
    fun sendDeliveredReceipt(to: String, messageId: String) {
        val jid = JidCreate.entityBareFrom(to)

        val message = Message(jid)

        // VERY IMPORTANT: include the original message ID
        message.addExtension(
            ChatMarkersElements.ReceivedExtension(messageId)
        )

        connection?.sendStanza(message)
    }
    fun sendReadReceipt(to: String, messageId: String) {
        val jid = JidCreate.entityBareFrom(to)

        val message = Message(jid)

        // VERY IMPORTANT: include the original message ID
        message.addExtension(
            ChatMarkersElements.DisplayedExtension(messageId)
        )

        connection?.sendStanza(message)
    }
    fun sendMessage(to: String, body: String, chatId: String, replyToId: String? = null,
                    replyPreview: String? = null, isMuc: String?){
        var msgBody = body
        if(replyPreview != null){
            msgBody = "> $replyPreview\n$body"
        }
        val messageBuilder = MessageBuilder.buildMessage()
            .to(JidCreate.entityBareFrom(to))
            .setBody(msgBody)
            .addExtension(ChatMarkersElements.MarkableExtension.INSTANCE)
            .addExtension(OriginIdElement(chatId))

        if(isMuc != null){
            messageBuilder.ofType(Message.Type.groupchat)
        }else{
            messageBuilder.ofType(Message.Type.chat)
        }
        val message = messageBuilder.build()


        //val messageId = UUID.randomUUID().toString()
        message.stanzaId = chatId

        DeliveryReceiptRequest.addTo(message)

        if (replyToId != null) {
            message.addExtension(object : ExtensionElement {
                override fun getNamespace() = "urn:xmpp:reply:0"
                override fun getElementName() = "reply"
                override fun toXML(enclosingNamespace: XmlEnvironment?): CharSequence {
                    val xml = XmlStringBuilder(this)
                    xml.attribute("id", replyToId)
                    xml.attribute("to", to)
                    xml.closeEmptyElement()
                    return xml
                }
            })
        }

        connection?.sendStanza(message)
    }

    fun retractMessage(jidString: String, chatId: String) {
        val jid = JidCreate.entityBareFrom(jidString)

        // <retract/>
        val retractElement = StandardExtensionElement.builder(
            "retract",
            "urn:xmpp:message-retract:1"
        )
            .addAttribute("id", chatId)
            .build()

        // <fallback/>
        val fallbackElement = StandardExtensionElement.builder(
            "fallback",
            "urn:xmpp:fallback:0"
        )
            .addAttribute("for", "urn:xmpp:message-retract:1")
            .build()

        // <store/>
        val storeHint = StandardExtensionElement.builder(
            "store",
            "urn:xmpp:hints"
        ).build()

        val message = MessageBuilder.buildMessage()
            .to(jid)
            .ofType(Message.Type.chat)
            .addExtension(retractElement)
            .addExtension(fallbackElement)
            .addExtension(storeHint)
            .setBody("/me retracted a previous message, but it's unsupported by your client.")
            .build()

        message.stanzaId = UUID.randomUUID().toString()
        connection?.sendStanza(message)
    }

}