import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

import 'package:sipup_app/common_components/app_header/app_header.dart';
import 'package:sipup_app/common_components/choice_chips/choice_chips.dart';
import 'package:sipup_app/common_components/state_view/state_view.dart';
import 'package:sipup_app/core/network/api_exception.dart';
import 'package:sipup_app/core/utils/view_state.dart';
import 'package:sipup_app/data/models/account_models.dart';
import 'package:sipup_app/data/repositories/account_repository.dart';
import 'package:sipup_app/utilities/colors_path/colors_path.dart';

class LegalArgs {
  /// 0 = Terms & Conditions, 1 = Privacy Policy.
  final int initialTab;

  /// "terms" for customers, "supplier-terms" / "partner-terms" for partners.
  final String termsKey;

  const LegalArgs({this.initialTab = 0, this.termsKey = 'terms'});
}

/// Terms & Conditions + Privacy Policy (admin-editable, from the API).
class LegalController extends GetxController {
  late final LegalArgs args;
  final tab = 0.obs;
  final state = ViewState.loading.obs;
  final error = ''.obs;
  final docs = <int, LegalDocument>{}.obs;

  @override
  void onInit() {
    super.onInit();
    args = Get.arguments is LegalArgs ? Get.arguments as LegalArgs : const LegalArgs();
    tab.value = args.initialTab;
    load();
  }

  Future<void> load() async {
    state.value = ViewState.loading;
    try {
      final key = tab.value == 0 ? args.termsKey : 'privacy';
      docs[tab.value] = docs[tab.value] ?? await AccountRepository.to.legal(key);
      state.value = ViewState.success;
    } on ApiException catch (e) {
      error.value = e.message;
      state.value = ViewState.error;
    }
  }

  void select(int i) {
    tab.value = i;
    load();
  }

  /// Full text for the Terms dialog on signup forms.
  static Future<LegalDocument?> fetch(String key) async {
    try {
      return await AccountRepository.to.legal(key);
    } catch (_) {
      return null;
    }
  }
}

class LegalScreen extends GetView<LegalController> {
  const LegalScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: ColorsPath.background,
      body: SafeArea(
        child: Column(
          children: [
            const AppHeader(title: 'Terms & Privacy'),
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 16.w),
              child: Obx(() => SegmentedTabs(
                    options: const ['Terms & Conditions', 'Privacy Policy'],
                    selectedIndex: controller.tab.value,
                    onChanged: controller.select,
                  )),
            ),
            Expanded(
              child: Obx(() {
                final doc = controller.docs[controller.tab.value];
                if (controller.state.value != ViewState.success || doc == null) {
                  return StateView(
                    state: controller.state.value == ViewState.success ? ViewState.loading : controller.state.value,
                    onRetry: controller.load,
                    errorMessage: controller.error.value,
                    builder: (_) => const SizedBox.shrink(),
                  );
                }
                return LegalBody(doc: doc);
              }),
            ),
          ],
        ),
      ),
    );
  }
}

/// Sections of a legal document (also used inside the signup Terms dialog).
class LegalBody extends StatelessWidget {
  final LegalDocument doc;
  final bool shrinkWrap;

  const LegalBody({super.key, required this.doc, this.shrinkWrap = false});

  @override
  Widget build(BuildContext context) {
    return ListView(
      shrinkWrap: shrinkWrap,
      padding: EdgeInsets.all(16.w),
      children: [
        Text(doc.title, style: TextStyle(fontSize: 17.sp, fontWeight: FontWeight.w800, color: ColorsPath.textPrimary)),
        if (doc.updatedOn.isNotEmpty) Text('Last updated: ${doc.updatedOn}', style: TextStyle(fontSize: 10.5.sp, color: ColorsPath.grey)),
        SizedBox(height: 12.h),
        for (final s in doc.sections) ...[
          Text(s.heading, style: TextStyle(fontSize: 13.sp, fontWeight: FontWeight.w800, color: ColorsPath.textPrimary)),
          SizedBox(height: 4.h),
          Text(s.body, style: TextStyle(fontSize: 12.sp, color: ColorsPath.textSecondary, height: 1.5)),
          SizedBox(height: 14.h),
        ],
      ],
    );
  }
}
