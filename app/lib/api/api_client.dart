import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:get_storage/get_storage.dart';
import 'package:get/get.dart';
import 'api_config.dart';
import '../utils/constants.dart';
import '../services/tuya_service.dart';

class ApiClient {
  static final _storage = GetStorage();

  static String? get token => _storage.read(AppConstants.keyAuthToken);

  static Map<String, String> get _headers => {
    'Content-Type': 'application/json',
    'Accept': 'application/json',
    'X-API-Key': ApiConfig.apiKey,
    if (token != null) 'Authorization': 'Bearer $token',
  };

  // ------ GET ------
  static Future<Map<String, dynamic>> get(
      String endpoint, {
        Map<String, String>? params,
      }) async {
    try {
      var uri = Uri.parse('${ApiConfig.baseUrl}/$endpoint');

      if (params != null && params.isNotEmpty) {
        uri = uri.replace(queryParameters: params);
      }

      debugPrint('================ API GET ================');
      debugPrint('URL: $uri');
      debugPrint('Endpoint: $endpoint');
      debugPrint('Query Params: $params');
      debugPrint('Headers: $_headers');
      debugPrint('Token: ${token != null ? "Present" : "MISSING"}');
      debugPrint('=========================================');

      final response = await http.get(
        uri,
        headers: _headers,
      ).timeout(
        const Duration(seconds: 30),
      );

      return _handleResponse(response);
    } catch (e) {
      return _handleError(e);
    }
  }

  // ------ POST ------
  static Future<Map<String, dynamic>> post(String endpoint,
      {Map<String, dynamic>? body}) async {
    try {
      debugPrint('[API] POST Token: ${token != null ? "Present" : "MISSING"}');
      final response = await http
          .post(
        Uri.parse('${ApiConfig.baseUrl}/$endpoint'),
        headers: _headers,
        body: body != null ? jsonEncode(body) : null,
      )
          .timeout(const Duration(seconds: 30));
      debugPrint("Api client Endpoint : $response");
      return _handleResponse(response);
    } catch (e) {
      return _handleError(e);
    }
  }

