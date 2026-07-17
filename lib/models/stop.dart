class Stop {
  Stop({
    required this.sequence,
    int? originalSequence,
    required this.locationName,
    required this.address,
    this.latitude,
    this.longitude,
  }) : originalSequence = originalSequence ?? sequence;

  /// Current order used for navigation.
  /// This can change after route optimization.
  int sequence;

  /// Original stop number from the printed Loomis route sheet.
  /// This never changes.
  final int originalSequence;

  String locationName;
  String address;

  double? latitude;
  double? longitude;

  Stop copyWith({
    int? sequence,
    int? originalSequence,
    String? locationName,
    String? address,
    double? latitude,
    double? longitude,
  }) {
    return Stop(
      sequence: sequence ?? this.sequence,
      originalSequence: originalSequence ?? this.originalSequence,
      locationName: locationName ?? this.locationName,
      address: address ?? this.address,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
    );
  }

  @override
  String toString() {
    return 'Stop('
        'sequence: $sequence, '
        'originalSequence: $originalSequence, '
        'locationName: $locationName, '
        'address: $address, '
        'latitude: $latitude, '
        'longitude: $longitude'
        ')';
  }
}