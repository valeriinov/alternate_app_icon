import 'dart:io';

import 'package:alternate_app_icon/src/generator/config/icon_names.dart';
import 'package:alternate_app_icon/src/generator/generate_command.dart';
import 'package:alternate_app_icon/src/generator/generator_exception.dart';
import 'package:alternate_app_icon/src/generator/icon_generator.dart';
import 'package:alternate_app_icon/src/generator/ios/xcode_project.dart';
import 'package:alternate_app_icon/src/generator/output/source_images.dart';
import 'package:image/image.dart';
import 'package:test/test.dart';

const String _kotlinDir = 'android/app/src/main/kotlin/com/example/app';
const String _manifest = 'android/app/src/main/AndroidManifest.xml';
const String _res = 'android/app/src/main/res';

void main() {
  group('Icon generator tests', () {
    _generator_should_writeTheExpectedFiles();
    _generator_should_placeTheLauncherActivityBeforeTheAliases();
    _generator_should_keepTheFormattingAndTheAppLinkFilter();
    _generator_should_padTheAdaptiveLayersToTheVisibleArea();
    _generator_should_cutTheLegacyIconFromTheIosPng();
    _generator_should_writeOnlyTheRunnerXcconfigs();
    _generator_should_leaveThePrimaryIconAlone();
    _generator_should_changeNothingOnTheSecondRun();
    _generator_should_replaceTheBlockWhenAnIconIsAdded();
    _generator_should_failWithGitMvWhenTheClassIsMissing();
    _generator_should_failOnInvalidConfig();
    _generator_should_failOnAnInvalidManifest();
    _generator_should_failOnAnIncompleteXcconfigBlock();
    _generator_should_failOnAPngThatIsNot1024();
    _generator_should_ignoreAForeignAliasAboveTheLauncherActivity();
    _generator_should_keepThePackageOfTheActivityName();
    _generator_should_dropLauncherWhenTheFilterHasInfo();
    _generator_should_warnWhenRunnerBuildSettingsOverrideTheNames();
    _generator_should_failWhenAnIconLeavesTheConfig();
    _xcodeProject_should_resolveTheFlutterFolderFallback();
    _iconNames_should_rejectNamesThatBreakTheGeneratedCode();
    _generateCommand_should_returnTheExitCode();
    _generateCommand_should_returnOneOnAFileSystemError();
    _sourceImages_should_averageAThinLineWhenDownscaled();
    _sourceImages_should_keepEdgeColourOverTransparentPixels();
  });
}

void _sourceImages_should_averageAThinLineWhenDownscaled() {
  test('_sourceImages_should_averageAThinLineWhenDownscaled', () {
    final Image source = Image(width: 1024, height: 1024);
    fill(source, color: ColorRgb8(0, 0, 0));
    for (int y = 0; y < 1024; y++) {
      source.setPixelRgb(512, y, 255, 255, 255);
    }

    final Image scaled = SourceImages.downscale(source, 288);

    final List<num> row = [
      for (int x = 0; x < 288; x++) scaled.getPixel(x, 100).r,
    ];
    final num lineSum = row.reduce((a, b) => a + b);
    final num brightest = row.reduce((a, b) => a > b ? a : b);
    expect(brightest, inExclusiveRange(0, 255));
    expect(lineSum, closeTo(255 * 288 / 1024, 20));
  });
}

void _sourceImages_should_keepEdgeColourOverTransparentPixels() {
  test('_sourceImages_should_keepEdgeColourOverTransparentPixels', () {
    final Image source = Image(width: 1024, height: 1024, numChannels: 4);
    fill(source, color: ColorRgba8(0, 0, 0, 0));
    fillRect(
      source,
      x1: 0,
      y1: 0,
      x2: 513,
      y2: 1023,
      color: ColorRgba8(255, 255, 255, 255),
    );

    final Image scaled = SourceImages.downscale(source, 288);

    final Pixel edge = scaled.getPixel(144, 100);
    expect(edge.a, inExclusiveRange(0, 255));
    expect(edge.r, greaterThanOrEqualTo(250));
    expect(edge.g, greaterThanOrEqualTo(250));
    expect(edge.b, greaterThanOrEqualTo(250));
  });
}

