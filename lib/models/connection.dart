enum XmppConnectionState { connecting, connected, authenticated, disconnected }

class Connection {
  final String state;

  Connection({required this.state});

  XmppConnectionState getState() {
    final connState = state.toLowerCase().trim();
    if (connState.contains('connecting')) {
      return XmppConnectionState.connecting;
    } else if (connState.contains('connected')) {
      return XmppConnectionState.connected;
    } else if (connState.contains('authenticated')) {
      return XmppConnectionState.authenticated;
    }
    return XmppConnectionState.disconnected;
  }
}
