import '../services/api_client.dart';

class TenantRepository {
  static const _dashboardQuery = r'''
    query {
      tenantDashboard {
        profileComplete
        hasOverdue
        contactPhone
        activeBooking { bookingCode propertyName roomNumber ownerName propertyAddress checkInDate checkOutDate durationMonths totalPrice }
        pendingBookings { bookingCode status propertyName roomNumber }
        currentPayment { invoiceNumber totalAmount dueDate status }
        lastPaidPayment { invoiceNumber paidDate }
        latestPayments { invoiceNumber totalAmount status dueDate paidDate }
        openComplaintCount
        openComplaints { ticketNumber title status }
      }
    }
  ''';

  static const _roomsQuery = r'''
    query Rooms($filter: RoomFilter, $sort: RoomSort, $limit: Int, $offset: Int) {
      rooms(filter: $filter, sort: $sort, limit: $limit, offset: $offset) {
        total
        hasMore
        items {
          id roomNumber type priceMonthly coverPhoto status
          property { name type city address }
        }
      }
    }
  ''';

  static Future<Map<String, dynamic>> rooms({
    Map<String, dynamic>? filter,
    String sort = 'PRICE_ASC',
    int limit = 9,
    int offset = 0,
  }) async {
    final data = await ApiClient.query(_roomsQuery, variables: {
      'filter': filter,
      'sort': sort,
      'limit': limit,
      'offset': offset,
    });
    return data['rooms'] as Map<String, dynamic>;
  }

  static const _roomDetailQuery = r'''
    query Room($id: Int!) {
      room(id: $id) {
        id roomNumber type description priceMonthly priceYearly capacity size
        facilities photos coverPhoto status
        property { name type address city latitude longitude googleMapsUrl }
      }
    }
  ''';

  static Future<Map<String, dynamic>?> roomDetail(int id) async {
    final data = await ApiClient.query(_roomDetailQuery, variables: {'id': id});
    return data['room'] as Map<String, dynamic>?;
  }

  static Future<List<String>> roomCities() async {
    final data = await ApiClient.query('{ roomCities }');
    return (data['roomCities'] as List).cast<String>();
  }

  static const _paymentsQuery = r'''
    query Payments($limit: Int, $offset: Int) {
      myPayments(limit: $limit, offset: $offset) {
        total hasMore unpaidCount pendingCount paidCount
        items { id invoiceNumber propertyName roomNumber totalAmount fineAmount
                status dueDate paidDate isRenewal }
      }
    }
  ''';

  static Future<Map<String, dynamic>> payments({int limit = 10, int offset = 0}) async {
    final data = await ApiClient.query(_paymentsQuery,
        variables: {'limit': limit, 'offset': offset});
    return data['myPayments'] as Map<String, dynamic>;
  }

  static const _bookingsQuery = r'''
    query Bookings {
      myBookings {
        id bookingCode status roomNumber roomId propertyName propertyAddress ownerName
        checkInDate checkOutDate durationMonths pricePerMonth totalPrice
      }
    }
  ''';

  static Future<List<Map<String, dynamic>>> bookings() async {
    final data = await ApiClient.query(_bookingsQuery);
    return (data['myBookings'] as List).cast<Map<String, dynamic>>();
  }

  static const _complaintsQuery = r'''
    query Complaints {
      myComplaints {
        id ticketNumber title description category priority status isLocked
        roomNumber propertyName createdAt
      }
    }
  ''';

  static Future<List<Map<String, dynamic>>> complaints() async {
    final data = await ApiClient.query(_complaintsQuery);
    return (data['myComplaints'] as List).cast<Map<String, dynamic>>();
  }

  static const _messagesQuery = r'''
    query Messages($complaintId: Int!) {
      complaintMessages(complaintId: $complaintId) {
        id senderName isAdmin isMine message createdAt
      }
    }
  ''';

  static Future<List<Map<String, dynamic>>> messages(int complaintId) async {
    final data = await ApiClient.query(_messagesQuery,
        variables: {'complaintId': complaintId});
    return (data['complaintMessages'] as List).cast<Map<String, dynamic>>();
  }

  static Future<Map<String, dynamic>> dashboard() async {
    final data = await ApiClient.query(_dashboardQuery);
    return data['tenantDashboard'] as Map<String, dynamic>;
  }

  // ----- Tulis data (REST) -----

  static Future<Map<String, dynamic>> createBooking({
    required int roomId,
    required DateTime checkIn,
    required int durationMonths,
    String? notes,
  }) async {
    final y = checkIn.year.toString().padLeft(4, '0');
    final m = checkIn.month.toString().padLeft(2, '0');
    final d = checkIn.day.toString().padLeft(2, '0');
    final res = await ApiClient.post('/bookings', {
      'room_id': roomId,
      'check_in_date': '$y-$m-$d',
      'duration_months': durationMonths,
      'notes': (notes == null || notes.trim().isEmpty) ? null : notes.trim(),
    }) as Map<String, dynamic>;
    return res;
  }

  static Future<Map<String, dynamic>> renewBooking({
    required int bookingId,
    required int extraMonths,
  }) async {
    final res = await ApiClient.post(
      '/bookings/$bookingId/renewals',
      {'extra_months': extraMonths},
    ) as Map<String, dynamic>;
    return res;
  }

  static Future<Map<String, dynamic>> createComplaint({
    required int roomId,
    required String category,
    required String priority,
    required String title,
    required String description,
  }) async {
    final res = await ApiClient.post('/complaints', {
      'room_id': roomId,
      'category': category,
      'priority': priority,
      'title': title,
      'description': description,
    }) as Map<String, dynamic>;
    return res;
  }

  static Future<Map<String, dynamic>> sendMessage(
      int complaintId, String message) async {
    final res = await ApiClient.post(
      '/complaints/$complaintId/messages',
      {'message': message},
    ) as Map<String, dynamic>;
    return res;
  }

  static Future<Map<String, dynamic>> snapToken(int paymentId) async {
    final res = await ApiClient.post('/payments/$paymentId/snap-token', {})
        as Map<String, dynamic>;
    return res;
  }

  static const _notificationsQuery = r'''
    query {
      myNotifications(limit: 30) {
        id title message url read createdAt
      }
    }
  ''';

  static Future<List<Map<String, dynamic>>> notifications() async {
    final data = await ApiClient.query(_notificationsQuery);
    return (data['myNotifications'] as List).cast<Map<String, dynamic>>();
  }

  static const _profileQuery = r'''
    query {
      myProfile {
        nik phone gender occupation addressOrigin
        emergencyContactName emergencyContactPhone emergencyContactRelation
        ktpUrl kkUrl
      }
    }
  ''';

  static Future<Map<String, dynamic>?> myProfile() async {
    final data = await ApiClient.query(_profileQuery);
    return data['myProfile'] as Map<String, dynamic>?;
  }
}