void _generator_should_writeTheExpectedFiles() {
  test('_generator_should_writeTheExpectedFiles', () {
    _withProject((dir) {
      final GeneratorReport report = IconGenerator(dir.path).run();

      expect(report.changedFiles, isNotEmpty);
      for (final String density in _densities) {
        for (final String suffix in ['', '_foreground', '_background']) {
          expect(
            _exists(
              dir,
              '$_res/mipmap-$density/ic_launcher_new_year$suffix.png',
            ),
            isTrue,
          );
        }
      }
      expect(
        _exists(dir, '$_res/mipmap-anydpi-v26/ic_launcher_new_year.xml'),
        isTrue,
      );
      expect(
        _exists(dir, '$_res/mipmap-anydpi-v26/ic_launcher_spring_sale.xml'),
        isTrue,
      );
      expect(
        _read(dir, '$_res/mipmap-anydpi-v26/ic_launcher_new_year.xml'),
        contains('@mipmap/ic_launcher_new_year_foreground'),
      );
      expect(
        _exists(
          dir,
          'ios/Runner/Assets.xcassets/newYear.appiconset/newYear.png',
        ),
        isTrue,
      );
      final String contents = _read(
        dir,
        'ios/Runner/Assets.xcassets/newYear.appiconset/Contents.json',
      );
      expect(contents, contains('"size": "1024x1024"'));
      expect(contents, contains('"platform": "ios"'));
      expect(
        _read(dir, 'lib/app_icons.g.dart'),
        contains("static const String newYear = 'newYear';"),
      );
      expect(
        _read(dir, 'lib/app_icons.g.dart'),
        contains("static const String springSale = 'springSale';"),
      );
    });
  });
}

void _generator_should_placeTheLauncherActivityBeforeTheAliases() {
  test('_generator_should_placeTheLauncherActivityBeforeTheAliases', () {
    _withProject((dir) {
      IconGenerator(dir.path).run();
      final String text = _read(dir, _manifest);

      final int appActivity = text.indexOf('android:name=".AppActivity"');
      final int intermediate = text.indexOf(
        'AlternateAppIconLauncherActivity"',
      );
      final int primary = text.indexOf('android:name=".MainActivity"');
      final int alternate = text.indexOf(
        'android:name=".AlternateAppIconNewYear"',
      );
      expect(appActivity, greaterThanOrEqualTo(0));
      expect(intermediate, greaterThan(appActivity));
      expect(primary, greaterThan(intermediate));
      expect(alternate, greaterThan(primary));
      final String beforeBlock = text.substring(
        0,
        text.indexOf('<!-- alternate_app_icon:start -->'),
      );
      expect(beforeBlock, isNot(contains('category.LAUNCHER')));
      expect(beforeBlock, contains('android.intent.category.INFO'));
      expect(
        text,
        contains(
          'android:icon="@mipmap/ic_launcher"\n            android:target',
        ),
      );
      expect(
        text,
        contains(
          'android:name="alternate_app_icon.primary" android:value="true"',
        ),
      );
      expect(
        text,
        contains(
          'android:name="alternate_app_icon.icon" android:value="newYear"',
        ),
      );
      expect(text, contains('android:icon="@mipmap/ic_launcher_spring_sale"'));
      expect(
        text,
        contains(r'android:taskAffinity="${applicationId}.alternate_app_icon"'),
      );
    });
  });
}

void _generator_should_keepTheFormattingAndTheAppLinkFilter() {
  test('_generator_should_keepTheFormattingAndTheAppLinkFilter', () {
    _withProject((dir) {
      IconGenerator(dir.path).run();
      final String text = _read(dir, _manifest);

      expect(
        text,
        contains('<action android:name="android.intent.action.MAIN"/>'),
      );
      expect(
        text,
        contains('<data android:scheme="https" android:host="example.com" />'),
      );
      expect(text, contains('<intent-filter android:autoVerify="true">'));
      expect(
        text,
        contains(
          '<meta-data android:name="flutterEmbedding" android:value="2" />',
        ),
      );
    });
  });
}

