package ng.howdy.xmppdroid

import android.Manifest
import android.content.Intent
import android.os.Build
import android.util.Log
import androidx.core.content.ContextCompat
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity: FlutterActivity() {

    private val CHANNEL = "xmpp_bridge"

    //private lateinit var methodChannel: MethodChannel
    //private var eventSink: EventChannel.EventSink? = null
    fun echo(msg: String){
        Log.d("MUC", msg)
    }

    /*
    private val receiver = object : BroadcastReceiver() {
        override fun onReceive(context: Context, intent: Intent) {

        }
    }
*/
    override fun onStart() {
        super.onStart()
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            requestPermissions(
                arrayOf(Manifest.permission.POST_NOTIFICATIONS),
                1
            )
        }
/*
        registerReceiver(
            receiver,
            IntentFilter(EnumValues.SERVICE_RESPONSE),
            RECEIVER_NOT_EXPORTED
        )
        */
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        ServiceBridge.methodChannel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL)
        //xmppManager = XmppManager(methodChannel) // your Smack class
        //ServiceBridge.methodChannel = methodChannel

        val intent = Intent(this, XmppService::class.java).apply {
            action = "START_SERVICE"
        }
        ContextCompat.startForegroundService(this, intent)
        echo("START SERVICE REQUESTED")

        ServiceBridge.methodChannel.setMethodCallHandler { call, result ->
            ServiceBridge.router?.invoke(call, result)
        }

        /*
        EventChannel(flutterEngine.dartExecutor.binaryMessenger, "xmpp_events")
            .setStreamHandler(object : EventChannel.StreamHandler {

                override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
                    eventSink = events
                }

                override fun onCancel(arguments: Any?) {
                    eventSink = null
                }
            })
        */
    }
}