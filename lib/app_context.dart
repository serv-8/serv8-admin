// SPDX-FileCopyrightText: Copyright Logically Magic Inc. <hello@logicallymagic.com>
// SPDX-FileCopyrightText: Copyright Hamid Jahanzad <Hamid@Jahanzad.com>
// SPDX-License-Identifier: Apache-2.0

/// The admin app's shared application state.
///
/// Two rules the whole app depends on:
///
/// 1. **Bootstrap fails closed.** An unresolved instance host renders an error
///    scaffold, never a guess (sentin8-flutter runtime_context).
/// 2. **The client is rebuilt with the session's CSRF token.** A mutating call
///    without it is refused by the BFF, so the client is never built once and
///    cached across a session change.
library;

import 'package:flutter/material.dart';


import 'package:sentin8/sentin8.dart';

import 'bff_transport.dart';
import 'web_redirect.dart';
import 'admin_client.dart';

/// The one place the admin app holds runtime state. Passed down the tree explicitly
/// so a widget that needs the client cannot reach for a global.
class AdminScope extends InheritedNotifier<AdminContext> {
  const AdminScope({
    super.key,
    required AdminContext context,
    required super.child,
  }) : super(notifier: context);

  static AdminContext of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<AdminScope>();
    assert(scope != null, 'AdminScope is missing above this widget');
    return scope!.notifier!;
  }
}

/// Runtime context, auth, and the typed client, kept in step.
class AdminContext extends ChangeNotifier {
  AdminContext({
    required this.runtime,
    required this.auth,
    required TransportFactory? transport,
  }) : _transport = transport {
    auth.addListener(_onAuthChanged);
    _rebuildClient();
  }

  final AppRuntimeContext runtime;
  final BffAuthProvider auth;
  final TransportFactory? _transport;
  final String _correlationId = generateCorrelationId(prefix: 'admin');

  AdminClient? _client;
  AdminClient? get client => _client;

  bool get signedIn => auth.isSignedIn;
  AppUser? get user => auth.user;

  void _onAuthChanged() {
    _rebuildClient();
    notifyListeners();
  }

  void _rebuildClient() {
    _client = AdminClient(
      bffBaseUrl: runtime.bffBaseUrl,
      csrfToken: auth.csrfToken,
      correlationId: _correlationId,
      transport: _transport,
    );
  }

  /// Begin the hosted sign-in. The redirect is owned by the UI layer so a
  /// native build can substitute the handoff flow.
  void signIn() => auth.signInWithAuth();

  /// A BFF proxy client for one service, for the SDUI renderer.
  ///
  /// The shared [Sentin8SduiPage] needs a [BffApiClient] rather than the typed
  /// [AdminClient], because it fetches a page DEFINITION the service owns and
  /// this console has no model for. Built fresh each call so it always carries
  /// the current session's CSRF token - a mutating widget action without it is
  /// refused by the BFF, and a cached client from a previous session would
  /// carry a token that no longer exists.
  ///
  /// @param service - The service leaf name, e.g. `ticket`.
  /// @returns A client addressing `/proxy/{service}/...` on this env's BFF.
  BffApiClient bffClientFor(String service) => BffApiClient(
        bffBaseUrl: runtime.bffBaseUrl,
        serviceName: service,
        csrfToken: auth.csrfToken,
        correlationId: _correlationId,
      );

  Future<void> signOut() => auth.signOut();

  @override
  void dispose() {
    auth.removeListener(_onAuthChanged);
    super.dispose();
  }
}

/// Build the context after bootstrap: resolve auth, then the client.
Future<AdminContext> createAdminContext(
  AppRuntimeContext runtime, {
  TransportFactory? transport,
}) async {
  final auth = BffAuthProvider(
    bffBaseUrl: runtime.bffBaseUrl,
    authDomain: runtime.authDomain,
    logPrefix: 'Admin',
  );
  auth.onRedirect = (String url) {
    redirectTo(url);
  };
  await auth.init();
  return AdminContext(runtime: runtime, auth: auth, transport: transport);
}

/// A themed, branded `MaterialApp` wrapper every screen renders inside.
Widget themedApp({
  required String title,
  required AppRuntimeContext? runtime,
  required Widget home,
}) {
  final theme = runtime != null
      ? (runtime.themeMode == 'dark'
          ? sentin8DarkThemeForContext(runtime)
          : sentin8ThemeForContext(runtime))
      : sentin8Theme();
  return MaterialApp(
    title: title,
    debugShowCheckedModeBanner: false,
    theme: theme,
    home: home,
  );
}
