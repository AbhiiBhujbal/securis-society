// lib/api/api_client.dart
import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:get_storage/get_storage.dart';
import 'package:get/get.dart';
import 'api_config.dart';
import '../utils/constants.dart';

class ApiClient {
  static final _storage = GetStorage();

  static String? get token {
    final t = _storage.read(AppConstants.keyAuthToken);
    debugPrint("========== TOKEN ==========");
    debugPrint(t.toString());
    debugPrint("===========================");
    return t;
  }
  static Map<String, String> get _headers => {
    'Content-Type': 'application/json',
    'Accept': 'application/json',
    'X-API-Key': ApiConfig.apiKey,
    if (token != null) 'Authorization': 'Bearer $token',
  };

  // GET request
  static Future<Map<String, dynamic>> get(String endpoint,
      {Map<String, String>? params}) async {
    try {
      var uri = Uri.parse('${ApiConfig.baseUrl}/$endpoint');
      if (params != null && params.isNotEmpty) {
        uri = uri.replace(queryParameters: params);
      }

      final response = await http.get(uri, headers: _headers).timeout(
        const Duration(seconds: 30),
      );
      return _handleResponse(response);
    } catch (e) {
      return _handleError(e);
    }
  }

  // POST request
  static Future<Map<String, dynamic>> post(String endpoint,
      {Map<String, dynamic>? body}) async {
    try {
      final response = await http
          .post(
        Uri.parse('${ApiConfig.baseUrl}/$endpoint'),
        headers: _headers,
        body: body != null ? jsonEncode(body) : null,
      )
          .timeout(const Duration(seconds: 30));
      return _handleResponse(response);
    } catch (e) {
      return _handleError(e);
    }
  }

  // PUT request
  static Future<Map<String, dynamic>> put(String endpoint,
      {Map<String, dynamic>? body}) async {
    try {
      final response = await http
          .put(
        Uri.parse('${ApiConfig.baseUrl}/$endpoint'),
        headers: _headers,
        body: body != null ? jsonEncode(body) : null,
      )
          .timeout(const Duration(seconds: 30));
      return _handleResponse(response);
    } catch (e) {
      return _handleError(e);
    }
  }

  // DELETE request
  static Future<Map<String, dynamic>> delete(String endpoint) async {
    try {
      final response = await http
          .delete(
        Uri.parse('${ApiConfig.baseUrl}/$endpoint'),
        headers: _headers,
      )
          .timeout(const Duration(seconds: 30));
      return _handleResponse(response);
    } catch (e) {
      return _handleError(e);
    }
  }

  // Multipart request (for file uploads)
  static Future<Map<String, dynamic>> uploadFiles(
      String endpoint, {
        Map<String, String>? fields,
        Map<String, File>? files,
        List<File>? fileList,
        String fileFieldName = 'images',
      }) async {
    try {
      var uri = Uri.parse('${ApiConfig.baseUrl}/$endpoint');
      var request = http.MultipartRequest('POST', uri);

      // Add auth and API key headers
      request.headers['X-API-Key'] = ApiConfig.apiKey;
      if (token != null) {
        request.headers['Authorization'] = 'Bearer $token';
      }

      // Add fields
      if (fields != null) {
        request.fields.addAll(fields);
      }

      // Add single files
      if (files != null) {
        for (var entry in files.entries) {
          request.files.add(
            await http.MultipartFile.fromPath(entry.key, entry.value.path),
          );
        }
      }

      // Add multiple files
      if (fileList != null) {
        for (var file in fileList) {
          request.files.add(
            await http.MultipartFile.fromPath(
              '$fileFieldName[]',
              file.path,
            ),
          );
        }
      }

      final streamedResponse =
      await request.send().timeout(const Duration(seconds: 60));
      final response = await http.Response.fromStream(streamedResponse);
      return _handleResponse(response);
    } catch (e) {
      return _handleError(e);
    }
  }

