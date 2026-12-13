class Booking {
  final int id;
  final String bookingCode;
  final String propertyName;
  final String roomNumber;
  final String address;
  final String ownerName;
  final DateTime checkIn;
  final DateTime checkOut;
  final int durationMonths;
  final int totalPrice;
  final String status; // pending, approved, active, completed, cancelled
  final String tenantName;

  const Booking({
    required this.id,
    required this.bookingCode,
    required this.propertyName,
    required this.roomNumber,
    required this.address,
    required this.ownerName,
    required this.checkIn,
    required this.checkOut,
    required this.durationMonths,
    required this.totalPrice,
    required this.status,
    this.tenantName = '',
  });

  String get statusLabel => switch (status) {
        'pending' => 'Menunggu Verifikasi',
        'approved' => 'Disetujui',
        'active' => 'Aktif',
        'completed' => 'Selesai',
        'cancelled' => 'Dibatalkan',
        _ => status,
      };
  
    Booking copyWith({int? durationMonths, int? totalPrice, DateTime? checkOut}) =>
      Booking(
        id: id,
        bookingCode: bookingCode,
        propertyName: propertyName,
        roomNumber: roomNumber,
        address: address,
        ownerName: ownerName,
        checkIn: checkIn,
        checkOut: checkOut ?? this.checkOut,
        durationMonths: durationMonths ?? this.durationMonths,
        totalPrice: totalPrice ?? this.totalPrice,
        status: status,
        tenantName: tenantName,
      );
}