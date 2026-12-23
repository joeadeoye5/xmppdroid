import 'package:flutter/material.dart';
import 'package:xmppdroid/controllers/database/dbhelper.dart';
import 'package:xmppdroid/controllers/securestorage.dart';
import 'package:xmppdroid/controllers/xmppaccount.dart';
import 'package:xmppdroid/models/xmppaccount.dart';
import 'package:xmppdroid/models/xmppcontact.dart';
import 'package:xmppdroid/views/screens/homescreen.dart';

import '../../globals.dart';

class LoginPage extends StatefulWidget {
  final bool addAccount;
  const LoginPage({super.key, required this.addAccount});

  @override
  State<LoginPage> createState() => _XmppLoginPageState();
}

class _XmppLoginPageState extends State<LoginPage> {
  final TextEditingController jidController = TextEditingController();
  final TextEditingController passwordController = TextEditingController();

  bool _obscurePassword = true;
  bool _loginFailed = false;
  bool _loading = false;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: isDark
                ? [
                    Color.fromARGB(255, 18, 18, 18),
                    Color.fromARGB(255, 28, 28, 30),
                  ]
                : [Colors.white, Colors.grey.shade200],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: isDark ? Color.fromARGB(220, 28, 28, 30) : Colors.white,
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.2),
                    blurRadius: 20,
                    offset: Offset(0, 10),
                  ),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // 🔥 App Title
                  Text(
                    widget.addAccount ? "Add Account" : "XMPP Droid",
                    style: TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.bold,
                      color: isDark ? Colors.white : Colors.black,
                    ),
                  ),

                  const SizedBox(height: 8),

                  Text(
                    "Sign in to continue",
                    style: TextStyle(color: Colors.grey),
                  ),
                  const SizedBox(height: 10),
                  if (_loginFailed)
                    Text(
                      "login failed, try again!",
                      style: TextStyle(
                        color: Colors.red,
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  const SizedBox(height: 5),

                  // 📨 JID FIELD
                  TextField(
                    controller: jidController,
                    style: TextStyle(
                      color: isDark ? Colors.white : Colors.black,
                    ),
                    decoration: InputDecoration(
                      hintText: "JID (e.g. user@domain.com)",
                      hintStyle: TextStyle(color: Colors.grey),
                      filled: true,
                      fillColor: isDark
                          ? Color.fromARGB(255, 44, 44, 46)
                          : Colors.grey.shade100,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),

                  const SizedBox(height: 16),

                  // 🔒 PASSWORD FIELD
                  TextField(
                    controller: passwordController,
                    obscureText: _obscurePassword,
                    style: TextStyle(
                      color: isDark ? Colors.white : Colors.black,
                    ),
                    decoration: InputDecoration(
                      hintText: "Password",
                      hintStyle: TextStyle(color: Colors.grey),
                      filled: true,
                      fillColor: isDark
                          ? Color.fromARGB(255, 44, 44, 46)
                          : Colors.grey.shade100,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide.none,
                      ),

                      // 👁 TOGGLE ICON
                      suffixIcon: IconButton(
                        icon: Icon(
                          _obscurePassword
                              ? Icons.visibility_off
                              : Icons.visibility,
                          color: Colors.grey,
                        ),
                        onPressed: () {
                          setState(() {
                            _obscurePassword = !_obscurePassword;
                          });
                        },
                      ),
                    ),
                  ),

                  const SizedBox(height: 24),

                  // 🚀 LOGIN BUTTON
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Color.fromARGB(255, 5, 97, 98),
                        foregroundColor: isDark ? null : Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      onPressed: _loading
                          ? null
                          : () {
                              if (jidController.text.isEmpty ||
                                  passwordController.text.isEmpty) {
                                return;
                              }
                              setState(() {
                                _loading = true;
                                _loginFailed = false;
                              });
                              XmppAccount act = XmppAccount(
                                jid: jidController.text,
                                password: passwordController.text,
                                status: "Hey there! i use XmppDroid",
                                mode: PresenceMode.available,
                              );
                              XmppAccountLoader loader = XmppAccountLoader(
                                account: act,
                              );
                              NavigatorState nav = Navigator.of(context);
                              loader.login().then((success) async {
                                if (success) {
                                  if (!databaseInitialized) {
                                    await DatabaseHelper.instance.selectAccount(
                                      act.jid,
                                    );
                                    databaseInitialized = true;
                                  }
                                  xmppLoggedIn = true;
                                  _loading = false;
                                  loader.init();
                                  SecureStorage.instance.saveUserAccount(act);
                                  nav.pushReplacement(
                                    MaterialPageRoute(
                                      builder: (context) => HomePage(),
                                    ),
                                  );
                                } else {
                                  setState(() {
                                    _loginFailed = true;
                                    _loading = false;
                                  });
                                }
                              });
                            },
                      child: _loading
                          ? SizedBox(
                              width: 15,
                              height: 15,
                              child: CircularProgressIndicator(
                                color: Colors.white,
                              ),
                            )
                          : const Text(
                              "Login",
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                    ),
                  ),

                  const SizedBox(height: 12),

                  // ✨ Optional footer
                  Text(
                    "Secure XMPP Messaging",
                    style: TextStyle(fontSize: 12, color: Colors.grey),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
