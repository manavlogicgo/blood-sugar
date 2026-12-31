import 'package:fluttertoast/fluttertoast.dart';
import '../theme/app_colors.dart';

class AppToast {
  AppToast._();

  static void show(String message) {
    Fluttertoast.showToast(
      msg: message,
      toastLength: Toast.LENGTH_SHORT,
      gravity: ToastGravity.BOTTOM,
      backgroundColor: AppColors.cardSurfaceElevated,
      textColor: AppColors.primaryText,
      fontSize: 14,
    );
  }
}
