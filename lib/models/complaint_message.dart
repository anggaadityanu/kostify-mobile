class ComplaintMessage {
  final int id;
  final String senderName;
  final bool isAdmin;
  final bool isMine;
  final String message;
  final DateTime createdAt;

  const ComplaintMessage({
    required this.id,
    required this.senderName,
    required this.isAdmin,
    required this.isMine,
    required this.message,
    required this.createdAt,
  });
}