void _generator_should_padTheAdaptiveLayersToTheVisibleArea() {
  test('_generator_should_padTheAdaptiveLayersToTheVisibleArea', () {
    _withProject((dir) {
      IconGenerator(dir.path).run();

      final Image foreground = _png(
        dir,
        '$_res/mipmap-mdpi/ic_launcher_new_year_foreground.png',
      );
      expect(foreground.width, 108);
      expect(foreground.getPixel(17, 17).a, 0);
      expect(foreground.getPixel(54, 54).b, 255);
      expect(foreground.getPixel(54, 54).a, 255);
      final Image xxxhdpi = _png(
        dir,
        '$_res/mipmap-xxxhdpi/ic_launcher_new_year_foreground.png',
      );
      expect(xxxhdpi.width, 432);
      expect(xxxhdpi.getPixel(71, 71).a, 0);
      expect(xxxhdpi.getPixel(73, 73).a, 255);

      final Image colour = _png(
        dir,
        '$_res/mipmap-mdpi/ic_launcher_new_year_background.png',
      );
      expect(colour.getPixel(0, 0).r, 255);
      expect(colour.getPixel(54, 54).r, 255);
      expect(colour.getPixel(0, 0).g, 255);

      final Image padded = _png(
        dir,
        '$_res/mipmap-mdpi/ic_launcher_spring_sale_background.png',
      );
      expect(padded.getPixel(0, 0).r, 0x11);
      expect(padded.getPixel(0, 0).b, 0x33);
      expect(padded.getPixel(54, 54).g, 255);
      expect(padded.getPixel(54, 54).r, 0);
      final Image smallInset = _png(
        dir,
        '$_res/mipmap-mdpi/ic_launcher_spring_sale_foreground.png',
      );
      expect(smallInset.getPixel(9, 9).a, 255);
      expect(smallInset.getPixel(7, 7).a, 0);
    });
  });
}

void _generator_should_cutTheLegacyIconFromTheIosPng() {
  test('_generator_should_cutTheLegacyIconFromTheIosPng', () {
    _withProject((dir) {
      IconGenerator(dir.path).run();

      final Image legacy = _png(
        dir,
        '$_res/mipmap-hdpi/ic_launcher_new_year.png',
      );
      expect(legacy.width, 72);
      expect(legacy.height, 72);
      expect(legacy.getPixel(36, 36).r, 255);
      expect(legacy.getPixel(36, 36).b, 0);
      final Image ios = _png(
        dir,
        'ios/Runner/Assets.xcassets/newYear.appiconset/newYear.png',
      );
      expect(ios.width, 1024);
      expect(ios.numChannels, 3);
    });
  });
}

void _generator_should_writeOnlyTheRunnerXcconfigs() {
  test('_generator_should_writeOnlyTheRunnerXcconfigs', () {
    _withProject((dir) {
      IconGenerator(dir.path).run();

      const String line =
          'ASSETCATALOG_COMPILER_ALTERNATE_APPICON_NAMES = newYear springSale';
      for (final String name in ['Debug', 'Release', 'Dev']) {
        final String text = _read(dir, 'ios/Flutter/$name.xcconfig');
        expect(
          text,
          contains(
            '// alternate_app_icon:start\n$line\n// alternate_app_icon:end\n',
          ),
        );
      }
      expect(
        _read(dir, 'ios/Flutter/Tests.xcconfig'),
        isNot(contains('alternate_app_icon')),
      );
      expect(
        _read(dir, 'ios/Flutter/Debug.xcconfig'),
        startsWith('#include "Generated.xcconfig"\n'),
      );
    });
  });
}

void _generator_should_leaveThePrimaryIconAlone() {
  test('_generator_should_leaveThePrimaryIconAlone', () {
    _withProject((dir) {
      final File primary = File('${dir.path}/$_res/mipmap-mdpi/ic_launcher.png')
        ..createSync(recursive: true)
        ..writeAsBytesSync([1, 2, 3]);
      final File iosPrimary =
          File(
              '${dir.path}/ios/Runner/Assets.xcassets/AppIcon.appiconset/Contents.json',
            )
            ..createSync(recursive: true)
            ..writeAsStringSync('{}');

      IconGenerator(dir.path).run();

      expect(primary.readAsBytesSync(), [1, 2, 3]);
      expect(iosPrimary.readAsStringSync(), '{}');
    });
  });
}

