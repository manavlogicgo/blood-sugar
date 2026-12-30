// ============================================================
// config_packages.dart — Central Barrel Export
// ============================================================
export 'dart:async';
export 'dart:convert';
export 'dart:io' hide HeaderValue;

export 'package:flutter/foundation.dart';
export 'package:flutter/material.dart';
export 'package:flutter/services.dart';
export 'package:get/get.dart';
export 'package:flutter_screenutil/flutter_screenutil.dart';
export 'package:shared_preferences/shared_preferences.dart';
export 'package:intl/intl.dart' hide TextDirection;

// Theme & Constants
export '../theme/app_colors.dart';
export '../theme/text_styles.dart';
export '../constant/app_assets.dart';
export '../constant/app_strings.dart';
export '../constant/app_constant.dart';
export '../constant/font_sizes.dart';

// Utils
export 'pref_service.dart';
export 'app_toast.dart';
export 'common_text.dart';
export 'common_appbar.dart';
export 'common_button.dart';
export 'common_switch.dart';
export 'common_textfield.dart';
export 'rate_us_sheet.dart';
export 'share_helper.dart';
export 'status_bar_color.dart';

// Services
export '../services/log_event_manager.dart';
export '../services/analytics/analytics_screen.dart';
export '../services/analytics/screen_analytics_mixin.dart';
export '../services/ad_service/ad_label_key.dart';
export '../services/ad_service/ad_services.dart';
export '../services/ad_service/dynamic_ad_widget.dart';
