// lib/screens/otp_screen.dart
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';
import '../../api/api_client.dart';
import '../../utils/colors.dart';
import '../../utils/constants.dart';
import '../../utils/helpers.dart';
import 'package:firebase_auth/firebase_auth.dart';

class OtpScreen extends StatefulWidget {
  const OtpScreen({super.key});

  @override
  State<OtpScreen> createState() => _OtpScreenState();
}

class _OtpScreenState extends State<OtpScreen> {
  final List<TextEditingController> _controllers =
  List.generate(6, (_) => TextEditingController());
  final List<FocusNode> _focusNodes = List.generate(6, (_) => FocusNode());
  bool _isLoading = false;
  int _resendSeconds = 30;
  Timer? _timer;
  late String _phone;
  late String _verificationId;

  @override
  void initState() {
    super.initState();
    _phone = Get.arguments?['phone'] ?? '';
    _verificationId = Get.arguments?['verificationId'] ?? '';
    _startTimer();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _focusNodes[0].requestFocus();
    });
  }

  void _startTimer() {
    _resendSeconds = 30;
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_resendSeconds > 0) {
        setState(() => _resendSeconds--);
      } else {
        timer.cancel();
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    for (final c in _controllers) {
      c.dispose();
    }
    for (final f in _focusNodes) {
      f.dispose();
    }
    super.dispose();
  }

  String get _otp => _controllers.map((c) => c.text).join();

  // ✅ UPDATED _verifyOtp METHOD - Ab backend call sahi se handle karega
  Future<void> _verifyOtp() async {
    print("========== VERIFY OTP START ==========");

    print("Entered OTP: $_otp");
    print("OTP Length: ${_otp.length}");
    print("Phone Number: $_phone");
    print("Verification ID: $_verificationId");

    if (_otp.length != 6) {
      print("ERROR: OTP length is not 6");
      AppHelpers.showError('Please enter complete OTP');
      return;
    }

    setState(() => _isLoading = true);

    try {
      // ✅ STEP 1: Firebase se OTP verify karo
      print("STEP 1: Creating Firebase credential");

      PhoneAuthCredential credential = PhoneAuthProvider.credential(
        verificationId: _verificationId,
        smsCode: _otp,
      );

      print("Credential Created Successfully");

      print("STEP 2: Signing in with Firebase");

      UserCredential userCredential =
      await FirebaseAuth.instance.signInWithCredential(credential);

      print("Firebase Sign In Success");
      print("Firebase User: ${userCredential.user}");
      print("Firebase UID: ${userCredential.user?.uid}");
      print("Firebase Phone: ${userCredential.user?.phoneNumber}");

      String firebaseUid = userCredential.user!.uid;

      // ✅ STEP 2: Backend se verify karo (using ApiClient.verifyOtpOnBackend)
      final requestBody = {
        'phone': _phone,
        'firebase_uid': firebaseUid,
        'role': 'resident',
      };

      print("STEP 3: Sending Backend Verify Request");
      print("VERIFY API BODY: $requestBody");

      // ✅ Using the dedicated verify method
      final response = await ApiClient.verifyOtpOnBackend(
        phoneNumber: _phone,
        firebaseUid: firebaseUid,
      );

      print("VERIFY API RESPONSE:");
      print(response);

      if (response['success'] == true) {
        print("✅ Backend Verification Success");

        final data = response['data'] ?? {};
        final storage = GetStorage();

        // ✅ Save token and user data
        if (data['token'] != null) {
          await storage.write(AppConstants.keyAuthToken, data['token']);
          print("TOKEN Saved: ${data['token']}");
        }

        await storage.write(AppConstants.keyUserId, data['user_id'] ?? firebaseUid);
        await storage.write(AppConstants.keyUserName, data['name'] ?? '');
        await storage.write(AppConstants.keyUserPhone, _phone);
        await storage.write(AppConstants.keySocietyId, data['society_id']);
        await storage.write(AppConstants.keySocietyName, data['society_name'] ?? '');
        await storage.write(AppConstants.keyIsGuard, data['is_guard'] ?? false);
        await storage.write(AppConstants.keyIsPrimary, data['is_primary'] ?? false);

        if (data['flat_id'] != null) {
          await storage.write(AppConstants.keyFlatId, data['flat_id']);
        }
        if (data['resident_id'] != null) {
          await storage.write(AppConstants.keyResidentId, data['resident_id']);
        }
        if (data['tower_name'] != null) {
          await storage.write(AppConstants.keyTowerName, data['tower_name']);
        }
        if (data['flat_number'] != null) {
          await storage.write(AppConstants.keyFlatNumber, data['flat_number']);
        }

        print("✅ Storage Saved Successfully");
        AppHelpers.showSuccess('Welcome back!');
        Get.offAllNamed('/home');
      } else {
        print("❌ Backend Verification Failed");
        print("MESSAGE: ${response['message']}");

        AppHelpers.showError(response['message'] ?? 'Invalid OTP');

        // Backend failed - sign out from Firebase as well
        await FirebaseAuth.instance.signOut();
      }
    } catch (e, stackTrace) {
      print("========== VERIFY OTP ERROR ==========");
      print("ERROR: $e");
      print("STACKTRACE: $stackTrace");

      AppHelpers.showError('Verification failed. Try again.');

      // Sign out from Firebase if there was an error
      try {
        await FirebaseAuth.instance.signOut();
      } catch (_) {}
    } finally {
      print("========== VERIFY OTP END ==========");
      setState(() => _isLoading = false);
    }
  }

  // ✅ UPDATED _resendOtp METHOD - Backend ko pehle call karega
  Future<void> _resendOtp() async {
    if (_resendSeconds > 0) return;

    setState(() => _isLoading = true);

    try {
      print("========== RESEND OTP ==========");
      print("Phone: $_phone");

      // ✅ STEP 1: Pehle BACKEND ko resend request karo
      final backendResponse = await ApiClient.requestOtpToBackend(_phone);

      print("Backend Resend Response: $backendResponse");

      if (backendResponse['success'] == true) {
        // ✅ STEP 2: Firebase se naya OTP bhejo
        await FirebaseAuth.instance.verifyPhoneNumber(
          phoneNumber: "+91$_phone",

          verificationCompleted: (PhoneAuthCredential credential) {},

          verificationFailed: (FirebaseAuthException e) {
            print("Firebase Resend Error: ${e.message}");
            AppHelpers.showError("Failed to resend OTP");
            setState(() => _isLoading = false);
          },

          codeSent: (String newVerificationId, int? resendToken) {
            print("✅ New OTP sent successfully!");
            setState(() {
              _verificationId = newVerificationId;
              _isLoading = false;
            });

            // Clear OTP fields
            for (var controller in _controllers) {
              controller.clear();
            }
            _focusNodes[0].requestFocus();

            AppHelpers.showSuccess('OTP resent successfully');
            _startTimer();
          },

          codeAutoRetrievalTimeout: (String verificationId) {},
        );
      } else {
        String errorMsg = backendResponse['message'] ?? 'Failed to resend OTP';
        AppHelpers.showError(errorMsg);
        setState(() => _isLoading = false);
      }

    } catch (e) {
      print("RESEND ERROR: $e");
      AppHelpers.showError('Failed to resend OTP');
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final maskedPhone = _phone.isNotEmpty
        ? '${_phone.substring(0, 4)}****${_phone.substring(_phone.length - 2)}'
        : '';

    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(gradient: AppColors.primaryGradient),
        child: SafeArea(
          child: Column(
            children: [
              // Header
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                child: Row(
                  children: [
                    IconButton(
                      icon: const Icon(Icons.arrow_back_ios, color: Colors.white, size: 20),
                      onPressed: () => Get.back(),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              const Icon(Icons.lock_outline, size: 48, color: Colors.white),
              const SizedBox(height: 16),
              const Text(
                'Verify OTP',
                style: TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Enter the 6-digit code sent to $maskedPhone',
                style: TextStyle(fontSize: 14, color: Colors.white.withOpacity(0.7)),
              ),
              const SizedBox(height: 36),
              // OTP card
              Expanded(
                child: Container(
                  width: double.infinity,
                  decoration: const BoxDecoration(
                    color: AppColors.background,
                    borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
                  ),
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      children: [
                        const SizedBox(height: 16),
                        // OTP boxes
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                          children: List.generate(6, (i) {
                            return SizedBox(
                              width: 48,
                              height: 56,
                              child: TextFormField(
                                controller: _controllers[i],
                                focusNode: _focusNodes[i],
                                keyboardType: TextInputType.number,
                                textAlign: TextAlign.center,
                                maxLength: 1,
                                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                                style: const TextStyle(
                                  fontSize: 22,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.textPrimary,
                                ),
                                decoration: InputDecoration(
                                  counterText: '',
                                  filled: true,
                                  fillColor: AppColors.surface,
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(12),
                                    borderSide: const BorderSide(color: AppColors.divider),
                                  ),
                                  enabledBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(12),
                                    borderSide: const BorderSide(color: AppColors.divider),
                                  ),
                                  focusedBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(12),
                                    borderSide: const BorderSide(color: AppColors.accent, width: 2),
                                  ),
                                  contentPadding: const EdgeInsets.symmetric(vertical: 14),
                                ),
                                onChanged: (val) {
                                  if (val.isNotEmpty && i < 5) {
                                    _focusNodes[i + 1].requestFocus();
                                  } else if (val.isEmpty && i > 0) {
                                    _focusNodes[i - 1].requestFocus();
                                  }
                                  if (_otp.length == 6) _verifyOtp();
                                },
                              ),
                            );
                          }),
                        ),
                        const SizedBox(height: 32),
                        SizedBox(
                          width: double.infinity,
                          height: 54,
                          child: ElevatedButton(
                            onPressed: _isLoading ? null : _verifyOtp,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.accent,
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                              elevation: 0,
                            ),
                            child: _isLoading
                                ? const SizedBox(
                              width: 24,
                              height: 24,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.5,
                                color: Colors.white,
                              ),
                            )
                                : const Text(
                              'Verify',
                              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                            ),
                          ),
                        ),
                        const SizedBox(height: 24),
                        // Resend
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              "Didn't receive the code? ",
                              style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
                            ),
                            GestureDetector(
                              onTap: _resendSeconds == 0 && !_isLoading ? _resendOtp : null,
                              child: Text(
                                _resendSeconds > 0
                                    ? 'Resend in ${_resendSeconds}s'
                                    : 'Resend OTP',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: _resendSeconds > 0
                                      ? AppColors.textHint
                                      : AppColors.accent,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// // lib/screens/otp_screen.dart
// import 'dart:async';
// import 'package:flutter/material.dart';
// import 'package:flutter/services.dart';
// import 'package:get/get.dart';
// import 'package:get_storage/get_storage.dart';
// import '../../api/api_client.dart';
// import '../../utils/colors.dart';
// import '../../utils/constants.dart';
// import '../../utils/helpers.dart';
// import 'package:firebase_auth/firebase_auth.dart';
//
// class OtpScreen extends StatefulWidget {
//   const OtpScreen({super.key});
//
//   @override
//   State<OtpScreen> createState() => _OtpScreenState();
// }
//
// class _OtpScreenState extends State<OtpScreen> {
//   final List<TextEditingController> _controllers =
//   List.generate(6, (_) => TextEditingController());
//   final List<FocusNode> _focusNodes = List.generate(6, (_) => FocusNode());
//   bool _isLoading = false;
//   int _resendSeconds = 30;
//   Timer? _timer;
//   late String _phone;
//   late String _verificationId;
//
//   @override
//   void initState() {
//     super.initState();
//     _phone = Get.arguments?['phone'] ?? '';
//     _verificationId = Get.arguments?['verificationId'] ?? ''; // ✅ ADD THIS
//     _startTimer();
//
//     WidgetsBinding.instance.addPostFrameCallback((_) {
//       _focusNodes[0].requestFocus();
//     });
//   }
//
//   void _startTimer() {
//     _resendSeconds = 30;
//     _timer?.cancel();
//     _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
//       if (_resendSeconds > 0) {
//         setState(() => _resendSeconds--);
//       } else {
//         timer.cancel();
//       }
//     });
//   }
//
//   @override
//   void dispose() {
//     _timer?.cancel();
//     for (final c in _controllers) {
//       c.dispose();
//     }
//     for (final f in _focusNodes) {
//       f.dispose();
//     }
//     super.dispose();
//   }
//
//   String get _otp => _controllers.map((c) => c.text).join();
//
//   Future<void> _verifyOtp() async {
//     print("========== VERIFY OTP START ==========");
//
//     print("Entered OTP: $_otp");
//     print("OTP Length: ${_otp.length}");
//     print("Phone Number: $_phone");
//     print("Verification ID: $_verificationId");
//
//     if (_otp.length != 6) {
//       print("ERROR: OTP length is not 6");
//       AppHelpers.showError('Please enter complete OTP');
//       return;
//     }
//
//     setState(() => _isLoading = true);
//
//     try {
//       print("STEP 1: Creating Firebase credential");
//
//       PhoneAuthCredential credential = PhoneAuthProvider.credential(
//         verificationId: _verificationId,
//         smsCode: _otp,
//       );
//
//       print("Credential Created Successfully");
//
//       print("STEP 2: Signing in with Firebase");
//
//       UserCredential userCredential =
//       await FirebaseAuth.instance.signInWithCredential(credential);
//
//       print("Firebase Sign In Success");
//
//       print("Firebase User: ${userCredential.user}");
//       print("Firebase UID: ${userCredential.user?.uid}");
//       print("Firebase Phone: ${userCredential.user?.phoneNumber}");
//
//       String firebaseUid = userCredential.user!.uid;
//
//       final requestBody = {
//         'phone': _phone,
//         'firebase_uid': firebaseUid,
//         'role': 'resident',//..............
//       };
//
//       print("STEP 3: Sending Backend Verify Request");
//       print("VERIFY API BODY: $requestBody");
//
//       final response = await ApiClient.post(
//         'auth/verify-otp',
//         body: requestBody,
//       );
//
//       print("VERIFY API RESPONSE:");
//       print(response);
//
//       if (response['success'] == true) {
//         print("Backend Verification Success");
//
//         final data = response['data'] ?? {};
//
//         print("TOKEN: ${data['token']}");
//         print("USER ID: ${data['user_id']}");
//         print("NAME: ${data['name']}");
//         print("SOCIETY ID: ${data['society_id']}");
//
//         final storage = GetStorage();
//
//         await storage.write(AppConstants.keyAuthToken, data['token']);
//         await storage.write(AppConstants.keyUserId, data['user_id']);
//         await storage.write(AppConstants.keyUserName, data['name'] ?? '');
//         await storage.write(AppConstants.keyUserPhone, _phone);
//         await storage.write(AppConstants.keySocietyId, data['society_id']);
//         await storage.write(
//             AppConstants.keySocietyName, data['society_name'] ?? '');
//
//         print("Storage Saved Successfully");
//
//         AppHelpers.showSuccess('Welcome back!');
//         Get.offAllNamed('/home');
//       } else {
//         print("Backend Verification Failed");
//         print("MESSAGE: ${response['message']}");
//
//         AppHelpers.showError(response['message'] ?? 'Invalid OTP');
//       }
//     } catch (e, stackTrace) {
//       print("========== VERIFY OTP ERROR ==========");
//       print("ERROR: $e");
//       print("STACKTRACE: $stackTrace");
//
//       AppHelpers.showError('Verification failed. Try again.');
//     } finally {
//       print("========== VERIFY OTP END ==========");
//       setState(() => _isLoading = false);
//     }
//   }
//
//   Future<void> _resendOtp() async {
//     if (_resendSeconds > 0) return;
//
//     try {
//       final requestBody = {
//         'phone': _phone,
//         'role': 'guard',
//       };
//
//       print("========== RESEND OTP ==========");
//       print("RESEND BODY: $requestBody");
//
//       final response = await ApiClient.post(
//         'auth/send-otp',
//         body: requestBody,
//       );
//
//       print("RESEND RESPONSE:");
//       print(response);
//
//       if (response['success'] == true) {
//         AppHelpers.showSuccess('OTP resent');
//         _startTimer();
//       } else {
//         AppHelpers.showError(response['message'] ?? 'Failed to resend');
//       }
//     } catch (e) {
//       print("RESEND ERROR: $e");
//       AppHelpers.showError('Failed to resend OTP');
//     }
//   }
//
//   @override
//   Widget build(BuildContext context) {
//     final maskedPhone = _phone.isNotEmpty
//         ? '${_phone.substring(0, 4)}****${_phone.substring(_phone.length - 2)}'
//         : '';
//
//     return Scaffold(
//       body: Container(
//         decoration: const BoxDecoration(gradient: AppColors.primaryGradient),
//         child: SafeArea(
//           child: Column(
//             children: [
//               // Header
//               Padding(
//                 padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
//                 child: Row(
//                   children: [
//                     IconButton(
//                       icon: const Icon(Icons.arrow_back_ios, color: Colors.white, size: 20),
//                       onPressed: () => Get.back(),
//                     ),
//                   ],
//                 ),
//               ),
//               const SizedBox(height: 20),
//               const Icon(Icons.lock_outline, size: 48, color: Colors.white),
//               const SizedBox(height: 16),
//               const Text(
//                 'Verify OTP',
//                 style: TextStyle(
//                   fontSize: 26,
//                   fontWeight: FontWeight.w800,
//                   color: Colors.white,
//                 ),
//               ),
//               const SizedBox(height: 8),
//               Text(
//                 'Enter the 6-digit code sent to $maskedPhone',
//                 style: TextStyle(fontSize: 14, color: Colors.white.withOpacity(0.7)),
//               ),
//               const SizedBox(height: 36),
//               // OTP card
//               Expanded(
//                 child: Container(
//                   width: double.infinity,
//                   decoration: const BoxDecoration(
//                     color: AppColors.background,
//                     borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
//                   ),
//                   child: SingleChildScrollView(
//                     padding: const EdgeInsets.all(24),
//                     child: Column(
//                       children: [
//                         const SizedBox(height: 16),
//                         // OTP boxes
//                         Row(
//                           mainAxisAlignment: MainAxisAlignment.spaceEvenly,
//                           children: List.generate(6, (i) {
//                             return SizedBox(
//                               width: 48,
//                               height: 56,
//                               child: TextFormField(
//                                 controller: _controllers[i],
//                                 focusNode: _focusNodes[i],
//                                 keyboardType: TextInputType.number,
//                                 textAlign: TextAlign.center,
//                                 maxLength: 1,
//                                 inputFormatters: [FilteringTextInputFormatter.digitsOnly],
//                                 style: const TextStyle(
//                                   fontSize: 22,
//                                   fontWeight: FontWeight.w700,
//                                   color: AppColors.textPrimary,
//                                 ),
//                                 decoration: InputDecoration(
//                                   counterText: '',
//                                   filled: true,
//                                   fillColor: AppColors.surface,
//                                   border: OutlineInputBorder(
//                                     borderRadius: BorderRadius.circular(12),
//                                     borderSide: const BorderSide(color: AppColors.divider),
//                                   ),
//                                   enabledBorder: OutlineInputBorder(
//                                     borderRadius: BorderRadius.circular(12),
//                                     borderSide: const BorderSide(color: AppColors.divider),
//                                   ),
//                                   focusedBorder: OutlineInputBorder(
//                                     borderRadius: BorderRadius.circular(12),
//                                     borderSide: const BorderSide(color: AppColors.accent, width: 2),
//                                   ),
//                                   contentPadding: const EdgeInsets.symmetric(vertical: 14),
//                                 ),
//                                 onChanged: (val) {
//                                   if (val.isNotEmpty && i < 5) {
//                                     _focusNodes[i + 1].requestFocus();
//                                   } else if (val.isEmpty && i > 0) {
//                                     _focusNodes[i - 1].requestFocus();
//                                   }
//                                   if (_otp.length == 6) _verifyOtp();
//                                 },
//                               ),
//                             );
//                           }),
//                         ),
//                         const SizedBox(height: 32),
//                         SizedBox(
//                           width: double.infinity,
//                           height: 54,
//                           child: ElevatedButton(
//                             onPressed: _isLoading ? null : _verifyOtp,
//                             style: ElevatedButton.styleFrom(
//                               backgroundColor: AppColors.accent,
//                               foregroundColor: Colors.white,
//                               shape: RoundedRectangleBorder(
//                                 borderRadius: BorderRadius.circular(14),
//                               ),
//                               elevation: 0,
//                             ),
//                             child: _isLoading
//                                 ? const SizedBox(
//                               width: 24,
//                               height: 24,
//                               child: CircularProgressIndicator(
//                                 strokeWidth: 2.5,
//                                 color: Colors.white,
//                               ),
//                             )
//                                 : const Text(
//                               'Verify',
//                               style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
//                             ),
//                           ),
//                         ),
//                         const SizedBox(height: 24),
//                         // Resend
//                         Row(
//                           mainAxisAlignment: MainAxisAlignment.center,
//                           children: [
//                             Text(
//                               "Didn't receive the code? ",
//                               style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
//                             ),
//                             GestureDetector(
//                               onTap: _resendSeconds == 0 ? _resendOtp : null,
//                               child: Text(
//                                 _resendSeconds > 0
//                                     ? 'Resend in ${_resendSeconds}s'
//                                     : 'Resend OTP',
//                                 style: TextStyle(
//                                   fontSize: 13,
//                                   fontWeight: FontWeight.w700,
//                                   color: _resendSeconds > 0
//                                       ? AppColors.textHint
//                                       : AppColors.accent,
//                                 ),
//                               ),
//                             ),
//                           ],
//                         ),
//                       ],
//                     ),
//                   ),
//                 ),
//               ),
//             ],
//           ),
//         ),
//       ),
//     );
//   }
// }