void _generator_should_changeNothingOnTheSecondRun() {
  test('_generator_should_changeNothingOnTheSecondRun', () {
    _withProject((dir) {
      IconGenerator(dir.path).run();
      final Map<String, List<int>> before = _snapshot(dir);

      final GeneratorReport second = IconGenerator(dir.path).run();

      expect(second.changedFiles, isEmpty);
      expect(_snapshot(dir), before);
    });
  });
}

void _generator_should_replaceTheBlockWhenAnIconIsAdded() {
  test('_generator_should_replaceTheBlockWhenAnIconIsAdded', () {
    _withProject((dir) {
      File('${dir.path}/pubspec.yaml').writeAsStringSync(
        _pubspec.replaceAll(RegExp(r'  springSale:[\s\S]*$'), ''),
      );
      IconGenerator(dir.path).run();
      File('${dir.path}/pubspec.yaml').writeAsStringSync(_pubspec);

      IconGenerator(dir.path).run();
      final String manifest = _read(dir, _manifest);

      expect(
        '<!-- alternate_app_icon:start -->'.allMatches(manifest),
        hasLength(1),
      );
      expect(manifest, contains('AlternateAppIconSpringSale'));
      expect(
        _read(dir, 'ios/Flutter/Dev.xcconfig'),
        contains('APPICON_NAMES = newYear springSale\n'),
      );
    });
  });
}

void _generator_should_failWithGitMvWhenTheClassIsMissing() {
  test('_generator_should_failWithGitMvWhenTheClassIsMissing', () {
    _withProject((dir) {
      File('${dir.path}/$_kotlinDir/AppActivity.kt')
          .renameSync('${dir.path}/$_kotlinDir/MainActivity.kt');
      final String manifestBefore = _read(dir, _manifest);

      expect(
        () => IconGenerator(dir.path).run(),
        throwsA(
          isA<GeneratorException>().having(
            (e) => e.message,
            'message',
            allOf(
              contains(
                'git mv $_kotlinDir/MainActivity.kt $_kotlinDir/AppActivity.kt',
              ),
              contains('rename the class inside'),
            ),
          ),
        ),
      );
      expect(_read(dir, _manifest), manifestBefore);
      expect(_exists(dir, 'lib/app_icons.g.dart'), isFalse);
    });
  });
}

void _generator_should_failOnInvalidConfig() {
  test('_generator_should_failOnInvalidConfig', () {
    final Map<String, String> cases = {
      'is required': _pubspec.replaceAll('activity: AppActivity', ''),
      'is not a known option': _pubspec.replaceAll('inset: 9', 'insett: 9'),
      'inset must be': _pubspec.replaceAll('inset: 9', 'inset: 60'),
      'background_pad_color is required': _pubspec.replaceAll(
        "        background_pad_color: '#112233'\n",
        '',
      ),
      'applies only to a PNG': _pubspec.replaceAll(
        "background: '#FFFFFF'",
        "background: '#FFFFFF'\n        background_pad_color: '#000000'",
      ),
      'the name must be lowerCamelCase': _pubspec.replaceAll(
        'newYear:',
        'New_Year:',
      ),
      'does not exist': _pubspec.replaceAll(
        'assets/new_year_ios.png',
        'assets/missing.png',
      ),
      'has no `alternate_app_icon:` section': 'name: x\n',
      'the name clashes with a member of Object': _pubspec.replaceAll(
        'newYear:',
        'hashCode:',
      ),
      'the name would overwrite the ic_launcher_round': _pubspec.replaceAll(
        'newYear:',
        'round:',
      ),
    };
    for (final MapEntry<String, String> entry in cases.entries) {
      _withProject((dir) {
        File('${dir.path}/pubspec.yaml').writeAsStringSync(entry.value);

        expect(
          () => IconGenerator(dir.path).run(),
          throwsA(
            isA<GeneratorException>().having(
              (e) => e.message,
              'message',
              contains(entry.key),
            ),
          ),
          reason: entry.key,
        );
      });
    }
  });
}

