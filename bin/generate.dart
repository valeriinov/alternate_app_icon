import 'dart:io';

import 'package:alternate_app_icon/src/generator/generate_command.dart';

void main(List<String> arguments) {
  exitCode = runGenerateCommand(arguments, out: stdout, err: stderr);
}
