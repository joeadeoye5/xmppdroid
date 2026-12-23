package ng.howdy.xmppdroid

import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

object ServiceBridge {
    var router: ((call: MethodCall, result: MethodChannel.Result) -> Unit)? = null
    lateinit var methodChannel: MethodChannel
    var currentScreenJid: String? = null
}