void _generator_should_failOnAnInvalidManifest() {
  test('_generator_should_failOnAnInvalidManifest', () {
    const String launcher =
        '<category android:name="android.intent.category.LAUNCHER"/>';
    final Map<String, String> cases = {
      'is not valid XML': '<manifest><application>',
      'has an incomplete alternate_app_icon block': _manifestSource
          .replaceFirst(
            '        <meta-data',
            '        <!-- alternate_app_icon:start -->\n        <meta-data',
          ),
      'has no android:icon': _manifestSource.replaceFirst(
        '\n        android:icon="@mipmap/ic_launcher"',
        '',
      ),
      'has both .AppActivity and .MainActivity': _manifestSource.replaceFirst(
        '        <meta-data',
        '        <activity android:name=".AppActivity" />\n        <meta-data',
      ),
      'The activity .MainActivity has no MAIN intent filter': _manifestSource
          .replaceFirst(
            'android.intent.action.MAIN',
            'android.intent.action.VIEW',
          ),
      'has no <activity> named .AppActivity or .MainActivity': _manifestSource
          .replaceFirst('.MainActivity', '.OtherActivity'),
    };
    expect(launcher, isNotEmpty);
    for (final MapEntry<String, String> entry in cases.entries) {
      _withProject((dir) {
        File('${dir.path}/$_manifest').writeAsStringSync(entry.value);

        _expectGeneratorFailure(dir, entry.key);
      });
    }
  });
}

void _generator_should_failOnAnIncompleteXcconfigBlock() {
  test('_generator_should_failOnAnIncompleteXcconfigBlock', () {
    _withProject((dir) {
      _write(
        dir,
        'ios/Flutter/Debug.xcconfig',
        '#include "Generated.xcconfig"\n// alternate_app_icon:start\n',
      );

      _expectGeneratorFailure(
        dir,
        'An xcconfig file has an incomplete alternate_app_icon block',
      );
    });
  });
}

void _generator_should_failOnAPngThatIsNot1024() {
  test('_generator_should_failOnAPngThatIsNot1024', () {
    _withProject((dir) {
      _writePng(
        dir,
        'assets/new_year_ios.png',
        ColorRgba8(255, 0, 0, 255),
        size: 512,
      );

      _expectGeneratorFailure(dir, 'newYear.ios');
      _expectGeneratorFailure(dir, 'is 512x512, it must be 1024x1024');
    });
  });
}

void _generator_should_ignoreAForeignAliasAboveTheLauncherActivity() {
  test('_generator_should_ignoreAForeignAliasAboveTheLauncherActivity', () {
    _withProject((dir) {
      _write(
        dir,
        _manifest,
        _manifestSource.replaceFirst(
          '        <activity\n',
          '        <activity-alias\n'
              '            android:name=".ShareAlias"\n'
              '            android:targetActivity=".ShareActivity" />\n'
              '        <activity\n',
        ),
      );

      IconGenerator(dir.path).run();
      final String text = _read(dir, _manifest);

      expect(text, contains('android:name=".ShareAlias"'));
      expect(text, contains('android:name=".AlternateAppIconNewYear"'));
    });
  });
}

void _generator_should_keepThePackageOfTheActivityName() {
  test('_generator_should_keepThePackageOfTheActivityName', () {
    _withProject((dir) {
      _write(
        dir,
        _manifest,
        _manifestSource.replaceFirst(
          'android:name=".MainActivity"',
          'android:name="com.example.app.MainActivity"',
        ),
      );

      IconGenerator(dir.path).run();
      final String first = _read(dir, _manifest);
      final GeneratorReport second = IconGenerator(dir.path).run();

      expect(first, contains('android:name="com.example.app.AppActivity"'));
      expect(first, contains('android:name="com.example.app.MainActivity"'));
      expect(first, isNot(contains('android:name=".AppActivity"')));
      expect(first, isNot(contains('android:name=".MainActivity"')));
      expect(second.changedFiles, isEmpty);
    });
  });
}

