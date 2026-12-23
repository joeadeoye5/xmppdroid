import 'package:flutter/material.dart';
import 'package:xmppdroid/controllers/database/dbhelper.dart';
import 'package:xmppdroid/controllers/securestorage.dart';
import 'package:xmppdroid/controllers/xmppaccount.dart';
import 'package:xmppdroid/views/screens/homescreen.dart';
import 'package:xmppdroid/views/screens/loginpage.dart';

import 'globals.dart';
//import 'package:xmppdroid/xmppbridge.dart';

Future<void> main() async {
  bool accountFound = false;
  WidgetsFlutterBinding.ensureInitialized();
  /*
  await LocalStorage.instance.saveUserAccount(
    XmppAccount(
      jid: "simpleserver@xmpp.jp",
      password: r"********",
      status: "Hey there! i use XmppDroid",
      mode: PresenceMode.available,
    ),
  );
*/
  userAccounts = await SecureStorage.instance.getUserAccounts();
  if (userAccounts.isNotEmpty) {
    //initialize local database account
    if (!databaseInitialized) {
      await DatabaseHelper.instance.selectAccount(userAccounts[0].jid);
      databaseInitialized = true;
    }
    accountFound = true;
    XmppAccountLoader loader = XmppAccountLoader(account: userAccounts[0]);
    loader.tryLogin().then((_) {
      loader.init();
    });
  }

  runApp(MyApp(accountFound: accountFound));
}

class MyApp extends StatelessWidget {
  final bool accountFound;
  const MyApp({super.key, required this.accountFound});

  // This widget is the root of your application.
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'XMPP Droid',
      debugShowCheckedModeBanner: false,
      themeMode: ThemeMode.system,
      theme: ThemeData(
        brightness: Brightness.light,
        primarySwatch: Colors.green,
        scaffoldBackgroundColor: Colors.white,
        appBarTheme: AppBarTheme(
          backgroundColor: Color.fromARGB(255, 48, 0, 78),
          foregroundColor: Colors.white,
        ),
      ),
      darkTheme: ThemeData(
        brightness: Brightness.dark,
        primarySwatch: Colors.green,
        scaffoldBackgroundColor: Colors.black,
        appBarTheme: AppBarTheme(
          backgroundColor: Colors.black,
          foregroundColor: Colors.white,
        ),
      ),

      //home: const MyHomePage(title: 'Flutter Demo Home Page'),
      home: accountFound ? HomePage() : LoginPage(addAccount: false),
    );
  }
}
