import 'package:alternate_app_icon/alternate_app_icon.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

const MethodChannel _channel = MethodChannel('alternate_app_icon');

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  tearDown(() => _messenger.setMockMethodCallHandler(_channel, null));

  group('AlternateAppIcon Tests', () {
    _alternateAppIcon_should_sendTheNameToSetIcon();
    _alternateAppIcon_should_sendNullToSetThePrimaryIcon();
    _alternateAppIcon_should_returnTheCurrentIcon();
    _alternateAppIcon_should_returnTheAvailableIcons();
    _alternateAppIcon_should_returnAnEmptyListWhenThePlatformSendsNoIcons();
    _alternateAppIcon_should_returnTrueWhenThePlatformSupportsIcons();
    _alternateAppIcon_should_returnFalseWhenThePlatformSendsNoAnswer();
    _alternateAppIcon_should_returnFalseWithoutThePlugin();
    _alternateAppIcon_should_mapAMissingPluginToUnsupported();
    _alternateAppIcon_should_mapTheUnsupportedCode();
    _alternateAppIcon_should_mapTheUnknownIconCode();
    _alternateAppIcon_should_mapOtherCodesToPlatform();
  });
}

TestDefaultBinaryMessenger get _messenger {
  return TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
}

List<MethodCall> _answer(Object? result) {
  final List<MethodCall> calls = [];
  _messenger.setMockMethodCallHandler(_channel, (call) async {
    calls.add(call);
    return result;
  });

  return calls;
}

void _fail(String code) {
  _messenger.setMockMethodCallHandler(_channel, (call) async {
    throw PlatformException(code: code, message: 'reason');
  });
}

void _alternateAppIcon_should_sendTheNameToSetIcon() {
  test('AlternateAppIcon should send the name to setIcon', () async {
    final List<MethodCall> calls = _answer(null);

    await AlternateAppIcon.setIcon('newYear');

    expect(calls.single.method, 'setIcon');
    expect(calls.single.arguments, {'name': 'newYear'});
  });
}

void _alternateAppIcon_should_sendNullToSetThePrimaryIcon() {
  test('AlternateAppIcon should send null to set the primary icon', () async {
    final List<MethodCall> calls = _answer(null);

    await AlternateAppIcon.setIcon(null);

    expect(calls.single.arguments, {'name': null});
  });
}

void _alternateAppIcon_should_returnTheCurrentIcon() {
  test('AlternateAppIcon should return the current icon', () async {
    final List<MethodCall> calls = _answer('newYear');

    final String? icon = await AlternateAppIcon.currentIcon();

    expect(icon, 'newYear');
    expect(calls.single.method, 'currentIcon');
  });
}

void _alternateAppIcon_should_returnTheAvailableIcons() {
  test('AlternateAppIcon should return the available icons', () async {
    final List<MethodCall> calls = _answer(<Object?>['newYear', 'summer']);

    final List<String> icons = await AlternateAppIcon.availableIcons();

    expect(icons, ['newYear', 'summer']);
    expect(calls.single.method, 'availableIcons');
  });
}

void _alternateAppIcon_should_returnAnEmptyListWhenThePlatformSendsNoIcons() {
  test(
    'AlternateAppIcon should return an empty list when the platform sends no '
    'icons',
    () async {
      _answer(null);

      final List<String> icons = await AlternateAppIcon.availableIcons();

      expect(icons, isEmpty);
    },
  );
}

void _alternateAppIcon_should_returnTrueWhenThePlatformSupportsIcons() {
  test(
    'AlternateAppIcon should return true when the platform supports icons',
    () async {
      final List<MethodCall> calls = _answer(true);

      final bool isSupported = await AlternateAppIcon.isSupported();

      expect(isSupported, isTrue);
      expect(calls.single.method, 'isSupported');
    },
  );
}

void _alternateAppIcon_should_returnFalseWhenThePlatformSendsNoAnswer() {
  test(
    'AlternateAppIcon should return false when the platform sends no answer',
    () async {
      _answer(null);

      final bool isSupported = await AlternateAppIcon.isSupported();

      expect(isSupported, isFalse);
    },
  );
}

void _alternateAppIcon_should_returnFalseWithoutThePlugin() {
  test('AlternateAppIcon should return false without the plugin', () async {
    final bool isSupported = await AlternateAppIcon.isSupported();

    expect(isSupported, isFalse);
  });
}

void _alternateAppIcon_should_mapAMissingPluginToUnsupported() {
  test('AlternateAppIcon should map a missing plugin to unsupported', () async {
    await expectLater(
      AlternateAppIcon.setIcon('newYear'),
      throwsA(
        isA<AlternateAppIconException>().having(
          (error) => error.failure,
          'failure',
          AlternateAppIconFailure.unsupported,
        ),
      ),
    );
  });
}

void _alternateAppIcon_should_mapTheUnsupportedCode() {
  test('AlternateAppIcon should map the unsupported code', () async {
    _fail('unsupported');

    await expectLater(
      AlternateAppIcon.setIcon('newYear'),
      throwsA(_failure(AlternateAppIconFailure.unsupported)),
    );
  });
}

void _alternateAppIcon_should_mapTheUnknownIconCode() {
  test('AlternateAppIcon should map the unknown_icon code', () async {
    _fail('unknown_icon');

    await expectLater(
      AlternateAppIcon.setIcon('missing'),
      throwsA(_failure(AlternateAppIconFailure.unknownIcon)),
    );
  });
}

void _alternateAppIcon_should_mapOtherCodesToPlatform() {
  test('AlternateAppIcon should map other codes to platform', () async {
    _fail('error');

    await expectLater(
      AlternateAppIcon.currentIcon(),
      throwsA(_failure(AlternateAppIconFailure.platform)),
    );
  });
}

Matcher _failure(AlternateAppIconFailure failure) {
  return isA<AlternateAppIconException>()
      .having((error) => error.failure, 'failure', failure)
      .having((error) => error.message, 'message', 'reason');
}