void _generator_should_dropLauncherWhenTheFilterHasInfo() {
  test('_generator_should_dropLauncherWhenTheFilterHasInfo', () {
    _withProject((dir) {
      _write(
        dir,
        _manifest,
        _manifestSource.replaceFirst(
          '<category android:name="android.intent.category.LAUNCHER"/>',
          '<category android:name="android.intent.category.INFO"/>\n'
              '                '
              '<category android:name="android.intent.category.LAUNCHER"/>',
        ),
      );

      IconGenerator(dir.path).run();
      final String text = _read(dir, _manifest);
      final String beforeBlock = text.substring(
        0,
        text.indexOf('<!-- alternate_app_icon:start -->'),
      );

      expect(beforeBlock, isNot(contains('category.LAUNCHER')));
      expect(
        'android.intent.category.INFO'.allMatches(beforeBlock),
        hasLength(1),
      );
    });
  });
}

void _generator_should_warnWhenRunnerBuildSettingsOverrideTheNames() {
  test('_generator_should_warnWhenRunnerBuildSettingsOverrideTheNames', () {
    _withProject((dir) {
      final GeneratorReport clean = IconGenerator(dir.path).run();
      _write(
        dir,
        'ios/Runner.xcodeproj/project.pbxproj',
        _pbxproj(keyIn: {20}),
      );
      final GeneratorReport runner = IconGenerator(dir.path).run();
      _write(
        dir,
        'ios/Runner.xcodeproj/project.pbxproj',
        _pbxproj(keyIn: {23}),
      );
      final GeneratorReport otherTarget = IconGenerator(dir.path).run();

      expect(clean.warnings, isEmpty);
      expect(runner.warnings, hasLength(1));
      expect(runner.warnings.single, contains('overrides the xcconfig value'));
      expect(otherTarget.warnings, isEmpty);
    });
  });
}

void _generator_should_failWhenAnIconLeavesTheConfig() {
  test('_generator_should_failWhenAnIconLeavesTheConfig', () {
    _withProject((dir) {
      IconGenerator(dir.path).run();
      final String manifestBefore = _read(dir, _manifest);
      File('${dir.path}/pubspec.yaml').writeAsStringSync(
        _pubspec.replaceAll(RegExp(r'  springSale:[\s\S]*$'), ''),
      );

      _expectGeneratorFailure(dir, '`springSale`');
      _expectGeneratorFailure(dir, 'Aliases must stay in the manifest');
      expect(_read(dir, _manifest), manifestBefore);
    });
  });
}

void _xcodeProject_should_resolveTheFlutterFolderFallback() {
  test('_xcodeProject_should_resolveTheFlutterFolderFallback', () {
    _withProject((dir) {
      expect(
        XcodeProject.resolve(dir.path, 'Flutter/Debug.xcconfig'),
        'ios/Flutter/Debug.xcconfig',
      );
      expect(
        XcodeProject.resolve(dir.path, 'Config/Debug.xcconfig'),
        'ios/Flutter/Debug.xcconfig',
      );
      expect(
        () => XcodeProject.resolve(dir.path, 'Config/Missing.xcconfig'),
        throwsA(
          isA<GeneratorException>().having(
            (e) => e.message,
            'message',
            contains('`Config/Missing.xcconfig` of the Runner target does not'),
          ),
        ),
      );
    });
  });
}

void _iconNames_should_rejectNamesThatBreakTheGeneratedCode() {
  test('_iconNames_should_rejectNamesThatBreakTheGeneratedCode', () {
    for (final String name in [
      'hashCode',
      'toString',
      'runtimeType',
      'noSuchMethod',
    ]) {
      expect(IconNames.problemWith(name), contains('member of Object'));
    }
    expect(IconNames.problemWith('round'), contains('ic_launcher_round'));
    expect(IconNames.problemWith('roundIcon'), isNull);
    expect(IconNames.problemWith('foreground'), contains('Foreground'));
    expect(IconNames.problemWith('background'), contains('Background'));
  });
}

void _expectGeneratorFailure(Directory dir, String messagePart) {
  expect(
    () => IconGenerator(dir.path).run(),
    throwsA(
      isA<GeneratorException>().having(
        (e) => e.message,
        'message',
        contains(messagePart),
      ),
    ),
    reason: messagePart,
  );
}

