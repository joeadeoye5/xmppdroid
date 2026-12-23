package ng.howdy.xmppdroid

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Context
import android.content.Intent
import android.content.pm.ServiceInfo
import android.os.Build
import android.os.IBinder
import android.util.Log
import androidx.core.app.NotificationCompat
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.launch

class XmppService : Service() {
    private var isForegroundStarted = false
    private lateinit var xmppManager: XmppManager

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        if (!isForegroundStarted) {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
                startForeground(
                    1,
                    createForegroundNotification(),
                    ServiceInfo.FOREGROUND_SERVICE_TYPE_SPECIAL_USE
                )
            } else {
                startForeground(1, createForegroundNotification())
            }
            //startForeground(1, createForegroundNotification())
            isForegroundStarted = true
            ServiceBridge.router = { call, router -> methodRouter(call, router) }
            xmppManager = XmppManager( this)
            Log.d("MUC", "Service started...")
        }

        if (intent == null) {
            Log.d("MUC", "Service re-started...")
            ServiceBridge.router = { call, router -> methodRouter(call, router) }
            xmppManager = XmppManager( this)
            return START_STICKY
        }

        return START_STICKY
    }

    override fun onBind(intent: Intent?): IBinder? = null
    override fun onCreate() {
        super.onCreate()
        createNotificationChannel()
    }
    private fun createNotificationChannel() {
        val channel = NotificationChannel(
            "xmpp_messages",
            "XmppDroid",
            NotificationManager.IMPORTANCE_HIGH
        ).apply {
            description = "new messages"
        }

        val manager = getSystemService(NotificationManager::class.java)
        manager.createNotificationChannel(channel)
    }

    private fun createForegroundNotification(): Notification {
        val channelId = "xmpp_service"

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val channel = NotificationChannel(
                channelId,
                "XMPP Service",
                NotificationManager.IMPORTANCE_LOW
            )
            val manager = getSystemService(NotificationManager::class.java)
            manager.createNotificationChannel(channel)
        }

        return NotificationCompat.Builder(this, channelId)
            .setContentTitle("Connected")
            .setContentText("Listening for messages...")
            .setSmallIcon(android.R.drawable.presence_online)
            .build()
    }
    fun methodRouter(call: MethodCall, result: MethodChannel.Result){
        when (call.method) {

            "connect" -> {
                val jid = call.argument<String>("jid")!!
                val password = call.argument<String>("password")!!
                
                CoroutineScope(Dispatchers.IO).launch {
                    try{
                        xmppManager.connect(jid, password)
                        result.success(true)
                    }catch (e: Exception) {
                        result.error("CONNECT_ERROR", e.message, null)
                    }

                }

            }

            "getContacts" -> {
                CoroutineScope(Dispatchers.IO).launch {
                    try{
                        xmppManager.getContacts()
                        result.success(true)
                    }catch (e: Exception) {
                        result.error("CONTACT_ERROR", e.message, null)
                    }

                }
            }

            "updatePresence" -> {
                val status = call.argument<String>("status")!!
                val mode = call.argument<String>("mode")!!
                CoroutineScope(Dispatchers.IO).launch {
                    try{
                        xmppManager.updatePresence(status, mode)
                        result.success(true)
                    }catch (e: Exception) {
                        result.error("PRESENCE_ERROR", e.message, null)
                    }

                }
            }

            "sendReadReceipt" -> {
                val jid = call.argument<String>("jid")!!
                val chatId = call.argument<String>("chat_id")!!
                CoroutineScope(Dispatchers.IO).launch {
                    try{
                        xmppManager.sendReadReceipt(jid, chatId)
                        result.success(true)
                    }catch (e: Exception) {
                        result.error("RECEIPT_ERROR", e.message, null)
                    }

                }
            }

            "acceptRequest" -> {
                val jid = call.argument<String>("jid")!!
                val name = call.argument<String>("name")!!
                CoroutineScope(Dispatchers.IO).launch {
                    try{
                        xmppManager.acceptRequest(jid, name)
                        result.success("Request approved")
                    }catch (e: Exception) {
                        result.error("APPROVE_ERROR", e.message, null)
                    }

                }
            }

            "declineRequest" -> {
                val jid = call.argument<String>("jid")!!
                CoroutineScope(Dispatchers.IO).launch {
                    try{
                        xmppManager.declineRequest(jid)
                        result.success("Request declined")
                    }catch (e: Exception) {
                        result.error("DECLINE_ERROR", e.message, null)
                    }

                }
            }
            "getAvatar" -> {
                val jid = call.argument<String>("jid")!!
                CoroutineScope(Dispatchers.IO).launch {
                    try{
                        val avatar = xmppManager.getAvatar(jid)
                        result.success(avatar)
                    }catch (e: Exception) {
                        result.error("AVATAR_ERROR", e.message, null)
                    }

                }
            }
            "getMyProfile" -> {
                CoroutineScope(Dispatchers.IO).launch {
                    try{
                        val profile = xmppManager.getMyProfile()
                        result.success(profile)
                    }catch (e: Exception) {
                        result.error("PROFILE_ERROR", e.message, null)
                    }

                }
            }
            "getGroupMessages" -> {
                val jid = call.argument<String>("jid")!!
                val msgId = call.argument<String?>("chat_id")
                CoroutineScope(Dispatchers.IO).launch {
                    try{
                        val msg = xmppManager.getGroupMessages(jid, msgId)
                        result.success(msg)
                    }catch (e: Exception) {
                        result.error("MUC_ERROR", e.message, null)
                    }

                }
            }
            "currentChatScreenId" -> {
                val jid = call.argument<String>("jid")
                ServiceBridge.currentScreenJid = jid
            }
            "getArchivedMessages" -> {
                //val jid = call.argument<String>("jid")!!
                val msgId = call.argument<String?>("chat_id")
                CoroutineScope(Dispatchers.IO).launch {
                    try{
                        val msg = xmppManager.getArchivedMessages(msgId)
                        result.success(msg)
                    }catch (e: Exception) {
                        result.error("ARC_ERROR", e.message, null)
                    }

                }
            }
            "addContact" -> {
                val jid = call.argument<String>("jid")!!
                val name = call.argument<String>("name")!!
                CoroutineScope(Dispatchers.IO).launch {
                    try{
                        xmppManager.addContact(jid, name)
                        result.success("Contact added successfully.")
                    }catch (e: Exception) {
                        result.error("PRESENCE_ERROR", e.message, null)
                    }

                }
            }

            "sendMessage" -> {
                val to = call.argument<String>("to")!!
                val message = call.argument<String>("message")!!
                val chatId = call.argument<String>("chat_id")!!
                val isMuc = call.argument<String>("muc")
                val replyToId: String? = call.argument<String>("reply_to_id")
                val replyToPreview: String? = call.argument<String>("reply_to_preview")

                CoroutineScope(Dispatchers.IO).launch {
                    try{
                        xmppManager.sendMessage(to, message, chatId, replyToId, replyToPreview, isMuc)
                        result.success(true)
                    }catch (e: Exception) {
                        result.error("SEND_ERROR", e.message, null)
                    }

                }
            }

            "requestRetractMessage" -> {
                val jid = call.argument<String>("jid")!!
                val chatId = call.argument<String>("chat_id")!!
                CoroutineScope(Dispatchers.IO).launch {
                    try{
                        xmppManager.retractMessage(jid, chatId)
                        result.success(true)
                    }catch (e: Exception) {
                        result.error("PRESENCE_ERROR", e.message, null)
                    }

                }
            }

            "getJoinedGroups" -> {
                CoroutineScope(Dispatchers.IO).launch {
                    try{
                        val groups = xmppManager.getJoinedGroups()
                        result.success(groups)
                    }catch (e: Exception) {
                        result.error("GROUPS_ERROR", e.message, null)
                    }

                }
            }

            else -> result.notImplemented()
        }
    }
   /*
    fun requestListener(request: Map<String, String>){
        val method = request["method"]
        when(method){
            EnumValues.METHOD_CONNECT -> {
                val jid = request["jid"]!!
                val password = request["password"]!!
                val requestId = request["request_id"]!!
                Log.d("MUC", "connecting with $jid and $password...")
                CoroutineScope(Dispatchers.IO).launch {
                    try{
                        xmppManager.connect(jid, password)
                        Log.d("MUC", "exited connect()")
                        sendResultGeneric(requestId, true, "connected")
                    }catch (e: Exception) {
                        sendResultGeneric(requestId, false, e.message ?: "")
                    }
                }
            }
            EnumValues.METHOD_CONTACT -> {
                val requestId = request["request_id"]!!
                CoroutineScope(Dispatchers.IO).launch {
                    try{
                        xmppManager.getContacts()
                        sendResultGeneric(requestId, true, "successful")
                    }catch (e: Exception) {
                        sendResultGeneric(requestId, false, e.message ?: "")
                    }
                }
            }
            EnumValues.METHOD_UPDATE_PRESENCE -> {
                val status = request["status"]!!
                val mode = request["mode"]!!
                val requestId = request["request_id"]!!
                CoroutineScope(Dispatchers.IO).launch {
                    try{
                        xmppManager.updatePresence(status, mode)
                        sendResultGeneric(requestId, true, "successful")
                    }catch (e: Exception) {
                        sendResultGeneric(requestId, false, e.message ?: "")
                    }
                }
            }
            EnumValues.METHOD_SEND_READ_RECEIPT -> {
                val jid = request["jid"]!!
                val chatId = request["chat_id"]!!
                val requestId = request["request_id"]!!
                CoroutineScope(Dispatchers.IO).launch {
                    try{
                        xmppManager.sendReadReceipt(jid, chatId)
                        sendResultGeneric(requestId, true, "successful")
                    }catch (e: Exception) {
                        sendResultGeneric(requestId, false, e.message ?: "")
                    }
                }
            }
        }
    }
    */
}