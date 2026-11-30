// Conservative initial rule: only observed depletion or explicit zero stock.
// No household-size inference until actual usage history exists.
class StockPrediction {
  final bool mightRunOut;
  final int? daysRemaining;
  final String reason;
  const StockPrediction(this.mightRunOut, this.daysRemaining, this.reason);
}

StockPrediction predictStock({required double quantity, required List<({DateTime at, double quantity})> observations, required DateTime now}) {
  if (quantity <= 0) return const StockPrediction(true, 0, 'Recorded quantity is zero');
  if (observations.length < 3) return const StockPrediction(false, null, 'More quantity history is needed');
  final ordered = [...observations]..sort((a,b) => a.at.compareTo(b.at));
  double used = 0;
  double days = 0;
  for (var i = 1; i < ordered.length; i++) {
    final delta = ordered[i-1].quantity - ordered[i].quantity;
    if (delta > 0) {
      used += delta;
      days += ordered[i].at.difference(ordered[i-1].at).inHours / 24;
    }
  }
  if (used <= 0 || days < 1) return const StockPrediction(false, null, 'No measured consumption yet');
  final remaining = (quantity / (used / days)).ceil();
  return StockPrediction(remaining <= 3, remaining, 'Based on recorded quantity decreases');
}