  // ------ PUT ------
  static Future<Map<String, dynamic>> put(String endpoint,
      {Map<String, dynamic>? body}) async {
    try {
      debugPrint('[API] PUT Token: ${token != null ? "Present" : "MISSING"}');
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

  // ------ DELETE ------
  static Future<Map<String, dynamic>> delete(String endpoint) async {
    try {
      debugPrint('[API] DELETE Token: ${token != null ? "Present" : "MISSING"}');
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

  // ------ Multipart (File Upload) ------
  static Future<Map<String, dynamic>> uploadFiles(
      String endpoint, {
        Map<String, String>? fields,
        Map<String, File>? files,
        List<File>? fileList,
        String fileFieldName = 'images',
      }) async {
    try {
      final uri = Uri.parse('${ApiConfig.baseUrl}/$endpoint');

      print("\n================= UPLOAD REQUEST =================");
      print("URL : $uri");

      final request = http.MultipartRequest('POST', uri);

      request.headers['X-API-Key'] = ApiConfig.apiKey;
      if (token != null) {
        request.headers['Authorization'] = 'Bearer $token';
      }

      print("\nHeaders:");
      request.headers.forEach((key, value) {
        print("$key : $value");
      });

      // Add Fields
      if (fields != null && fields.isNotEmpty) {
        request.fields.addAll(fields);

        print("\n========== FORM FIELDS ==========");
        fields.forEach((key, value) {
          print("$key : $value");
        });
      }

      // Add Single Files
      if (files != null && files.isNotEmpty) {
        print("\n========== FILES ==========");

        for (final entry in files.entries) {
          final file = entry.value;

          print("--------------------------------");
          print("Field Name : ${entry.key}");
          print("Local Path : ${file.path}");
          print("Exists     : ${await file.exists()}");
          print("File Size  : ${await file.length()} bytes");

          final multipartFile = await http.MultipartFile.fromPath(
            entry.key,
            file.path,
          );

          request.files.add(multipartFile);

          print("Filename   : ${multipartFile.filename}");
          print("Length     : ${multipartFile.length}");
        }
      }

      // Add Multiple Files
      if (fileList != null && fileList.isNotEmpty) {
        print("\n========== MULTIPLE FILES ==========");

        for (final file in fileList) {
          print("Path : ${file.path}");

          final multipartFile = await http.MultipartFile.fromPath(
            '$fileFieldName[]',
            file.path,
          );

          request.files.add(multipartFile);

          print("Filename : ${multipartFile.filename}");
        }
      }

      print("\n========== REQUEST SUMMARY ==========");
      print("Total Fields : ${request.fields.length}");
      print("Total Files  : ${request.files.length}");

      print("\nMultipart Files:");
      for (final file in request.files) {
        print(
            "Field=${file.field}, Filename=${file.filename}, Length=${file.length}");
      }

      print("\nSending Request...");

      final streamedResponse =
      await request.send().timeout(const Duration(seconds: 60));

      print("\n========== SERVER RESPONSE ==========");
      print("Status Code : ${streamedResponse.statusCode}");

      final response = await http.Response.fromStream(streamedResponse);

      print("Raw Response:");
      print(response.body);

      final result = _handleResponse(response);

      print("\n========== PARSED RESPONSE ==========");
      print(result);

      if (result['success'] == true) {
        print("\n✅ Upload Successful");

        if (result['data'] != null) {
          print("Returned Data : ${result['data']}");

          if (result['data'] is Map) {
            final data = result['data'];

            if (data.containsKey('photo')) {
              final photo = data['photo'];

              print("Uploaded Photo Path : $photo");

              if (photo != null &&
                  photo.toString().isNotEmpty &&
                  photo.toString().startsWith('/')) {
                final imageUrl =
                    "${Uri.parse(ApiConfig.baseUrl).origin}$photo";

                print("Uploaded Photo URL : $imageUrl");
              }
            } else {
              print("⚠️ Photo key not found in API response.");
            }
          }
        }
      } else {
        print("\n❌ Upload Failed");
        print("Message : ${result['message']}");
      }

      print("================= END =================\n");

      return result;
    } catch (e, stackTrace) {
      print("\n================= UPLOAD ERROR =================");
      print("Error : $e");
      print(stackTrace);
      print("===============================================\n");

      return _handleError(e);
    }
  }

  // ------ Response Handler ------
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
      return {
        'success': false,
        'message': 'Server returned invalid JSON (status ${response.statusCode})',
      };
    }
  }

  // ------ Error Handler ------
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
      message = 'Error: ${error.toString()}';
    }
    return {
      'success': false,
      'message': message,
    };
  }

  // ======== Auth Helpers ========
  static void saveToken(String authToken) {
    _storage.write(AppConstants.keyAuthToken, authToken);
    TuyaService.silentLogin();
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
    _storage.write('resident_type', data['resident_type'] ?? 'owner');
    _storage.write('lease_end', data['lease_end']);
  }

  static void clearAll() {
    TuyaService.logout();
    _storage.erase();
  }

  static bool get isLoggedIn => token != null && token!.isNotEmpty;

  static int? get userId => _storage.read(AppConstants.keyUserId);
  static String get userName => _storage.read(AppConstants.keyUserName) ?? '';
  static int? get societyId => _storage.read(AppConstants.keySocietyId);
  static bool get isGuard => _storage.read(AppConstants.keyIsGuard) ?? false;
  static bool get isPrimary => _storage.read(AppConstants.keyIsPrimary) ?? false;
  static String get societyName => _storage.read(AppConstants.keySocietyName) ?? '';
  static String get flatNumber => _storage.read(AppConstants.keyFlatNumber) ?? '';
  static String get towerName => _storage.read(AppConstants.keyTowerName) ?? '';
  static String get residentType => _storage.read('resident_type') ?? 'owner';
  static bool get isTenant => residentType == 'tenant';
  static String? get leaseEnd => _storage.read('lease_end');
}