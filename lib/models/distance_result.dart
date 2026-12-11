class DistanceResult {
  final double meters;
  final bool isEstimate;

  const DistanceResult(this.meters, {this.isEstimate = false});

  String get pretty {
    final formatted = meters < 1000
        ? '${meters.round()} m'
        : '${(meters / 1000).toStringAsFixed(1)} km';
    return isEstimate ? '~$formatted' : formatted;
  }
}