  // Handle response
  static Map<String, dynamic> _handleResponse(http.Response response) {
    debugPrint('[API] Status: ${response.statusCode} | URL: ${response.request?.url}');
    debugPrint('[API] Body (first 500): ${response.body.length > 500 ? response.body.substring(0, 500) : response.body}');

    try {
      final data = jsonDecode(response.body) as Map<String, dynamic>;

      if (response.statusCode == 401) {
        _storage.remove(AppConstants.keyAuthToken);
        Get.offAllNamed('/login');
      }

      return data;
    } catch (e) {
      debugPrint('[API] JSON parse error: $e');
      debugPrint('[API] Raw body: ${response.body.length > 300 ? response.body.substring(0, 300) : response.body}');
      return {
        'success': false,
        'message': 'Server returned invalid JSON (status ${response.statusCode})',
      };
    }
  }

  // Handle error
  static Map<String, dynamic> _handleError(dynamic error) {
    debugPrint('[API] Request error: $error');
    String message = 'Something went wrong';
    if (error is SocketException) {
      message = 'No internet connection';
    } else if (error is FormatException) {
      message = 'Invalid response from server';
    } else if (error.toString().contains('TimeoutException')) {
      message = 'Request timed out';
    } else {
      message = 'Error: ${error.toString().substring(0, error.toString().length > 100 ? 100 : error.toString().length)}';
    }

    return {
      'success': false,
      'message': message,
    };
  }



  //  (Send OTP to backend first)
  static Future<Map<String, dynamic>> requestOtpToBackend(String phoneNumber) async {
    debugPrint('[AUTH] Requesting OTP from backend for phone: $phoneNumber');
    return await post('auth/send-otp', body: {
      'phone': phoneNumber,
    });
  }

  //  (Verify OTP with backend after Firebase)
  static Future<Map<String, dynamic>> verifyOtpOnBackend({
    required String phoneNumber,
    required String firebaseUid,
  }) async {
    debugPrint('[AUTH] Verifying OTP with backend for phone: $phoneNumber, UID: $firebaseUid');
    return await post('auth/verify-otp', body: {
      'phone': phoneNumber,
      'firebase_uid': firebaseUid,
      'role': 'resident',
    });
  }

  // ==========================================
  // new code

  // Auth helpers
  static void saveToken(String authToken) {
    _storage.write(AppConstants.keyAuthToken, authToken);
  }

  static void saveUserData(Map<String, dynamic> user) {
    _storage.write(AppConstants.keyUserId, user['id']);
    _storage.write(AppConstants.keyUserName, user['name'] ?? '');
    _storage.write(AppConstants.keyUserPhone, user['phone'] ?? '');
    _storage.write(AppConstants.keyUserAvatar, user['avatar'] ?? '');
  }

  static void saveSocietyData(Map<String, dynamic> data) {
    _storage.write(AppConstants.keySocietyId, data['society_id']);
    _storage.write(AppConstants.keySocietyName, data['society_name'] ?? '');
    _storage.write(AppConstants.keyFlatId, data['flat_id']);
    _storage.write(AppConstants.keyResidentId, data['resident_id']);
    _storage.write(AppConstants.keyTowerName, data['tower_name'] ?? '');
    _storage.write(AppConstants.keyFlatNumber, data['flat_number'] ?? '');
    _storage.write(AppConstants.keyIsGuard, data['is_guard'] ?? false);
    _storage.write(AppConstants.keyIsPrimary, data['is_primary'] ?? false);
  }

  static void clearAll() {
    _storage.erase();
  }

  static bool get isLoggedIn => token != null && token!.isNotEmpty;

