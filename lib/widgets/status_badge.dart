import 'package:flutter/material.dart';
import '../config/theme/app_colors.dart';
import '../models/booking.dart';
import '../models/complaint.dart';
import '../models/payment.dart';
import '../models/room.dart';

class StatusBadge extends StatelessWidget {
  final String label;
  final Color color;

  const StatusBadge({super.key, required this.label, required this.color});

  factory StatusBadge.payment(Payment p) {
    switch (p.status) {
      case 'paid':
        return StatusBadge(label: 'Lunas', color: AppColors.success);
      case 'pending':
        return StatusBadge(label: 'Menunggu Konfirmasi', color: AppColors.warning);
      case 'overdue':
        return StatusBadge(label: 'Terlambat', color: AppColors.danger);
      case 'unpaid':
        return StatusBadge(label: 'Belum Bayar', color: AppColors.warning);
      default:
        return StatusBadge(label: p.status, color: AppColors.textMuted);
    }
  }

  factory StatusBadge.booking(Booking b) {
    switch (b.status) {
      case 'pending':
        return StatusBadge(label: 'Menunggu', color: AppColors.warning);
      case 'approved':
        return StatusBadge(label: 'Disetujui', color: AppColors.primary);
      case 'active':
        return StatusBadge(label: 'Aktif', color: AppColors.success);
      case 'completed':
        return StatusBadge(label: 'Selesai', color: AppColors.textMuted);
      case 'cancelled':
        return StatusBadge(label: 'Dibatalkan', color: AppColors.danger);
      default:
        return StatusBadge(label: b.status, color: AppColors.textMuted);
    }
  }

  factory StatusBadge.complaint(Complaint c) {
    switch (c.status) {
      case 'open':
        return StatusBadge(label: 'Open', color: AppColors.warning);
      case 'in_progress':
        return StatusBadge(label: 'Diproses', color: AppColors.primary);
      case 'resolved':
        return StatusBadge(label: 'Selesai', color: AppColors.success);
      case 'closed':
        return StatusBadge(label: 'Ditutup', color: AppColors.textMuted);
      default:
        return StatusBadge(label: c.status, color: AppColors.textMuted);
    }
  }

  factory StatusBadge.priority(Complaint c) {
    switch (c.priority) {
      case 'high':
        return StatusBadge(label: 'Prioritas tinggi', color: AppColors.danger);
      case 'medium':
        return StatusBadge(label: 'Prioritas sedang', color: AppColors.warning);
      default:
        return StatusBadge(label: 'Prioritas rendah', color: AppColors.textMuted);
    }
  }

  factory StatusBadge.category(Complaint c) {
    return StatusBadge(label: c.categoryLabel, color: AppColors.dark);
  }

  factory StatusBadge.room(Room r) {
    return StatusBadge(label: r.statusLabel, color: AppColors.success);
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withAlpha(28),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 11,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}