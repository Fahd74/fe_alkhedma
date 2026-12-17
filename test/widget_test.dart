import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:fe_alkhedma/core/config/app_config.dart';
import 'package:fe_alkhedma/core/di/injection_container.dart';
import 'package:fe_alkhedma/features/authentication/application/auth_cubit.dart';
import 'package:fe_alkhedma/main.dart';

void main() {
  testWidgets('app opens the Arabic RTL sign-in flow', (
    WidgetTester tester,
  ) async {
    await initDependencies(
      config: const AppConfig(apiBaseUrl: '', environment: 'test'),
    );
    addTearDown(() async {
      if (sl.isRegistered<AuthCubit>()) await sl<AuthCubit>().close();
      await sl.reset();
    });

    await tester.pumpWidget(const FeAlkhedmaApp());
    await tester.pumpAndSettle();

    expect(find.text('تسجيل الدخول'), findsOneWidget);
    expect(find.text('سجّل دخولك لمتابعة خدماتك'), findsOneWidget);
    expect(find.text('تم تهيئة الأساسيات بنجاح'), findsNothing);

    final directionality = tester.widget<Directionality>(
      find.byType(Directionality).first,
    );
    expect(directionality.textDirection, TextDirection.rtl);
  });
}
