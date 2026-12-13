import '../models/booking.dart';
import '../models/payment.dart';
import '../models/complaint.dart';
import '../models/complaint_message.dart';

class OwnerProperty {
  final int id;
  final String name;
  final String type; // kos_putra, kos_putri, kos_campur, kontrakan
  final String address;
  final String city;
  final String status; // active, inactive

  const OwnerProperty({
    required this.id,
    required this.name,
    required this.type,
    required this.address,
    required this.city,
    required this.status,
  });

  String get typeLabel => switch (type) {
        'kos_putra' => 'Kos Putra',
        'kos_putri' => 'Kos Putri',
        'kos_campur' => 'Kos Campur',
        'kontrakan' => 'Kontrakan',
        _ => type,
      };
}

class MonthStat {
  final String label;
  final int revenue;
  final int bookings;
  const MonthStat(this.label, this.revenue, this.bookings);
}

const dummyOwnerUserName = 'Ibu Siti Rahma';

const List<OwnerProperty> dummyOwnerProperties = [
  OwnerProperty(
    id: 1,
    name: 'Kos Melati',
    type: 'kos_putri',
    address: 'Jl. Melati No. 12, Pamulang',
    city: 'Tangerang Selatan',
    status: 'active',
  ),
  OwnerProperty(
    id: 2,
    name: 'Kos Anggrek',
    type: 'kos_putra',
    address: 'Jl. Anggrek No. 5, Kebayoran Baru',
    city: 'Jakarta Selatan',
    status: 'active',
  ),
  OwnerProperty(
    id: 3,
    name: 'Kos Mawar',
    type: 'kos_campur',
    address: 'Jl. Mawar No. 8, Coblong',
    city: 'Bandung',
    status: 'active',
  ),
  OwnerProperty(
    id: 4,
    name: 'Kontrakan Sakura',
    type: 'kontrakan',
    address: 'Jl. Sakura No. 3, Cipondoh',
    city: 'Tangerang',
    status: 'inactive',
  ),
];

// Pendapatan dan jumlah booking 6 bulan terakhir
const List<MonthStat> dummyRevenueByMonth = [
  MonthStat('Jun', 8500000, 3),
  MonthStat('Jul', 9000000, 2),
  MonthStat('Agu', 10500000, 4),
  MonthStat('Sep', 11000000, 3),
  MonthStat('Okt', 12000000, 5),
  MonthStat('Nov', 12600000, 4),
];

final List<Booking> dummyOwnerBookings = [
  Booking(
    id: 16,
    bookingCode: 'BK-2026-016',
    propertyName: 'Kos Melati',
    roomNumber: 'A-02',
    address: 'Jl. Melati No. 12, Pamulang',
    ownerName: dummyOwnerUserName,
    checkIn: DateTime(2026, 12, 1),
    checkOut: DateTime(2027, 1, 1),
    durationMonths: 1,
    totalPrice: 1500000,
    status: 'pending',
    tenantName: 'Dimas Pratama',
  ),
  Booking(
    id: 14,
    bookingCode: 'BK-2026-014',
    propertyName: 'Kos Anggrek',
    roomNumber: 'B-03',
    address: 'Jl. Anggrek No. 5, Kebayoran Baru',
    ownerName: dummyOwnerUserName,
    checkIn: DateTime(2026, 12, 1),
    checkOut: DateTime(2027, 3, 1),
    durationMonths: 3,
    totalPrice: 5400000,
    status: 'pending',
    tenantName: 'Rina Putri',
  ),
  Booking(
    id: 9,
    bookingCode: 'BK-2026-009',
    propertyName: 'Kos Anggrek',
    roomNumber: 'B-05',
    address: 'Jl. Anggrek No. 5, Kebayoran Baru',
    ownerName: dummyOwnerUserName,
    checkIn: DateTime(2026, 9, 1),
    checkOut: DateTime(2026, 12, 1),
    durationMonths: 3,
    totalPrice: 5250000,
    status: 'active',
    tenantName: 'Sari Wulandari',
  ),
  Booking(
    id: 1,
    bookingCode: 'BK-2026-001',
    propertyName: 'Kos Melati',
    roomNumber: 'A-01',
    address: 'Jl. Melati No. 12, Pamulang',
    ownerName: dummyOwnerUserName,
    checkIn: DateTime(2026, 9, 1),
    checkOut: DateTime(2027, 3, 1),
    durationMonths: 6,
    totalPrice: 9000000,
    status: 'active',
    tenantName: 'Budi Santoso',
  ),
  Booking(
    id: 4,
    bookingCode: 'BK-2026-004',
    propertyName: 'Kos Mawar',
    roomNumber: 'C-02',
    address: 'Jl. Mawar No. 8, Coblong',
    ownerName: dummyOwnerUserName,
    checkIn: DateTime(2026, 1, 1),
    checkOut: DateTime(2026, 7, 1),
    durationMonths: 6,
    totalPrice: 7200000,
    status: 'completed',
    tenantName: 'Agus Salim',
  ),
];

