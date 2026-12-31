import 'package:flutter/widgets.dart';
import 'package:get/get.dart';

import '../ad_service/ad_services.dart';
import '../log_event_manager.dart';

/// Tells screens when they become visible again. Registered once in
/// `GetMaterialApp.navigatorObservers`.
final RouteObserver<PageRoute<dynamic>> analyticsRouteObserver =
    RouteObserver<PageRoute<dynamic>>();

/// Screen view + back tracking mixin matching sample architecture.
mixin ScreenAnalyticsMixin<T extends StatefulWidget> on State<T>
    implements RouteAware {
  String get analyticsScreenName;
  Map<String, dynamic>? get analyticsViewParams => null;
  bool get canLogSystemBack => true;
  bool get canLogReturnView => true;

  PageRoute<dynamic>? _analyticsRoute;

  @override
  void initState() {
    super.initState();
    logAnalyticsView(entry: 'open');
    SystemBackObserver._listeners.add(_onSystemBack);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final route = ModalRoute.of(context);
    if (route is PageRoute<dynamic> && !identical(route, _analyticsRoute)) {
      if (_analyticsRoute != null) analyticsRouteObserver.unsubscribe(this);
      _analyticsRoute = route;
      analyticsRouteObserver.subscribe(this, route);
    }
  }

  @override
  void dispose() {
    analyticsRouteObserver.unsubscribe(this);
    SystemBackObserver._listeners.remove(_onSystemBack);
    super.dispose();
  }

  void logAnalyticsView({String entry = 'open'}) {
    LogEventManager.logScreenView(analyticsScreenName, {
      ...?analyticsViewParams,
      'entry': entry,
    });
  }

  void logBackClick() => LogEventManager.logBackClick(analyticsScreenName);

  String get backAdKey => '${analyticsScreenName}_back';

  /// Back button of the screen, with its ad if Remote Config has one.
  Future<void> goBack() async {
    logBackClick();
    await ADService.showBackButtonAd(backAdKey);
    if (mounted) Get.back();
  }

  void _onSystemBack() {
    if (!mounted || !canLogSystemBack) return;
    final route = ModalRoute.of(context);
    if (route != null && !route.isCurrent) return;
    LogEventManager.logBackClick(
      analyticsScreenName,
      source: BackSource.system,
    );
  }

  @override
  void didPopNext() {
    if (!mounted || !canLogReturnView) return;
    // Closing a full-screen native ad is not a new view.
    if (ADService.isFullScreenAdShowing) return;
    logAnalyticsView(entry: 'return');
  }

  @override
  void didPush() {}

  @override
  void didPop() {}

  @override
  void didPushNext() {}
}

/// Tells the screens about system back. The first observer that handles it
/// ends the round, and the navigator does, so this one has to be registered
/// before the app is built: see [start].
class SystemBackObserver with WidgetsBindingObserver {
  SystemBackObserver._();

  static final _instance = SystemBackObserver._();
  static final _listeners = <VoidCallback>[];

  static void start() {
    WidgetsBinding.instance.removeObserver(_instance);
    WidgetsBinding.instance.addObserver(_instance);
  }

  @override
  Future<bool> didPopRoute() async {
    for (final listener in _listeners.toList()) {
      listener();
    }
    return false;
  }
}
