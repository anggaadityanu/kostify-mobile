class Room {
  final int id;
  final String propertyName;
  final String roomNumber;
  final String city;
  final String propertyType; // kos_putra, kos_putri, kos_campur, kontrakan
  final int priceMonthly;
  final String status; // available, booked, occupied, maintenance
  final String description;
  final List<String> facilities;

  const Room({
    required this.id,
    required this.propertyName,
    required this.roomNumber,
    required this.city,
    required this.propertyType,
    required this.priceMonthly,
    required this.status,
    required this.description,
    required this.facilities,
  });

  String get typeLabel {
    switch (propertyType) {
      case 'kos_putra':
        return 'Kos Putra';
      case 'kos_putri':
        return 'Kos Putri';
      case 'kos_campur':
        return 'Kos Campur';
      case 'kontrakan':
        return 'Kontrakan';
      default:
        return propertyType;
    }
  }

  bool get isAvailable => status == 'available';

  String get statusLabel => switch (status) {
        'available' => 'Tersedia',
        'booked' => 'Dibooking',
        'occupied' => 'Terisi',
        'maintenance' => 'Perbaikan',
        _ => status,
      };
}