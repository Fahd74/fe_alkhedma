import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../application/fcm_poc_cubit.dart';

class FcmPocScreen extends StatefulWidget {
  const FcmPocScreen({super.key});

  @override
  State<FcmPocScreen> createState() => _FcmPocScreenState();
}

class _FcmPocScreenState extends State<FcmPocScreen>
    with WidgetsBindingObserver {
  late final FcmPocCubit _cubit;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _cubit = FcmPocCubit()..initialize();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _cubit.close();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _cubit.refreshPermissionState();
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider.value(
      value: _cubit,
      child: Scaffold(
        appBar: AppBar(title: const Text('اختبار إشعارات FCM')),
        body: BlocConsumer<FcmPocCubit, FcmPocState>(
          listener: (context, state) {
            if (state.errorMessage != null) {
              ScaffoldMessenger.of(
                context,
              ).showSnackBar(SnackBar(content: Text(state.errorMessage!)));
            }
          },
          builder: (context, state) {
            return ListView(
              padding: const EdgeInsets.all(20),
              children: [
                const Text(
                  'هذه شاشة اختبار فقط. لن يرسل التطبيق إشعارات أحداث عمل؛ '
                  'إرسالها مسؤولية الـBackend.',
                ),
                const SizedBox(height: 20),
                if (state.isLoading)
                  const Center(child: CircularProgressIndicator())
                else if (!state.isConfigured)
                  const _StatusCard(
                    title: 'إعداد Firebase غير مكتمل',
                    detail:
                        'شغّل التطبيق بإعدادات Firebase التجريبية الموضحة في '
                        'docs/testing/POC-FCM-01.md.',
                  )
                else if (state.errorMessage != null)
                  _StatusCard(
                    title: 'تعذر تهيئة الاختبار',
                    detail: state.errorMessage!,
                  )
                else ...[
                  _permissionCard(state),
                  const SizedBox(height: 16),
                  _tokenCard(context, state),
                  if (state.messageTitle != null) ...[
                    const SizedBox(height: 16),
                    _StatusCard(
                      title: state.messageTitle!,
                      detail: state.messageBody ?? '',
                    ),
                  ],
                ],
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _permissionCard(FcmPocState state) {
    if (state.hasNotificationPermission) {
      return const _StatusCard(
        title: 'الإذن مسموح',
        detail: 'يمكن للجهاز استقبال إشعارات الاختبار.',
      );
    }
    if (state.hasRequestedPermission) {
      return const _StatusCard(
        title: 'الإذن مرفوض أو غير مفعّل',
        detail:
            'لن نطلب الإذن تلقائيًا مرة أخرى. لتغييره، افتح إعدادات '
            'الإشعارات لهذا التطبيق من إعدادات Android.',
      );
    }
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('السماح بالإشعارات'),
            const SizedBox(height: 8),
            const Text(
              'نحتاج الإذن لعرض إشعار الاختبار على الجهاز. لن يظهر الطلب '
              'إلا بعد ضغطك على الزر.',
            ),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: state.canRequestPermission
                  ? () => _cubit.requestPermission()
                  : null,
              child: const Text('طلب الإذن مرة واحدة'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _tokenCard(BuildContext context, FcmPocState state) {
    final maskedToken = state.maskedToken;
    if (maskedToken == null) {
      return const _StatusCard(
        title: 'رمز الجهاز غير متاح',
        detail: 'يظهر الرمز بعد السماح بالإشعارات وتسجيل الجهاز في FCM.',
      );
    }
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('تم تسجيل الجهاز في FCM'),
            const SizedBox(height: 8),
            SelectableText(maskedToken),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: () async {
                await Clipboard.setData(ClipboardData(text: state.token!));
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('تم نسخ رمز الاختبار.')),
                  );
                }
              },
              icon: const Icon(Icons.copy),
              label: const Text('نسخ الرمز للاختبار'),
            ),
          ],
        ),
      ),
    );
  }
}

class _StatusCard extends StatelessWidget {
  const _StatusCard({required this.title, required this.detail});

  final String title;
  final String detail;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            Text(detail),
          ],
        ),
      ),
    );
  }
}
