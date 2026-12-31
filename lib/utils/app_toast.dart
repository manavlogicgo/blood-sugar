import 'package:fluttertoast/fluttertoast.dart';
import '../theme/app_colors.dart';

class AppToast {
  AppToast._();

  /// Dark on the light theme and light on the dark one, to stand out. Replaces
  /// a toast that is still there.
  static void show(String message) {
    Fluttertoast.cancel();
    Fluttertoast.showToast(
      msg: message,
      toastLength: Toast.LENGTH_SHORT,
      gravity: ToastGravity.BOTTOM,
      backgroundColor: AppColors.primaryText,
      textColor: AppColors.appBackground,
      fontSize: 14,
    );
  }
}
