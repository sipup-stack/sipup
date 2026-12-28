import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:sipup_app/common_components/app_card/app_card.dart';
import 'package:sipup_app/common_components/app_header/app_header.dart';
import 'package:sipup_app/common_components/app_scaffold/app_scaffold.dart';
import 'package:sipup_app/common_components/gradient_button/gradient_button.dart';
import 'package:sipup_app/common_components/labeled_text_field/labeled_text_field.dart';
import 'package:sipup_app/common_components/section_title/section_title.dart';
import 'package:sipup_app/common_components/state_view/state_view.dart';
import 'package:sipup_app/common_components/status_badge/status_badge.dart';
import 'package:sipup_app/core/network/api_exception.dart';
import 'package:sipup_app/core/services/session_service.dart';
import 'package:sipup_app/core/utils/app_snackbar.dart';
import 'package:sipup_app/core/utils/formatters.dart';
import 'package:sipup_app/core/utils/view_state.dart';
import 'package:sipup_app/data/models/account_models.dart';
import 'package:sipup_app/data/repositories/account_repository.dart';
import 'package:sipup_app/utilities/colors_path/colors_path.dart';

/// Help & support: banner, FAQ, contact emails / phone, query form, my queries.
class HelpSupportController extends GetxController {
  final _repo = AccountRepository.to;
  final state = ViewState.loading.obs;
  final error = ''.obs;
  final help = const HelpContent().obs;
  final tickets = <SupportTicket>[].obs;

  static const topics = ['Order issue', 'Payment / refund', 'Subscription', 'Delivery partner', 'Account', 'Other'];
  final topic = topics.first.obs;
  final formKey = GlobalKey<FormState>();
  final message = TextEditingController();
  final email = TextEditingController();
  final orderNo = TextEditingController();
  final isSending = false.obs;

  @override
  void onInit() {
    super.onInit();
    email.text = SessionService.to.user.value?.email ?? '';
    final arg = Get.arguments;
    if (arg is String && arg.isNotEmpty) {
      orderNo.text = arg;
      topic.value = arg.toLowerCase().startsWith('subscription') ? 'Subscription' : 'Order issue';
    }
    load();
  }

  Future<void> load() async {
    try {
      help.value = await _repo.help();
      state.value = ViewState.success;
    } on ApiException catch (e) {
      error.value = e.message;
      state.value = ViewState.error;
    }
    try {
      tickets.assignAll(await _repo.myQueries());
    } catch (_) {}
  }

  Future<void> submit() async {
    if (!(formKey.currentState?.validate() ?? false)) return;
    isSending.value = true;
    try {
      final t = await _repo.submitQuery(subject: topic.value, message: message.text.trim(), email: email.text.trim(), orderNo: orderNo.text.trim());
      tickets.insert(0, t);
      message.clear();
      FocusManager.instance.primaryFocus?.unfocus();
      AppSnackbar.success('Query sent', 'Ticket ${t.ticketNo}. We reply within 24 hours.');
    } on ApiException catch (e) {
      AppSnackbar.error('Could not send', e.message);
    } finally {
      isSending.value = false;
    }
  }

  void mail(String to) => launchUrl(Uri(scheme: 'mailto', path: to, query: 'subject=SipUp support'));
  void call(String phone) => launchUrl(Uri(scheme: 'tel', path: phone.replaceAll(' ', '')));
  void whatsapp(String phone) => launchUrl(Uri.parse('https://wa.me/${phone.replaceAll(RegExp(r'\D'), '')}'), mode: LaunchMode.externalApplication);

  @override
  void onClose() {
    message.dispose();
    email.dispose();
    orderNo.dispose();
    super.onClose();
  }
}

