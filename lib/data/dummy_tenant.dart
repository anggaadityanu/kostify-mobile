import '../models/booking.dart';
import '../models/complaint.dart';
import '../models/payment.dart';
import '../models/complaint_message.dart';

class DummyUser {
  final String name;
  final String email;
  const DummyUser({required this.name, required this.email});
}

const dummyUser = DummyUser(name: 'Budi Santoso', email: 'budi@contoh.com');

const dummyOwnerPhone = '0812-3456-7890';

final Booking? dummyActiveBooking = Booking(
  id: 1,
  bookingCode: 'BK-2026-001',
  propertyName: 'Kos Melati',
  roomNumber: 'A-01',
  address: 'Jl. Melati No. 12, Pamulang, Tangerang Selatan',
  ownerName: 'Ibu Siti Rahma',
  checkIn: DateTime(2026, 9, 1),
  checkOut: DateTime(2027, 3, 1),
  durationMonths: 6,
  totalPrice: 9000000,
  status: 'active',
);

// Urut dari yang terbaru.
// Untuk mencoba tampilan "Menunggak" dengan denda, ubah status salah satu
// tagihan jadi 'overdue' dan tambahkan lateFee: 50000.
final List<Payment> dummyPayments = [
  Payment(
    id: 3,
    invoiceNumber: 'INV-202611-001',
    propertyName: 'Kos Melati',
    roomNumber: 'A-01',
    dueDate: DateTime(2026, 11, 5),
    totalAmount: 1500000,
    status: 'unpaid',
  ),
  Payment(
    id: 2,
    invoiceNumber: 'INV-202610-001',
    propertyName: 'Kos Melati',
    roomNumber: 'A-01',
    dueDate: DateTime(2026, 10, 5),
    paidDate: DateTime(2026, 10, 3),
    totalAmount: 1500000,
    status: 'paid',
  ),
  Payment(
    id: 1,
    invoiceNumber: 'INV-202609-001',
    propertyName: 'Kos Melati',
    roomNumber: 'A-01',
    dueDate: DateTime(2026, 9, 5),
    paidDate: DateTime(2026, 9, 2),
    totalAmount: 1500000,
    status: 'paid',
  ),
];

final List<Complaint> dummyComplaints = [
  Complaint(
    id: 1,
    ticketNumber: 'TKT-2026-001',
    propertyName: 'Kos Melati',
    roomNumber: 'A-01',
    title: 'AC tidak dingin',
    description: 'AC kamar A-01 belum dingin sejak kemarin.',
    category: 'electrical',
    priority: 'high',
    status: 'in_progress',
    createdAt: DateTime(2026, 10, 28),
  ),
  Complaint(
    id: 2,
    ticketNumber: 'TKT-2026-002',
    propertyName: 'Kos Melati',
    roomNumber: 'A-01',
    title: 'Keran kamar mandi bocor',
    description: 'Keran di kamar mandi menetes terus walaupun sudah ditutup rapat.',
    category: 'plumbing',
    priority: 'medium',
    status: 'resolved',
    createdAt: DateTime(2026, 10, 10),
  ),
];

// Pesan chat per keluhan (kunci = id keluhan)
final Map<int, List<ComplaintMessage>> dummyMessages = {
  1: [
    ComplaintMessage(
      id: 1,
      senderName: dummyUser.name,
      isAdmin: false,
      isMine: true,
      message: 'Halo, AC kamar A-01 belum dingin sejak kemarin.',
      createdAt: DateTime(2026, 10, 28, 9, 15),
    ),
    ComplaintMessage(
      id: 2,
      senderName: 'Admin Kostify',
      isAdmin: true,
      isMine: false,
      message: 'Baik, teknisi kami datang besok pagi ya.',
      createdAt: DateTime(2026, 10, 28, 10, 2),
    ),
  ],
  2: [
    ComplaintMessage(
      id: 3,
      senderName: dummyUser.name,
      isAdmin: false,
      isMine: true,
      message: 'Keran kamar mandi bocor, mohon dicek.',
      createdAt: DateTime(2026, 10, 10, 8, 30),
    ),
    ComplaintMessage(
      id: 4,
      senderName: 'Admin Kostify',
      isAdmin: true,
      isMine: false,
      message: 'Sudah kami perbaiki hari ini ya, silakan dicek kembali.',
      createdAt: DateTime(2026, 10, 11, 14, 20),
    ),
  ],
};

// Daftar booking milik penyewa (terbaru di atas). List ini bisa bertambah
// saat Form Booking dikirim.
final List<Booking> dummyBookings = [
  Booking(
    id: 2,
    bookingCode: 'BK-2026-014',
    propertyName: 'Kos Anggrek',
    roomNumber: 'B-03',
    address: 'Jl. Anggrek No. 5, Kebayoran Baru, Jakarta Selatan',
    ownerName: 'Bapak Andi Wijaya',
    checkIn: DateTime(2026, 12, 1),
    checkOut: DateTime(2027, 3, 1),
    durationMonths: 3,
    totalPrice: 5400000,
    status: 'pending',
  ),
  if (dummyActiveBooking != null) dummyActiveBooking!,
];