  static int? get userId => _storage.read(AppConstants.keyUserId);
  static String get userName =>
      _storage.read(AppConstants.keyUserName) ?? '';
  static int? get societyId => _storage.read(AppConstants.keySocietyId);
  static bool get isGuard => _storage.read(AppConstants.keyIsGuard) ?? false;
  static bool get isPrimary =>
      _storage.read(AppConstants.keyIsPrimary) ?? false;
  static String get societyName =>
      _storage.read(AppConstants.keySocietyName) ?? '';
  static String get flatNumber =>
      _storage.read(AppConstants.keyFlatNumber) ?? '';
  static String get towerName =>
      _storage.read(AppConstants.keyTowerName) ?? '';
}
// // lib/api/api_client.dart
// import 'dart:convert';
// import 'dart:io';
// import 'package:flutter/foundation.dart';
// import 'package:http/http.dart' as http;
// import 'package:get_storage/get_storage.dart';
// import 'package:get/get.dart';
// import 'api_config.dart';
// import '../utils/constants.dart';
//
// class ApiClient {
//   static final _storage = GetStorage();
//
//   static String? get token => _storage.read(AppConstants.keyAuthToken);
//
//   static Map<String, String> get _headers => {
//         'Content-Type': 'application/json',
//         'Accept': 'application/json',
//         'X-API-Key': ApiConfig.apiKey,
//         if (token != null) 'Authorization': 'Bearer $token',
//       };
//
//   // GET request
//   static Future<Map<String, dynamic>> get(String endpoint,
//       {Map<String, String>? params}) async {
//     try {
//       var uri = Uri.parse('${ApiConfig.baseUrl}/$endpoint');
//       if (params != null && params.isNotEmpty) {
//         uri = uri.replace(queryParameters: params);
//       }
//
//       final response = await http.get(uri, headers: _headers).timeout(
//             const Duration(seconds: 30),
//           );
//       return _handleResponse(response);
//     } catch (e) {
//       return _handleError(e);
//     }
//   }
//
//   // POST request
//   static Future<Map<String, dynamic>> post(String endpoint,
//       {Map<String, dynamic>? body}) async {
//     try {
//       final response = await http
//           .post(
//             Uri.parse('${ApiConfig.baseUrl}/$endpoint'),
//             headers: _headers,
//             body: body != null ? jsonEncode(body) : null,
//           )
//           .timeout(const Duration(seconds: 30));
//       return _handleResponse(response);
//     } catch (e) {
//       return _handleError(e);
//     }
//   }
//
//   // PUT request
//   static Future<Map<String, dynamic>> put(String endpoint,
//       {Map<String, dynamic>? body}) async {
//     try {
//       final response = await http
//           .put(
//             Uri.parse('${ApiConfig.baseUrl}/$endpoint'),
//             headers: _headers,
//             body: body != null ? jsonEncode(body) : null,
//           )
//           .timeout(const Duration(seconds: 30));
//       return _handleResponse(response);
//     } catch (e) {
//       return _handleError(e);
//     }
//   }
//
//   // DELETE request
//   static Future<Map<String, dynamic>> delete(String endpoint) async {
//     try {
//       final response = await http
//           .delete(
//             Uri.parse('${ApiConfig.baseUrl}/$endpoint'),
//             headers: _headers,
//           )
//           .timeout(const Duration(seconds: 30));
//       return _handleResponse(response);
//     } catch (e) {
//       return _handleError(e);
//     }
//   }
//
//   // Multipart request (for file uploads)
//   static Future<Map<String, dynamic>> uploadFiles(
//     String endpoint, {
//     Map<String, String>? fields,
//     Map<String, File>? files,
//     List<File>? fileList,
//     String fileFieldName = 'images',
//   }) async {
//     try {
//       var uri = Uri.parse('${ApiConfig.baseUrl}/$endpoint');
//       var request = http.MultipartRequest('POST', uri);
//
//       // Add auth and API key headers
//       request.headers['X-API-Key'] = ApiConfig.apiKey;
//       if (token != null) {
//         request.headers['Authorization'] = 'Bearer $token';
//       }
//
//       // Add fields
//       if (fields != null) {
//         request.fields.addAll(fields);
//       }
//
//       // Add single files
//       if (files != null) {
//         for (var entry in files.entries) {
//           request.files.add(
//             await http.MultipartFile.fromPath(entry.key, entry.value.path),
//           );
//         }
//       }
//
//       // Add multiple files
//       if (fileList != null) {
//         for (var file in fileList) {
//           request.files.add(
//             await http.MultipartFile.fromPath(
//               '$fileFieldName[]',
//               file.path,
//             ),
//           );
//         }
//       }
//
//       final streamedResponse =
//           await request.send().timeout(const Duration(seconds: 60));
//       final response = await http.Response.fromStream(streamedResponse);
//       return _handleResponse(response);
//     } catch (e) {
//       return _handleError(e);
//     }
//   }
//
//   // Handle response
//   static Map<String, dynamic> _handleResponse(http.Response response) {
//     debugPrint('[API] Status: ${response.statusCode} | URL: ${response.request?.url}');
//     debugPrint('[API] Body (first 500): ${response.body.length > 500 ? response.body.substring(0, 500) : response.body}');
//
//     try {
//       final data = jsonDecode(response.body) as Map<String, dynamic>;
//
//       if (response.statusCode == 401) {
//         _storage.remove(AppConstants.keyAuthToken);
//         Get.offAllNamed('/login');
//       }
//
//       return data;
//     } catch (e) {
//       debugPrint('[API] JSON parse error: $e');
//       debugPrint('[API] Raw body: ${response.body.length > 300 ? response.body.substring(0, 300) : response.body}');
//       return {
//         'success': false,
//         'message': 'Server returned invalid JSON (status ${response.statusCode})',
//       };
//     }
//   }
//
//   // Handle error
//   static Map<String, dynamic> _handleError(dynamic error) {
//     debugPrint('[API] Request error: $error');
//     String message = 'Something went wrong';
//     if (error is SocketException) {
//       message = 'No internet connection';
//     } else if (error is FormatException) {
//       message = 'Invalid response from server';
//     } else if (error.toString().contains('TimeoutException')) {
//       message = 'Request timed out';
//     } else {
//       message = 'Error: ${error.toString().substring(0, error.toString().length > 100 ? 100 : error.toString().length)}';
//     }
//
//     return {
//       'success': false,
//       'message': message,
//     };
//   }
//
//   // Auth helpers
//   static void saveToken(String authToken) {
//     _storage.write(AppConstants.keyAuthToken, authToken);
//   }
//
//   static void saveUserData(Map<String, dynamic> user) {
//     _storage.write(AppConstants.keyUserId, user['id']);
//     _storage.write(AppConstants.keyUserName, user['name'] ?? '');
//     _storage.write(AppConstants.keyUserPhone, user['phone'] ?? '');
//     _storage.write(AppConstants.keyUserAvatar, user['avatar'] ?? '');
//   }
//
//   static void saveSocietyData(Map<String, dynamic> data) {
//     _storage.write(AppConstants.keySocietyId, data['society_id']);
//     _storage.write(AppConstants.keySocietyName, data['society_name'] ?? '');
//     _storage.write(AppConstants.keyFlatId, data['flat_id']);
//     _storage.write(AppConstants.keyResidentId, data['resident_id']);
//     _storage.write(AppConstants.keyTowerName, data['tower_name'] ?? '');
//     _storage.write(AppConstants.keyFlatNumber, data['flat_number'] ?? '');
//     _storage.write(AppConstants.keyIsGuard, data['is_guard'] ?? false);
//     _storage.write(AppConstants.keyIsPrimary, data['is_primary'] ?? false);
//   }
//
//   static void clearAll() {
//     _storage.erase();
//   }
//
//   static bool get isLoggedIn => token != null && token!.isNotEmpty;
//
//   static int? get userId => _storage.read(AppConstants.keyUserId);
//   static String get userName =>
//       _storage.read(AppConstants.keyUserName) ?? '';
//   static int? get societyId => _storage.read(AppConstants.keySocietyId);
//   static bool get isGuard => _storage.read(AppConstants.keyIsGuard) ?? false;
//   static bool get isPrimary =>
//       _storage.read(AppConstants.keyIsPrimary) ?? false;
//   static String get societyName =>
//       _storage.read(AppConstants.keySocietyName) ?? '';
//   static String get flatNumber =>
//       _storage.read(AppConstants.keyFlatNumber) ?? '';
//   static String get towerName =>
//       _storage.read(AppConstants.keyTowerName) ?? '';
// }
