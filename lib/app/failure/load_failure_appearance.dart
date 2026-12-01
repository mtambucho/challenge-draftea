import 'package:material_ui/material_ui.dart';
import 'package:pokedex/app/failure/load_failure.dart';
import 'package:pokedex/design_system/design_system.dart';

/// Icon and colour of each failure case, shared by every place that shows a
/// failure so the three cases never look alike (`design/README.md`, States).
extension LoadFailureAppearance on LoadFailure {
  IconData get icon => switch (this) {
    OfflineFailure() => Icons.cloud_off,
    NoResponseFailure() => Icons.dns,
    ServerFailure() => Icons.warning,
  };

  /// Sky for offline, amber for no response, coral for a server error.
  Color colorIn(AppPalette palette) => switch (this) {
    OfflineFailure() => palette.info,
    NoResponseFailure() => palette.warning,
    ServerFailure() => palette.error,
  };
}
