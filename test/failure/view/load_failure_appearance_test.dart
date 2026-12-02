import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pokedex/design_system/design_system.dart';
import 'package:pokedex/failure/failure_view.dart';

void main() {
  group('LoadFailureAppearance', () {
    final palette = AppPalette.dark;

    for (final (failure, icon, color) in [
      (const OfflineFailure(), Icons.cloud_off, const Color(0xFF45B5FF)),
      (const NoResponseFailure(), Icons.dns, const Color(0xFFFFB23E)),
      (const ServerFailure(), Icons.warning, const Color(0xFFFF6B57)),
    ]) {
      test('${failure.runtimeType} uses ${icon.codePoint} and $color', () {
        expect(failure.icon, icon);
        expect(failure.colorIn(palette), color);
      });
    }
  });
}
