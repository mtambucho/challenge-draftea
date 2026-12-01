/// Why saved data is on screen instead of fresh data (spec, F3). The view
/// shows it as the saved-data banner.
enum SavedDataNotice {
  /// The update got no response and the system reports no network:
  /// "Offline — showing saved data".
  offline,

  /// Any other failure: "Showing saved data — couldn't update".
  couldNotUpdate,
}