class HelpSupportScreen extends GetView<HelpSupportController> {
  const HelpSupportScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final h = controller.help.value;
      return AppScaffold(
        header: const AppHeader(title: 'Help & support'),
        onRefresh: controller.load,
        children: [
          _banner(h),
          if (controller.state.value == ViewState.error)
            StateView(state: ViewState.error, onRetry: controller.load, errorMessage: controller.error.value, builder: (_) => const SizedBox.shrink()),
          if (h.faq.isNotEmpty) ...[
            const SectionTitle('Frequently asked questions'),
            AppCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  for (final f in h.faq)
                    Theme(
                      data: ThemeData().copyWith(dividerColor: Colors.transparent),
                      child: ExpansionTile(
                        tilePadding: EdgeInsets.symmetric(horizontal: 14.w),
                        childrenPadding: EdgeInsets.fromLTRB(14.w, 0, 14.w, 12.h),
                        expandedAlignment: Alignment.topLeft,
                        title: Text(f.question, style: TextStyle(fontSize: 12.5.sp, fontWeight: FontWeight.w700, color: ColorsPath.textPrimary)),
                        children: [Text(f.answer, style: TextStyle(fontSize: 11.5.sp, color: ColorsPath.textSecondary, height: 1.45))],
                      ),
                    ),
                ],
              ),
            ),
          ],
          const SectionTitle('Contact us'),
          AppCard(
            padding: EdgeInsets.symmetric(vertical: 4.h),
            child: Column(
              children: [
                for (final e in h.emails)
                  ListTile(
                    dense: true,
                    leading: Icon(Icons.mail_outline, color: ColorsPath.primary, size: 20.sp),
                    title: Text(e.label, style: TextStyle(fontSize: 12.sp, fontWeight: FontWeight.w700)),
                    subtitle: Text(e.email, style: TextStyle(fontSize: 11.5.sp, color: ColorsPath.primary)),
                    onTap: () => controller.mail(e.email),
                  ),
                if (h.phone.isNotEmpty)
                  ListTile(
                    dense: true,
                    leading: Icon(Icons.call_outlined, color: ColorsPath.primary, size: 20.sp),
                    title: Text('Call us', style: TextStyle(fontSize: 12.sp, fontWeight: FontWeight.w700)),
                    subtitle: Text('${h.phone}${h.hours.isEmpty ? '' : ' · ${h.hours}'}', style: TextStyle(fontSize: 11.5.sp)),
                    onTap: () => controller.call(h.phone),
                  ),
                if (h.whatsapp.isNotEmpty)
                  ListTile(
                    dense: true,
                    leading: Icon(Icons.chat_outlined, color: ColorsPath.statusGreen, size: 20.sp),
                    title: Text('WhatsApp', style: TextStyle(fontSize: 12.sp, fontWeight: FontWeight.w700)),
                    subtitle: Text(h.whatsapp, style: TextStyle(fontSize: 11.5.sp)),
                    onTap: () => controller.whatsapp(h.whatsapp),
                  ),
              ],
            ),
          ),
          const SectionTitle('Send us your query'),
          _form(),
          if (controller.tickets.isNotEmpty) ...[
            const SectionTitle('My queries'),
            for (final t in controller.tickets) _ticket(t),
          ],
        ],
      );
    });
  }

  Widget _banner(HelpContent h) {
    return Container(
      padding: EdgeInsets.all(18.w),
      decoration: BoxDecoration(
        gradient: const LinearGradient(colors: [ColorsPath.primaryBlue, ColorsPath.aquaBlue]),
        borderRadius: BorderRadius.circular(22.r),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(h.bannerTitle, style: TextStyle(fontSize: 18.sp, fontWeight: FontWeight.w800, color: ColorsPath.white)),
                SizedBox(height: 4.h),
                Text(h.bannerSubtitle.isEmpty ? 'We are here for you every day.' : h.bannerSubtitle,
                    style: TextStyle(fontSize: 11.5.sp, color: ColorsPath.white.withValues(alpha: 0.9))),
              ],
            ),
          ),
          Icon(Icons.support_agent, size: 56.sp, color: ColorsPath.white.withValues(alpha: 0.9)),
        ],
      ),
    );
  }

  Widget _form() {
    return AppCard(
      child: Form(
        key: controller.formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Topic', style: TextStyle(fontSize: 12.sp, fontWeight: FontWeight.w700, color: ColorsPath.textPrimary)),
            SizedBox(height: 6.h),
            Obx(() => Wrap(
                  spacing: 6.w,
                  runSpacing: 6.h,
                  children: [
                    for (final t in HelpSupportController.topics)
                      ChoiceChip(
                        label: Text(t, style: TextStyle(fontSize: 11.sp)),
                        selected: controller.topic.value == t,
                        onSelected: (_) => controller.topic.value = t,
                        selectedColor: ColorsPath.pillBackground,
                      ),
                  ],
                )),
            SizedBox(height: 12.h),
            LabeledTextField(
              label: 'Your query',
              hint: 'Tell us what happened…',
              controller: controller.message,
              maxLines: 4,
              textCapitalization: TextCapitalization.sentences,
              validator: (v) => (v ?? '').trim().length < 10 ? 'Please write at least 10 characters' : null,
            ),
            SizedBox(height: 12.h),
            LabeledTextField(
              label: 'Order / plan number',
              hint: 'e.g. SU123456789',
              controller: controller.orderNo,
              isRequired: false,
              isOptional: true,
            ),
            SizedBox(height: 12.h),
            LabeledTextField(
              label: 'Email for reply',
              hint: 'you@example.com',
              controller: controller.email,
              keyboard: TextInputType.emailAddress,
              isRequired: false,
              isOptional: true,
            ),
            SizedBox(height: 14.h),
            Obx(() => GradientButton(
                  text: 'Submit query',
                  icon: Icons.send_rounded,
                  isLoading: controller.isSending.value,
                  onPressed: controller.isSending.value ? null : controller.submit,
                )),
          ],
        ),
      ),
    );
  }

  Widget _ticket(SupportTicket t) {
    final tone = switch (t.status) { 'resolved' => BadgeTone.success, 'in_progress' => BadgeTone.info, _ => BadgeTone.warning };
    return AppCard(
      padding: EdgeInsets.all(12.w),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Expanded(child: Text('${t.ticketNo} · ${t.subject}', style: TextStyle(fontSize: 12.5.sp, fontWeight: FontWeight.w800))),
            StatusBadge(t.statusLabel, tone: tone),
          ]),
          SizedBox(height: 4.h),
          Text(t.message, style: TextStyle(fontSize: 11.5.sp, color: ColorsPath.textSecondary)),
          Text(DateLabels.relative(t.createdAt), style: TextStyle(fontSize: 10.sp, color: ColorsPath.grey)),
          for (final r in t.replies.where((r) => r.by == 'admin'))
            Container(
              margin: EdgeInsets.only(top: 8.h),
              padding: EdgeInsets.all(10.w),
              decoration: BoxDecoration(color: ColorsPath.pillBackground, borderRadius: BorderRadius.circular(12.r)),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('SipUp support', style: TextStyle(fontSize: 10.5.sp, fontWeight: FontWeight.w800, color: ColorsPath.primary)),
                  Text(r.message, style: TextStyle(fontSize: 11.5.sp, color: ColorsPath.textPrimary)),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