void _generateCommand_should_returnTheExitCode() {
  test('_generateCommand_should_returnTheExitCode', () {
    _withProject((dir) {
      final StringBuffer out = StringBuffer();
      final StringBuffer err = StringBuffer();

      final int ok = runGenerateCommand(
        ['--project', dir.path],
        out: out,
        err: err,
      );
      final int again = runGenerateCommand(
        ['--project=${dir.path}'],
        out: out,
        err: err,
      );
      File('${dir.path}/pubspec.yaml').writeAsStringSync('name: x\n');
      final int failed = runGenerateCommand(
        ['--project', dir.path],
        out: out,
        err: err,
      );
      final int usage = runGenerateCommand(['--bogus'], out: out, err: err);

      expect([ok, again, failed, usage], [0, 0, 1, 64]);
      expect(out.toString(), contains('Nothing changed.'));
      expect(err.toString(), contains('Error: pubspec.yaml has no'));
    });
  });
}

void _generateCommand_should_returnOneOnAFileSystemError() {
  test('_generateCommand_should_returnOneOnAFileSystemError', () {
    _withProject((dir) {
      _write(dir, 'lib', 'a file where the output folder should be');
      final StringBuffer out = StringBuffer();
      final StringBuffer err = StringBuffer();

      final int code = runGenerateCommand(
        ['--project', dir.path],
        out: out,
        err: err,
      );

      expect(code, 1);
      expect(err.toString(), startsWith('Error: '));
      expect(out.toString(), isNot(contains('Nothing changed.')));
    });
  });
}

const String _nameKey = 'ASSETCATALOG_COMPILER_ALTERNATE_APPICON_NAMES';

const List<String> _densities = ['mdpi', 'hdpi', 'xhdpi', 'xxhdpi', 'xxxhdpi'];

const String _pubspec = '''
name: sample
alternate_app_icon:
  dart_output: lib/app_icons.g.dart
  android:
    activity: AppActivity
    primary_alias: MainActivity
  icons:
    newYear:
      ios: assets/new_year_ios.png
      android:
        foreground: assets/new_year_fg.png
        background: '#FFFFFF'
    springSale:
      ios: assets/new_year_ios.png
      android:
        foreground: assets/new_year_fg.png
        background: assets/spring_bg.png
        background_pad_color: '#112233'
        inset: 9
''';

const String _manifestSource = r'''
<manifest xmlns:android="http://schemas.android.com/apk/res/android">
    <application
        android:label="sample"
        android:name="${applicationName}"
        android:icon="@mipmap/ic_launcher">
        <activity
            android:name=".MainActivity"
            android:exported="true"
            android:launchMode="singleTop">
            <intent-filter>
                <action android:name="android.intent.action.MAIN"/>
                <category android:name="android.intent.category.LAUNCHER"/>
            </intent-filter>
            <intent-filter android:autoVerify="true">
                <action android:name="android.intent.action.VIEW" />
                <category android:name="android.intent.category.DEFAULT" />
                <category android:name="android.intent.category.BROWSABLE" />
                <data android:scheme="https" android:host="example.com" />
            </intent-filter>
        </activity>
        <meta-data android:name="flutterEmbedding" android:value="2" />
    </application>
</manifest>
''';

String _id(int number) =>
    number.toRadixString(16).toUpperCase().padLeft(24, '0');

