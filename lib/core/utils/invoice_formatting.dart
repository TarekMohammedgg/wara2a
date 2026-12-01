String formatQuantity(double quantity) {
  if (!quantity.isFinite) return quantity.toString();
  if (quantity == 0) return '0';
  if (quantity == quantity.roundToDouble()) {
    return quantity.toStringAsFixed(0);
  }
  return quantity.toString().replaceFirst(RegExp(r'\.?0+$'), '');
}

int warrantyDaysLeft(DateTime endDate, {DateTime? now}) {
  final localNow = (now ?? DateTime.now()).toLocal();
  final today = DateTime.utc(localNow.year, localNow.month, localNow.day);
  final end = DateTime.utc(endDate.year, endDate.month, endDate.day);
  return end.difference(today).inDays;
}
