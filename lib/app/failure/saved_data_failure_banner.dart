import 'package:material_ui/material_ui.dart';
import 'package:pokedex/app/failure/load_failure.dart';
import 'package:pokedex/design_system/design_system.dart';
import 'package:pokedex/l10n/l10n.dart';

/// The saved-data banner for a [failure]: "Offline — showing saved data"
/// when the system reports no network, "Showing saved data — couldn't
/// update" otherwise (spec, F3). Shared by the list and the detail.
class SavedDataFailureBanner extends StatelessWidget {
  const new({required this.failure, super.key});

  final LoadFailure failure;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return switch (failure) {
      OfflineFailure() => SavedDataBanner(
        variant: SavedDataBannerVariant.offline,
        label: l10n.savedDataOffline,
      ),
      NoResponseFailure() || ServerFailure() => SavedDataBanner(
        variant: SavedDataBannerVariant.stale,
        label: l10n.savedDataStale,
      ),
    };
  }
}
