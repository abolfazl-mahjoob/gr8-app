import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:gr8_app/app/app.dart';
import 'package:gr8_app/app/bootstrap/dependencies.dart';

void main() {
  testWidgets('application starts at its foundation route', (tester) async {
    configureDependencies();
    addTearDown(GetIt.instance.reset);
    await tester.pumpWidget(const Gr8App());
    await tester.pumpAndSettle();
    expect(find.text('GR8'), findsOneWidget);
  });
}