String _pbxproj({Set<int> keyIn = const {}}) {
  String file(int id, String name) =>
      '\t\t${_id(id)} /* $name */ = {isa = PBXFileReference; '
      'lastKnownFileType = text.xcconfig; name = $name; '
      'path = Flutter/$name; sourceTree = "<group>"; };\n';
  String config(int id, int ref, String name, String file) =>
      '\t\t${_id(id)} /* $name */ = {\n\t\t\tisa = XCBuildConfiguration;\n'
      '\t\t\tbaseConfigurationReference = ${_id(ref)} /* $file */;\n'
      '\t\t\tbuildSettings = {\n'
      '\t\t\t\tASSETCATALOG_COMPILER_APPICON_NAME = AppIcon;\n'
      '${keyIn.contains(id) ? '\t\t\t\t$_nameKey = x;\n' : ''}'
      '\t\t\t\tOTHER = "{x}";\n\t\t\t};\n\t\t\tname = $name;\n\t\t};\n';
  String list(int id, String target, List<int> configs) =>
      '\t\t${_id(id)} /* Build configuration list for PBXNativeTarget "$target" */ = {\n'
      '\t\t\tisa = XCConfigurationList;\n\t\t\tbuildConfigurations = (\n'
      '${configs.map((c) => '\t\t\t\t${_id(c)} /* c */,\n').join()}'
      '\t\t\t);\n\t\t};\n';
  String target(int id, String name, int listId) =>
      '\t\t${_id(id)} /* $name */ = {\n\t\t\tisa = PBXNativeTarget;\n'
      '\t\t\tbuildConfigurationList = ${_id(listId)} /* Build configuration list for PBXNativeTarget "$name" */;\n'
      '\t\t\tname = $name;\n\t\t};\n';
  return '{\n\tobjects = {\n'
      '/* Begin PBXFileReference section */\n'
      '${file(1, 'Debug.xcconfig')}${file(2, 'Release.xcconfig')}'
      '${file(3, 'Dev.xcconfig')}${file(4, 'Tests.xcconfig')}'
      '/* End PBXFileReference section */\n'
      '/* Begin PBXNativeTarget section */\n'
      '${target(10, 'Runner', 30)}${target(11, 'RunnerTests', 31)}'
      '/* End PBXNativeTarget section */\n'
      '/* Begin XCBuildConfiguration section */\n'
      '${config(20, 1, 'Debug', 'Debug.xcconfig')}'
      '${config(21, 2, 'Release', 'Release.xcconfig')}'
      '${config(22, 3, 'Debug-dev', 'Dev.xcconfig')}'
      '${config(23, 4, 'Debug', 'Tests.xcconfig')}'
      '/* End XCBuildConfiguration section */\n'
      '/* Begin XCConfigurationList section */\n'
      '${list(30, 'Runner', [20, 21, 22])}${list(31, 'RunnerTests', [23])}'
      '/* End XCConfigurationList section */\n'
      '\t};\n}\n';
}

void _withProject(void Function(Directory dir) body) {
  final Directory dir = Directory.systemTemp.createTempSync('generator_test');
  try {
    _writeSampleProject(dir);
    body(dir);
  } finally {
    dir.deleteSync(recursive: true);
  }
}

void _writeSampleProject(Directory dir) {
  _write(dir, 'pubspec.yaml', _pubspec);
  _write(dir, _manifest, _manifestSource);
  _write(dir, '$_kotlinDir/AppActivity.kt', 'class AppActivity\n');
  _write(dir, 'ios/Runner.xcodeproj/project.pbxproj', _pbxproj());
  for (final String name in ['Debug', 'Release', 'Dev', 'Tests']) {
    _write(
      dir,
      'ios/Flutter/$name.xcconfig',
      '#include "Generated.xcconfig"\n',
    );
  }
  _writePng(dir, 'assets/new_year_ios.png', ColorRgba8(255, 0, 0, 255));
  _writePng(dir, 'assets/new_year_fg.png', ColorRgba8(0, 0, 255, 255));
  _writePng(dir, 'assets/spring_bg.png', ColorRgba8(0, 255, 0, 255));
}

void _write(Directory dir, String path, String text) {
  File('${dir.path}/$path')
    ..createSync(recursive: true)
    ..writeAsStringSync(text);
}

void _writePng(Directory dir, String path, Color color, {int size = 1024}) {
  final Image image = Image(width: size, height: size, numChannels: 4);
  fill(image, color: color);
  File('${dir.path}/$path')
    ..createSync(recursive: true)
    ..writeAsBytesSync(encodePng(image));
}

bool _exists(Directory dir, String path) =>
    File('${dir.path}/$path').existsSync();

String _read(Directory dir, String path) =>
    File('${dir.path}/$path').readAsStringSync();

Image _png(Directory dir, String path) {
  final Image? image = decodePng(File('${dir.path}/$path').readAsBytesSync());
  if (image == null) {
    throw StateError('$path is not a PNG');
  }
  return image;
}

Map<String, List<int>> _snapshot(Directory dir) {
  return {
    for (final FileSystemEntity e in dir.listSync(recursive: true))
      if (e is File) e.path: e.readAsBytesSync(),
  };
}
