import '../services/api_client.dart';

class OwnerRepository {
  static const _dashboardQuery = r'''
    query {
      ownerDashboard {
        totalProperties totalRooms availableRooms occupiedRooms bookedRooms
        maintenanceRooms occupancyRate totalTenants pendingBookings monthlyRevenue
        overdueCount
        revenueByMonth { label revenue bookings }
        overduePayments { invoiceNumber tenantName propertyName roomNumber totalAmount fineAmount status dueDate }
      }
    }
  ''';

  static Future<Map<String, dynamic>> dashboard() async {
    final data = await ApiClient.query(_dashboardQuery);
    return data['ownerDashboard'] as Map<String, dynamic>;
  }

  static const _propertiesQuery = r'''
    query {
      ownerProperties {
        id name type address city status roomsCount availableCount
        rooms { id roomNumber type priceMonthly status }
      }
    }
  ''';

  static Future<List<Map<String, dynamic>>> properties() async {
    final data = await ApiClient.query(_propertiesQuery);
    return (data['ownerProperties'] as List).cast<Map<String, dynamic>>();
  }

  static const _bookingsQuery = r'''
    query OwnerBookings($status: [String!], $limit: Int, $offset: Int) {
      ownerBookings(status: $status, limit: $limit, offset: $offset) {
        total hasMore
        items { id bookingCode tenantName propertyName roomNumber checkInDate
                durationMonths totalPrice status }
      }
    }
  ''';

  static Future<Map<String, dynamic>> bookings({
    List<String>? status,
    int limit = 20,
    int offset = 0,
  }) async {
    final data = await ApiClient.query(_bookingsQuery,
        variables: {'status': status, 'limit': limit, 'offset': offset});
    return data['ownerBookings'] as Map<String, dynamic>;
  }

  static const _paymentsQuery = r'''
    query OwnerPayments($status: [String!], $limit: Int, $offset: Int) {
      ownerPayments(status: $status, limit: $limit, offset: $offset) {
        total hasMore paidCount waitingCount overdueCount monthlyRevenue
        items { id invoiceNumber tenantName propertyName roomNumber totalAmount
                fineAmount status dueDate paidDate }
      }
    }
  ''';

  static Future<Map<String, dynamic>> payments({
    List<String>? status,
    int limit = 20,
    int offset = 0,
  }) async {
    final data = await ApiClient.query(_paymentsQuery,
        variables: {'status': status, 'limit': limit, 'offset': offset});
    return data['ownerPayments'] as Map<String, dynamic>;
  }

  static const _complaintsQuery = r'''
    query OwnerComplaints($status: [String!]) {
      ownerComplaints(status: $status) {
        id ticketNumber title description priority category status
        tenantName propertyName roomNumber createdAt
      }
    }
  ''';

  static Future<List<Map<String, dynamic>>> complaints({List<String>? status}) async {
    final data = await ApiClient.query(_complaintsQuery, variables: {'status': status});
    return (data['ownerComplaints'] as List).cast<Map<String, dynamic>>();
  }

  static const _messagesQuery = r'''
    query OwnerMessages($complaintId: Int!) {
      ownerComplaintMessages(complaintId: $complaintId) {
        id senderName isAdmin isMine message createdAt
      }
    }
  ''';

  static Future<List<Map<String, dynamic>>> messages(int complaintId) async {
    final data = await ApiClient.query(_messagesQuery,
        variables: {'complaintId': complaintId});
    return (data['ownerComplaintMessages'] as List).cast<Map<String, dynamic>>();
  }
}