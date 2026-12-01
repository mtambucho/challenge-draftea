import 'package:material_ui/material_ui.dart';
import 'package:pokedex/app/failure/saved_data_notice.dart';
import 'package:pokedex/design_system/design_system.dart';
import 'package:pokedex/l10n/l10n.dart';

/// The saved-data banner for a [notice]: "Offline — showing saved data"
/// when the system reports no network, "Showing saved data — couldn't
/// update" otherwise (spec, F3). Shared by the list and the detail.
class SavedDataNoticeBanner extends StatelessWidget {
  const new({required this.notice, super.key});

  final SavedDataNotice notice;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return switch (notice) {
      SavedDataNotice.offline => SavedDataBanner(
        variant: SavedDataBannerVariant.offline,
        label: l10n.savedDataOffline,
      ),
      SavedDataNotice.couldNotUpdate => SavedDataBanner(
        variant: SavedDataBannerVariant.stale,
        label: l10n.savedDataCouldNotUpdate,
      ),
    };
  }
}
