import 'package:alternate_app_icon/alternate_app_icon.dart';
import 'package:alternate_app_icon_example/app_icons.g.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  tearDown(() => AlternateAppIcon.setIcon(null));

  group('AlternateAppIcon Integration Tests', () {
    _alternateAppIcon_should_switchToTheAlternateIconAndBack();
  });
}

void _alternateAppIcon_should_switchToTheAlternateIconAndBack() {
  testWidgets('AlternateAppIcon should switch to the alternate icon and back', (
    tester,
  ) async {
    await AlternateAppIcon.setIcon(AppIcons.newYear);
    expect(await AlternateAppIcon.currentIcon(), AppIcons.newYear);

    await AlternateAppIcon.setIcon(null);
    expect(await AlternateAppIcon.currentIcon(), isNull);
  });
}
