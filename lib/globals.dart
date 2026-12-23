import 'package:flutter/material.dart';
import 'package:xmppdroid/controllers/providers/contactprovider.dart';
import 'package:xmppdroid/controllers/xmppaccount.dart';
import 'package:xmppdroid/models/xmppaccount.dart';

Map<String, GlobalKey> messageKeys = {};
String? currentChatScreenContact;
List<XmppAccount> userAccounts = [];
ContactProvider contacts = ContactProvider();
XmppAccountLoader? currentAccountLoader;
bool databaseInitialized = false;
bool xmppLoggedIn = false;
bool contactsArrived = false;
double bubbleMargin = 10;
bool groupMamLoaded = false;
bool groupsJoined = false;
