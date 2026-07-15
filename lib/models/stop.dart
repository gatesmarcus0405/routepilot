class Stop {
  final int sequence;
  final String locationName;
  final String address;

  Stop({
    required this.sequence,
    required this.locationName,
    required this.address,
  });

  @override
  String toString() {
    return '$sequence - $locationName - $address';
  }
}