abstract interface class InvoiceCardData {
  String get merchant;
  String get date;
  String get total;
  String get currency;
  int get accent;
  int get icon;

  /// Local invoice photo, shown as the thumbnail when it exists.
  String? get imagePath;
}
