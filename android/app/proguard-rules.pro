
# Preserve Smack classes loaded dynamically through smack-config.xml

-keep class org.jivesoftware.smack.initializer.VmArgInitializer { *; }
-keep class org.jivesoftware.smack.ReconnectionManager { *; }

-keep class org.jivesoftware.smack.util.dns.javax.JavaxResolver { *; }
-keep class org.jivesoftware.smack.util.dns.minidns.MiniDnsResolver { *; }
-keep class org.jivesoftware.smack.util.dns.dnsjava.DNSJavaResolver { *; }

-keep class org.jivesoftware.smack.extensions.ExtensionsInitializer { *; }
-keep class org.jivesoftware.smack.experimental.ExperimentalInitializer { *; }
-keep class org.jivesoftware.smack.legacy.LegacyInitializer { *; }
-keep class org.jivesoftware.smack.tcp.TCPInitializer { *; }

-keep class org.jivesoftware.smack.sasl.javax.SASLJavaXSmackInitializer { *; }
-keep class org.jivesoftware.smack.sasl.provided.SASLProvidedSmackInitializer { *; }

-keep class org.jivesoftware.smack.android.AndroidSmackInitializer { *; }
-keep class org.jivesoftware.smack.java7.Java7SmackInitializer { *; }
-keep class org.jivesoftware.smack.im.SmackImInitializer { *; }

-keep class org.jivesoftware.smackx.omemo.OmemoInitializer { *; }
-keep class org.jivesoftware.smackx.ox.util.OpenPgpInitializer { *; }

# Preserve Bouncy Castle provider for Smack OpenPGP initialization
-keep class org.bouncycastle.jce.provider.BouncyCastleProvider {
    public <init>();
}

# Preserve generic type signatures used by Smack's AbstractProvider reflection
-keepattributes Signature

# Preserve all Smack classes and members
-keep class org.jivesoftware.smack.** { *; }
-keep class org.jivesoftware.smackx.** { *; }

# Preserve Bouncy Castle classes required by Smack TLS
-keep class org.bouncycastle.jcajce.provider.** { *; }
#-keep class org.bouncycastle.jce.provider.** { *; }
