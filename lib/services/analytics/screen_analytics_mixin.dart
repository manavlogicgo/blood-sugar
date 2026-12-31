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

  late final _SystemBackObserver _systemBackObserver =
      _SystemBackObserver(_onSystemBack);

  PageRoute<dynamic>? _analyticsRoute;

  @override
  void initState() {
    super.initState();
    logAnalyticsView(entry: 'open');
    WidgetsBinding.instance.addObserver(_systemBackObserver);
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
    WidgetsBinding.instance.removeObserver(_systemBackObserver);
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

class _SystemBackObserver with WidgetsBindingObserver {
  _SystemBackObserver(this._onBack);
  final VoidCallback _onBack;

  @override
  Future<bool> didPopRoute() async {
    _onBack();
    return false;
  }
}
