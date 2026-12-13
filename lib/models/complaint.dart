class Complaint {
  final int id;
  final String ticketNumber;
  final String propertyName;
  final String roomNumber;
  final String title;
  final String description;
  final String category; // electrical, plumbing, furniture, cleanliness, security, other
  final String priority; // low, medium, high
  final String status; // open, in_progress, resolved, closed
  final DateTime createdAt;
  final String tenantName;

  const Complaint({
    required this.id,
    required this.ticketNumber,
    required this.propertyName,
    required this.roomNumber,
    required this.title,
    required this.description,
    required this.category,
    required this.priority,
    required this.status,
    required this.createdAt,
    this.tenantName = '',
  });

  bool get isLocked => status == 'resolved' || status == 'closed';

  String get statusLabel => switch (status) {
        'open' => 'Open',
        'in_progress' => 'In Progress',
        'resolved' => 'Resolved',
        'closed' => 'Closed',
        _ => status,
      };

  String get priorityLabel => switch (priority) {
        'high' => 'Tinggi',
        'medium' => 'Sedang',
        'low' => 'Rendah',
        _ => priority,
      };

  String get categoryLabel => switch (category) {
        'electrical' => 'Listrik',
        'plumbing' => 'Air/Pipa',
        'furniture' => 'Furnitur',
        'cleanliness' => 'Kebersihan',
        'security' => 'Keamanan',
        _ => 'Lainnya',
      };
}