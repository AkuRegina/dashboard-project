
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:file_picker/file_picker.dart'; 

class ApiService {
  static const String baseUrl = 'http://127.0.0.1:5000';

  String? token;

  // Login
  Future<Map<String, dynamic>> login(
    String email,
    String password,
  ) async {
    final response = await http.post(
      Uri.parse('$baseUrl/auth/login'),
      headers: {
        'Content-Type': 'application/json',
      },
      body: jsonEncode({
        'email': email,
        'password': password,
      }),
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body) as Map<String, dynamic>;

      token = data['token'] as String;

      return data;
    } else {
      throw Exception('Login failed: ${response.statusCode}');
    }
  }

  // Get dashboard summary
  Future<Map<String, dynamic>> getDashboardSummary() async {
    if (token == null) {
      throw Exception('Please log in first.');
    }

    final response = await http.get(
      Uri.parse('$baseUrl/analytics/summary'),
      headers: {
        'Authorization': 'Bearer $token',
        'Content-Type': 'application/json',
      },
    );

    if (response.statusCode == 200) {
      return jsonDecode(response.body) as Map<String, dynamic>;
    } else {
      throw Exception(
        'Failed to load dashboard summary: ${response.statusCode}',
      );
    }

    
  }

  // Get deviations by type
  Future<List<dynamic>> getDeviationsByType() async {
    if (token == null) {
      throw Exception('Please log in first.');
    }

    final response = await http.get(
      Uri.parse('$baseUrl/analytics/by-type'),
      headers: {
        'Authorization': 'Bearer $token',
        'Content-Type': 'application/json',
      },
    );

    if (response.statusCode == 200) {
      return jsonDecode(response.body) as List<dynamic>;
    } else {
      throw Exception(
        'Failed to load deviations by type: ${response.statusCode}',
      );
    }
  }

  // Get deviations by status
  Future<List<dynamic>> getDeviationsByStatus() async {
    if (token == null) {
      throw Exception('Please log in first.');
    }

    final response = await http.get(
      Uri.parse('$baseUrl/analytics/by-status'),
      headers: {
        'Authorization': 'Bearer $token',
        'Content-Type': 'application/json',
      },
    );

    if (response.statusCode == 200) {
      return jsonDecode(response.body) as List<dynamic>;
    } else {
      throw Exception(
        'Failed to load deviations by status: ${response.statusCode}',
      );
    }
  }


  // Get deviations by severity
  Future<List<dynamic>> getDeviationsBySeverity() async {
    if (token == null) {
      throw Exception('Please log in first.');
    }

    final response = await http.get(
      Uri.parse('$baseUrl/analytics/by-severity'),
      headers: {
        'Authorization': 'Bearer $token',
        'Content-Type': 'application/json',
      },
    );

    if (response.statusCode == 200) {
      return jsonDecode(response.body) as List<dynamic>;
    } else {
      throw Exception(
        'Failed to load deviations by severity: ${response.statusCode}',
      );
    }
  }


  // Get deviations over time
  Future<List<dynamic>> getDeviationsOverTime() async {
    if (token == null) {
      throw Exception('Please log in first.');
    }

    final response = await http.get(
      Uri.parse('$baseUrl/analytics/over-time'),
      headers: {
        'Authorization': 'Bearer $token',
        'Content-Type': 'application/json',
      },
    );

    if (response.statusCode == 200) {
      return jsonDecode(response.body) as List<dynamic>;
    } else {
      throw Exception(
        'Failed to load deviations over time: ${response.statusCode}',
      );
    }
  }

  
  // Get deviations list
  Future<Map<String, dynamic>> getDeviations({
    int page = 1,
    int pageSize = 20,
    String? search,
    String? status,
    String? ship,
    int? concernTypeId,
    int? severityId,
    bool? overdue,
    int? assignedTo,
  }) async {
    if (token == null) {
      throw Exception('Please log in first.');
    }

    final queryParameters = <String, String>{
      'page': page.toString(),
      'page_size': pageSize.toString(),
    };

    if (search != null && search.isNotEmpty) {
      queryParameters['search'] = search;
    }

    if (status != null) {
      queryParameters['status'] = status;
    }

    if (ship != null) {
      queryParameters['ship'] = ship;
    }

    if (concernTypeId != null) {
      queryParameters['concern_type_id'] =
          concernTypeId.toString();
    }

    if (severityId != null) {
      queryParameters['severity_id'] =
          severityId.toString();
    }

    if (overdue != null) {
      queryParameters['overdue'] = overdue.toString();
    }

    if (assignedTo != null) {
      queryParameters['assigned_to'] = assignedTo.toString();
    }

    final uri = Uri.parse('$baseUrl/api/deviations')
        .replace(queryParameters: queryParameters);

    final response = await http.get(
      uri,
      headers: {
        'Authorization': 'Bearer $token',
        'Content-Type': 'application/json',
      },
    );

    if (response.statusCode == 200) {
      return jsonDecode(response.body) as Map<String, dynamic>;
    } else {
      throw Exception(
        'Failed to load deviations: ${response.statusCode} '
        '${response.body}',
      );
    }
  }

  // Get details of one deviation
  Future<Map<String, dynamic>> getDeviationDetails(
    int deviationId,
  ) async {
    if (token == null) {
      throw Exception('Please log in first.');
    }

    final response = await http.get(
      Uri.parse('$baseUrl/api/deviations/$deviationId'),
      headers: {
        'Authorization': 'Bearer $token',
        'Content-Type': 'application/json',
      },
    );

    if (response.statusCode == 200) {
      return jsonDecode(response.body) as Map<String, dynamic>;
    } else {
      throw Exception(
        'Failed to load deviation details: ${response.statusCode}',
      );
    }
  }

  // Upload an image to a specific deviation
  Future<Map<String, dynamic>> uploadDeviationImage({
    required int deviationId,
    required PlatformFile file,
  }) async {
    if (token == null) {
      throw Exception('Please log in first.');
    }

    if (file.path == null) {
      throw Exception('Could not access the selected image.');
    }

    final fileSize = await file.length();

    if (fileSize == null) {
      throw Exception('Could not determine the image file size.');
    }

    if (fileSize > 10 * 1024 * 1024) {
      throw Exception('Image must be 10 MB or smaller.');
    }

    final request = http.MultipartRequest(
      'POST',
      Uri.parse('$baseUrl/api/deviations/$deviationId/images'),
    );

    request.headers['Authorization'] = 'Bearer $token';

    request.files.add(
      await http.MultipartFile.fromPath(
        'image',
        file.path!,
        filename: file.name,
      ),
    );

    final streamedResponse = await request.send();
    final response = await http.Response.fromStream(streamedResponse);

    if (response.statusCode == 201) {
      final data = jsonDecode(response.body) as Map<String, dynamic>;
      return data['image'] as Map<String, dynamic>;
    }

    throw Exception(
      'Failed to upload image: ${response.statusCode} ${response.body}',
    );
  }

  // Get images attached to a specific deviation
  Future<List<dynamic>> getDeviationImages(int deviationId) async {
    if (token == null) {
      throw Exception('Please log in first.');
    }

    final response = await http.get(
      Uri.parse('$baseUrl/api/deviations/$deviationId/images'),
      headers: {
        'Authorization': 'Bearer $token',
      },
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body) as Map<String, dynamic>;
      return data['images'] as List<dynamic>;
    }

    throw Exception(
      'Failed to load deviation images: ${response.statusCode} '
      '${response.body}',
    );
  }
  
  // Get comments for a specific deviation
  Future<List<dynamic>> getDeviationComments(int deviationId) async {
    if (token == null) {
      throw Exception('Please log in first.');
    }

    final response = await http.get(
      Uri.parse('$baseUrl/api/deviations/$deviationId/comments'),
      headers: {
        'Authorization': 'Bearer $token',
        'Content-Type': 'application/json',
      },
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      return data['comments'] as List<dynamic>;
    }

    throw Exception(
      'Failed to load comments: ${response.body}',
    );
  }

  // Add a comment to a specific deviation
  Future<Map<String, dynamic>> addDeviationComment({
  required int deviationId,
  required String commentText,
  }) async {
  if (token == null) {
    throw Exception('Please log in first.');
  }

  final response = await http.post(
    Uri.parse('$baseUrl/api/deviations/$deviationId/comments'),
    headers: {
      'Authorization': 'Bearer $token',
      'Content-Type': 'application/json',
    },
    body: jsonEncode({
      'comment_text': commentText,
    }),
  );

  if (response.statusCode == 201) {
    final data = jsonDecode(response.body);
    return data['comment'] as Map<String, dynamic>;
  }

  throw Exception(
    'Failed to add comment: ${response.body}',
  );
  }

  // Update deviation status or assigned user
  Future<Map<String, dynamic>> updateDeviation(
    int deviationId, {
    String? status,
    int? assignedTo,
  }) async {
    if (token == null) {
      throw Exception('Please log in first.');
    }

    final body = <String, dynamic>{};

    if (status != null) {
      body['status'] = status;
    }

    if (assignedTo != null) {
      body['assigned_to'] = assignedTo;
    }

    final response = await http.patch(
      Uri.parse('$baseUrl/api/deviations/$deviationId'),
      headers: {
        'Authorization': 'Bearer $token',
        'Content-Type': 'application/json',
      },
      body: jsonEncode(body),
    );

    if (response.statusCode == 200) {
      return jsonDecode(response.body) as Map<String, dynamic>;
    } else {
      throw Exception(
        'Failed to update deviation: ${response.statusCode} '
        '${response.body}',
      );
    }
  }

  // Get users for the assignment dropdown
  Future<List<dynamic>> getAssignmentUsers() async {
    if (token == null) {
      throw Exception('Please log in first.');
    }

    final response = await http.get(
      Uri.parse('$baseUrl/api/users'),
      headers: {
        'Authorization': 'Bearer $token',
        'Content-Type': 'application/json',
      },
    );

    if (response.statusCode == 200) {
      return jsonDecode(response.body) as List<dynamic>;
    } else {
      throw Exception(
        'Failed to load assignment users: ${response.statusCode} '
        '${response.body}',
      );
    }
  }


  // Get total overdue deviations
  Future<int> getOverdueCount() async {
    if (token == null) {
      throw Exception('Please log in first.');
    }

    final response = await http.get(
      Uri.parse('$baseUrl/analytics/overdue'),
      headers: {
        'Authorization': 'Bearer $token',
      },
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body)
          as Map<String, dynamic>;
      return data['overdue'] as int;
    }

    throw Exception(
      'Failed to load overdue count: ${response.statusCode}',
    );
  }

  // Get deviations grouped by type and status
  Future<List<dynamic>> getDeviationsByTypeAndStatus() async {
    if (token == null) {
      throw Exception('Please log in first.');
    }

    final response = await http.get(
      Uri.parse('$baseUrl/analytics/by-type-and-status'),
      headers: {
        'Authorization': 'Bearer $token',
      },
    );

    if (response.statusCode == 200) {
      return jsonDecode(response.body) as List<dynamic>;
    }

    throw Exception(
      'Failed to load type and status analytics: '
      '${response.statusCode}',
    );
  }

  // Get deviations grouped by assigned user
  Future<List<dynamic>> getDeviationsByAssignee() async {
    if (token == null) {
      throw Exception('Please log in first.');
    }

    final response = await http.get(
      Uri.parse('$baseUrl/analytics/by-assignee'),
      headers: {
        'Authorization': 'Bearer $token',
      },
    );

    if (response.statusCode == 200) {
      return jsonDecode(response.body) as List<dynamic>;
    }

    throw Exception(
      'Failed to load assignee analytics: ${response.statusCode}',
    );
  }


  // Get current logged-in user
  Future<Map<String, dynamic>> getCurrentUser() async {
    if (token == null) {
      throw Exception('Please log in first.');
    }

    final response = await http.get(
      Uri.parse('$baseUrl/auth/me'),
      headers: {
        'Authorization': 'Bearer $token',
      },
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body)
          as Map<String, dynamic>;
      return data['user'] as Map<String, dynamic>;
    }

    throw Exception(
      'Failed to load user information: ${response.statusCode}',
    );
  }

  // Change password
  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    if (token == null) {
      throw Exception('Please log in first.');
    }

    final response = await http.post(
      Uri.parse('$baseUrl/auth/change-password'),
      headers: {
        'Authorization': 'Bearer $token',
        'Content-Type': 'application/json',
      },
      body: jsonEncode({
        'current_password': currentPassword,
        'new_password': newPassword,
      }),
    );

    if (response.statusCode == 200) {
      return;
    }

    throw Exception(
      'Failed to change password: ${response.statusCode} '
      '${response.body}',
    );
  }

  // Logout
  Future<void> logout() async {
    if (token == null) {
      return;
    }

    final response = await http.post(
      Uri.parse('$baseUrl/auth/logout'),
      headers: {
        'Authorization': 'Bearer $token',
      },
    );

    if (response.statusCode == 204) {
      token = null;
      return;
    }

    throw Exception(
      'Logout failed: ${response.statusCode}',
    );
  }


  // Get all users (Admin only)
  Future<List<dynamic>> getAdminUsers() async {
    if (token == null) {
      throw Exception('Please log in first.');
    }

    final response = await http.get(
      Uri.parse('$baseUrl/admin/users'),
      headers: {
        'Authorization': 'Bearer $token',
      },
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body)
          as Map<String, dynamic>;
      return data['users'] as List<dynamic>;
    }

    throw Exception(
      'Failed to load users: ${response.statusCode} '
      '${response.body}',
    );
  }

  // Create a new user (Admin only)
  Future<Map<String, dynamic>> createUser({
    required String firstName,
    required String lastName,
    required String email,
    required String password,
    required String role,
  }) async {
    if (token == null) {
      throw Exception('Please log in first.');
    }

    final response = await http.post(
      Uri.parse('$baseUrl/admin/users'),
      headers: {
        'Authorization': 'Bearer $token',
        'Content-Type': 'application/json',
      },
      body: jsonEncode({
        'f_name': firstName,
        'l_name': lastName,
        'email': email,
        'password': password,
        'role': role,
      }),
    );

    if (response.statusCode == 201) {
      final data = jsonDecode(response.body)
          as Map<String, dynamic>;
      return data['user'] as Map<String, dynamic>;
    }

    throw Exception(
      'Failed to create user: ${response.statusCode} '
      '${response.body}',
    );
  }

  // Update an existing user (Admin only)
  Future<Map<String, dynamic>> updateUser({
    required int userId,
    String? firstName,
    String? lastName,
    String? email,
    String? role,
    bool? isActive,
  }) async {
    if (token == null) {
      throw Exception('Please log in first.');
    }

    final body = <String, dynamic>{};

    if (firstName != null) {
      body['f_name'] = firstName;
    }

    if (lastName != null) {
      body['l_name'] = lastName;
    }

    if (email != null) {
      body['email'] = email;
    }

    if (role != null) {
      body['role'] = role;
    }

    if (isActive != null) {
      body['is_active'] = isActive;
    }

    if (body.isEmpty) {
      throw Exception('Provide at least one field to update.');
    }

    final response = await http.patch(
      Uri.parse('$baseUrl/admin/users/$userId'),
      headers: {
        'Authorization': 'Bearer $token',
        'Content-Type': 'application/json',
      },
      body: jsonEncode(body),
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body)
          as Map<String, dynamic>;
      return data['user'] as Map<String, dynamic>;
    }

    throw Exception(
      'Failed to update user: ${response.statusCode} '
      '${response.body}',
    );
  }


  Future<void> resetUserPassword({
    required int userId,
    required String newPassword,
  }) async {
    if (token == null) {
      throw Exception('You are not logged in.');
    }

    final response = await http.post(
      Uri.parse('$baseUrl/admin/users/$userId/reset-password'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
      body: jsonEncode({
        'password': newPassword,
      }),
    );

    if (response.statusCode == 200) {
      return;
    }

    final data = jsonDecode(response.body);
    throw Exception(data['description'] ?? data['message'] ?? 'Failed to reset password.');
  }

}
