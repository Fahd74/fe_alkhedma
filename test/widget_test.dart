import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:fe_alkhedma/main.dart';

void main() {
  testWidgets('Foundation app renders RTL Arabic shell', (WidgetTester tester) async {
    await tester.pumpWidget(const FeAlkhedmaApp());
    await tester.pumpAndSettle();

    expect(find.text('سوق الخدمات المنزلية'), findsOneWidget);
    expect(find.text('تم تهيئة الأساسيات بنجاح'), findsOneWidget);

    final directionality = tester.widget<Directionality>(
      find.byType(Directionality).first,
    );
    expect(directionality.textDirection, TextDirection.rtl);
  });
}