final List<Payment> dummyOwnerPayments = [
  Payment(
    id: 20,
    invoiceNumber: 'INV-202611-007',
    propertyName: 'Kos Anggrek',
    roomNumber: 'B-05',
    dueDate: DateTime(2026, 11, 1),
    totalAmount: 1800000,
    lateFee: 50000,
    status: 'overdue',
    tenantName: 'Sari Wulandari',
  ),
  Payment(
    id: 19,
    invoiceNumber: 'INV-202611-001',
    propertyName: 'Kos Melati',
    roomNumber: 'A-01',
    dueDate: DateTime(2026, 11, 5),
    totalAmount: 1500000,
    status: 'unpaid',
    tenantName: 'Budi Santoso',
  ),
  Payment(
    id: 18,
    invoiceNumber: 'INV-202611-003',
    propertyName: 'Kos Anggrek',
    roomNumber: 'B-03',
    dueDate: DateTime(2026, 11, 10),
    totalAmount: 1750000,
    status: 'pending',
    tenantName: 'Rina Putri',
  ),
  Payment(
    id: 17,
    invoiceNumber: 'INV-202610-001',
    propertyName: 'Kos Melati',
    roomNumber: 'A-01',
    dueDate: DateTime(2026, 10, 5),
    paidDate: DateTime(2026, 10, 3),
    totalAmount: 1500000,
    status: 'paid',
    tenantName: 'Budi Santoso',
  ),
  Payment(
    id: 16,
    invoiceNumber: 'INV-202610-004',
    propertyName: 'Kos Anggrek',
    roomNumber: 'B-05',
    dueDate: DateTime(2026, 10, 1),
    paidDate: DateTime(2026, 9, 30),
    totalAmount: 1750000,
    status: 'paid',
    tenantName: 'Sari Wulandari',
  ),
];

final List<Complaint> dummyOwnerComplaints = [
  Complaint(
    id: 11,
    ticketNumber: 'TKT-2026-011',
    propertyName: 'Kos Anggrek',
    roomNumber: 'B-05',
    title: 'Lampu kamar mati',
    description: 'Lampu utama kamar B-05 mati total sejak dua hari lalu.',
    category: 'electrical',
    priority: 'medium',
    status: 'open',
    createdAt: DateTime(2026, 11, 2),
    tenantName: 'Sari Wulandari',
  ),
  Complaint(
    id: 12,
    ticketNumber: 'TKT-2026-012',
    propertyName: 'Kos Melati',
    roomNumber: 'A-01',
    title: 'AC tidak dingin',
    description: 'AC kamar A-01 belum dingin sejak kemarin.',
    category: 'electrical',
    priority: 'high',
    status: 'in_progress',
    createdAt: DateTime(2026, 10, 28),
    tenantName: 'Budi Santoso',
  ),
  Complaint(
    id: 13,
    ticketNumber: 'TKT-2026-013',
    propertyName: 'Kos Melati',
    roomNumber: 'A-01',
    title: 'Keran kamar mandi bocor',
    description: 'Keran di kamar mandi menetes terus walaupun sudah ditutup rapat.',
    category: 'plumbing',
    priority: 'low',
    status: 'resolved',
    createdAt: DateTime(2026, 10, 10),
    tenantName: 'Budi Santoso',
  ),
];

// Pesan chat per keluhan (kunci = id keluhan). Owner hanya membaca.
final Map<int, List<ComplaintMessage>> dummyOwnerMessages = {
  11: [
    ComplaintMessage(
      id: 1,
      senderName: 'Sari Wulandari',
      isAdmin: false,
      isMine: false,
      message: 'Lampu kamar B-05 mati, mohon dicek ya.',
      createdAt: DateTime(2026, 11, 2, 19, 40),
    ),
  ],
  12: [
    ComplaintMessage(
      id: 2,
      senderName: 'Budi Santoso',
      isAdmin: false,
      isMine: false,
      message: 'Halo, AC kamar A-01 belum dingin sejak kemarin.',
      createdAt: DateTime(2026, 10, 28, 9, 15),
    ),
    ComplaintMessage(
      id: 3,
      senderName: 'Admin Kostify',
      isAdmin: true,
      isMine: false,
      message: 'Baik, teknisi kami datang besok pagi ya.',
      createdAt: DateTime(2026, 10, 28, 10, 2),
    ),
  ],
  13: [
    ComplaintMessage(
      id: 4,
      senderName: 'Budi Santoso',
      isAdmin: false,
      isMine: false,
      message: 'Keran kamar mandi bocor, mohon dicek.',
      createdAt: DateTime(2026, 10, 10, 8, 30),
    ),
    ComplaintMessage(
      id: 5,
      senderName: 'Admin Kostify',
      isAdmin: true,
      isMine: false,
      message: 'Sudah kami perbaiki hari ini ya, silakan dicek kembali.',
      createdAt: DateTime(2026, 10, 11, 14, 20),
    ),
  ],
};