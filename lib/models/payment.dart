class Payment {
  final int id;
  final String invoiceNumber;
  final String propertyName;
  final String roomNumber;
  final DateTime dueDate;
  final DateTime? paidDate;
  final int totalAmount;
  final int lateFee;
  final bool isRenewal;
  final String status; // unpaid, pending, paid, overdue, cancelled
  final String tenantName;

  const Payment({
    required this.id,
    required this.invoiceNumber,
    required this.propertyName,
    required this.roomNumber,
    required this.dueDate,
    this.paidDate,
    required this.totalAmount,
    this.lateFee = 0,
    this.isRenewal = false,
    required this.status,
    this.tenantName = '',
  });

  // Membuat salinan dengan beberapa nilai diganti (field di sini final).
  Payment copyWith({String? status, DateTime? paidDate}) => Payment(
        id: id,
        invoiceNumber: invoiceNumber,
        propertyName: propertyName,
        roomNumber: roomNumber,
        dueDate: dueDate,
        paidDate: paidDate ?? this.paidDate,
        totalAmount: totalAmount,
        lateFee: lateFee,
        isRenewal: isRenewal,
        status: status ?? this.status,
        tenantName: tenantName,
      );

  bool get isPaid => status == 'paid';
  bool get isOverdue => status == 'overdue';

  String get statusLabel => switch (status) {
        'unpaid' => 'Belum Bayar',
        'pending' => 'Menunggu Konfirmasi',
        'paid' => 'Lunas',
        'overdue' => 'Menunggak',
        'cancelled' => 'Dibatalkan',
        _ => status,
      };
}