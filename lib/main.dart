import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

import 'package:sipup_app/app/bindings/initial_binding.dart';
import 'package:sipup_app/app/routes/app_pages.dart';
import 'package:sipup_app/app/routes/app_routes.dart';
import 'package:sipup_app/app/theme/app_theme.dart';
import 'package:sipup_app/core/services/push_service.dart';
import 'package:sipup_app/core/storage/local_storage_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Token + saved session must be ready before the first API call.
  await Get.putAsync(() => LocalStorageService().init(), permanent: true);
  // Push (optional Firebase keys) + the delivery-request ring channel.
  await Get.putAsync(() => PushService().init(), permanent: true);
  runApp(const SipUpApp());
}

class SipUpApp extends StatelessWidget {
  const SipUpApp({super.key});

  @override
  Widget build(BuildContext context) {
    // designSize = flutter_screenutil's default (360 × 690). The existing
    // screens were tuned against it, so it is set explicitly – changing it
    // would rescale every screen.
    return ScreenUtilInit(
      designSize: const Size(360, 690),
      minTextAdapt: true,
      splitScreenMode: true,
      builder: (context, child) => GetMaterialApp(
        title: 'SipUp',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        initialBinding: InitialBinding(),
        initialRoute: Routes.splash,
        getPages: AppPages.pages,
        defaultTransition: Transition.cupertino,
      ),
    );
  }
}
