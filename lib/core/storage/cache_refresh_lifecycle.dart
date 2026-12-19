import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../di/injection_container.dart';
import 'cache_refresh_coordinator.dart';

class CacheRefreshLifecycle extends StatefulWidget {
  const CacheRefreshLifecycle({
    required this.coordinator,
    required this.connectivity,
    required this.child,
    super.key,
  });

  final CacheRefreshCoordinator coordinator;
  final Connectivity connectivity;
  final Widget child;

  @override
  State<CacheRefreshLifecycle> createState() => _CacheRefreshLifecycleState();
}

class CacheRefreshRouteObserver extends NavigatorObserver {
  CacheRefreshRouteObserver({
    CacheRefreshCoordinator Function()? coordinatorProvider,
  }) : _coordinatorProvider =
           coordinatorProvider ?? (() => sl<CacheRefreshCoordinator>());

  final CacheRefreshCoordinator Function() _coordinatorProvider;

  void _notifyScreenEntry() {
    try {
      unawaited(
        _coordinatorProvider().notifyTrigger(CacheRefreshTrigger.screenEntry),
      );
    } catch (_) {
      // The router can be constructed before dependency registration.
    }
  }

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    super.didPush(route, previousRoute);
    _notifyScreenEntry();
  }

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) {
    super.didPop(route, previousRoute);
    if (previousRoute != null) _notifyScreenEntry();
  }

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) {
    super.didReplace(newRoute: newRoute, oldRoute: oldRoute);
    if (newRoute != null) _notifyScreenEntry();
  }
}

class _CacheRefreshLifecycleState extends State<CacheRefreshLifecycle>
    with WidgetsBindingObserver {
  StreamSubscription<List<ConnectivityResult>>? _connectivitySubscription;
  StreamSubscription<User?>? _authSubscription;
  bool _isForegrounded = true;
  bool? _hasNetwork;
  String? _ownerUid;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _connectivitySubscription = widget.connectivity.onConnectivityChanged
        .listen(_onConnectivityChanged);
    try {
      _authSubscription = FirebaseAuth.instance.authStateChanges().listen(
        _onAuthChanged,
        onError: (_) {},
      );
    } catch (_) {
      // Widget tests and unconfigured local builds can run without Firebase.
    }
    unawaited(_checkConnectivity());
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _isForegrounded = state == AppLifecycleState.resumed;
    if (_isForegrounded) {
      unawaited(_notify(CacheRefreshTrigger.appResume));
      unawaited(_checkConnectivity());
    }
  }

  void _onAuthChanged(User? user) {
    final nextOwnerUid = user?.uid;
    final previousOwnerUid = _ownerUid;
    _ownerUid = nextOwnerUid;
    if (previousOwnerUid != null && previousOwnerUid != nextOwnerUid) {
      widget.coordinator.invalidateSession(ownerUid: previousOwnerUid);
    }
  }

  void _onConnectivityChanged(List<ConnectivityResult> results) {
    final connected = results.any(
      (result) => result != ConnectivityResult.none,
    );
    _updateConnectivity(connected);
  }

  Future<void> _checkConnectivity() async {
    try {
      final results = await widget.connectivity.checkConnectivity();
      _onConnectivityChanged(results);
    } catch (_) {
      _updateConnectivity(false);
    }
  }

  void _updateConnectivity(bool connected) {
    final wasConnected = _hasNetwork;
    _hasNetwork = connected;
    if (connected && wasConnected == false && _isForegrounded) {
      unawaited(_notify(CacheRefreshTrigger.connectivityRestored));
    }
  }

  Future<void> _notify(CacheRefreshTrigger trigger) async {
    try {
      await widget.coordinator.notifyTrigger(
        trigger,
        isAppForegrounded: _isForegrounded,
      );
    } catch (_) {
      // A failed refresh is surfaced by its target; it must not crash the app.
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    unawaited(_connectivitySubscription?.cancel());
    unawaited(_authSubscription?.cancel());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
