import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import '../../api/api_client.dart';
import '../../utils/colors.dart';
import '../../utils/helpers.dart';
import 'otp_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen>
    with SingleTickerProviderStateMixin {
  final _phoneController = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  bool _isLoading = false;
  late AnimationController _animController;
  late Animation<double> _fadeIn;
  late Animation<Offset> _slideUp;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );
    _fadeIn = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(parent: _animController, curve: Curves.easeIn),
    );
    _slideUp = Tween<Offset>(begin: const Offset(0, 0.15), end: Offset.zero).animate(
      CurvedAnimation(parent: _animController, curve: Curves.easeOut),
    );
    _animController.forward();
  }

  @override
  void dispose() {
    _phoneController.dispose();
    _animController.dispose();
    super.dispose();
  }

  // ✅ UPDATED _sendOtp METHOD - Ab backend call bhi karega
  Future<void> _sendOtp() async {
    String phone = _phoneController.text.trim();

    if (phone.isEmpty || phone.length != 10) {
      AppHelpers.showError("Enter valid phone number");
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      // frist BACKEND ko OTP request karo
      print("📞 Calling backend to request OTP for: $phone");
      final backendResponse = await ApiClient.requestOtpToBackend(phone);

      print("📨 Backend response: $backendResponse");

      //  STEP 2: Check if backend accepted
      if (backendResponse['success'] == true) {

        print(" Backend accepted, now sending Firebase OTP");
        await _sendFirebaseOtp(phone);
      } else {
        //
        String errorMsg = backendResponse['message'] ?? 'Failed to request OTP';
        AppHelpers.showError(errorMsg);
        setState(() {
          _isLoading = false;
        });
      }

    } catch (e) {
      print(" SEND OTP ERROR: $e");
      AppHelpers.showError("Failed to send OTP. Please try again.");
      setState(() {
        _isLoading = false;
      });
    }
  }


  Future<void> _sendFirebaseOtp(String phone) async {
    try {
      await FirebaseAuth.instance.verifyPhoneNumber(
        phoneNumber: "+91$phone",

        verificationCompleted: (PhoneAuthCredential credential) {
          print("Auto verification completed");
        },

        verificationFailed: (FirebaseAuthException e) {
          print(" Firebase ERROR: ${e.message}");
          AppHelpers.showError("OTP failed to send");
          setState(() {
            _isLoading = false;
          });
        },

        codeSent: (String verificationId, int? resendToken) {
          print("OTP sent successfully!");
          setState(() {
            _isLoading = false;
          });
          Get.to(() => const OtpScreen(), arguments: {
            'phone': phone,
            'verificationId': verificationId,
          });
        },

        codeAutoRetrievalTimeout: (String verificationId) {
          print(" Auto retrieval timeout");
        },
      );
    } catch (e) {
      print(" Firebase send error: $e");
      AppHelpers.showError("Failed to send OTP");
      setState(() {
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(gradient: AppColors.primaryGradient),
        child: SafeArea(
          child: FadeTransition(
            opacity: _fadeIn,
            child: SlideTransition(
              position: _slideUp,
              child: Column(
                children: [
                  const SizedBox(height: 60),
                  // Logo and branding
                  Container(
                    width: 80,
                    height: 80,
                    decoration: BoxDecoration(
                      color: AppColors.accent,
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.accent.withOpacity(0.3),
                          blurRadius: 20,
                          spreadRadius: 3,
                        ),
                      ],
                    ),
                    child: const Icon(Icons.shield_outlined, size: 44, color: Colors.white),
                  ),
                  const SizedBox(height: 20),
                  const Text(
                    'SecurIS Gatekeeper',
                    style: TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                      letterSpacing: 1,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Login to manage your gate',
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.white.withOpacity(0.7),
                    ),
                  ),
                  const SizedBox(height: 48),
                  // Login card
                  Expanded(
                    child: Container(
                      width: double.infinity,
                      decoration: const BoxDecoration(
                        color: AppColors.background,
                        borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
                      ),
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.all(24),
                        child: Form(
                          key: _formKey,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const SizedBox(height: 12),
                              const Text(
                                'Phone Number',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                              const SizedBox(height: 10),
                              TextFormField(
                                controller: _phoneController,
                                keyboardType: TextInputType.phone,
                                inputFormatters: [
                                  FilteringTextInputFormatter.digitsOnly,
                                  LengthLimitingTextInputFormatter(10),
                                ],
                                style: const TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.textPrimary,
                                  letterSpacing: 1.5,
                                ),
                                decoration: InputDecoration(
                                  prefixIcon: Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 14),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        const Text('🇮🇳', style: TextStyle(fontSize: 20)),
                                        const SizedBox(width: 6),
                                        const Text(
                                          '+91',
                                          style: TextStyle(
                                            fontSize: 18,
                                            fontWeight: FontWeight.w600,
                                            color: AppColors.textPrimary,
                                          ),
                                        ),
                                        const SizedBox(width: 10),
                                        Container(
                                          width: 1,
                                          height: 24,
                                          color: AppColors.divider,
                                        ),
                                      ],
                                    ),
                                  ),
                                  hintText: 'Enter 10-digit number',
                                  hintStyle: const TextStyle(
                                    fontSize: 16,
                                    color: AppColors.textHint,
                                    fontWeight: FontWeight.normal,
                                  ),
                                  filled: true,
                                  fillColor: AppColors.surface,
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(14),
                                    borderSide: const BorderSide(color: AppColors.divider),
                                  ),
                                  enabledBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(14),
                                    borderSide: const BorderSide(color: AppColors.divider),
                                  ),
                                  focusedBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(14),
                                    borderSide: const BorderSide(color: AppColors.accent, width: 1.5),
                                  ),
                                  contentPadding: const EdgeInsets.symmetric(vertical: 18),
                                ),
                                validator: (val) {
                                  if (val == null || val.isEmpty) return 'Phone number is required';
                                  if (val.length != 10) return 'Enter a valid 10-digit number';
                                  return null;
                                },
                              ),
                              const SizedBox(height: 28),
                              SizedBox(
                                width: double.infinity,
                                height: 54,
                                child: ElevatedButton(
                                  onPressed: _isLoading ? null : _sendOtp,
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
                                    'Send OTP',
                                    style: TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 24),
                              Center(
                                child: Text(
                                  'Only authorized guards can login',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// import 'package:firebase_auth/firebase_auth.dart';
// import 'package:flutter/material.dart';
// import 'package:flutter/services.dart';
// import 'package:get/get.dart';
// import '../../api/api_client.dart';
// import '../../utils/colors.dart';
// import '../../utils/helpers.dart';
// import 'otp_screen.dart';
//
// class LoginScreen extends StatefulWidget {
//   const LoginScreen({super.key});
//
//   @override
//   State<LoginScreen> createState() => _LoginScreenState();
// }
//
// class _LoginScreenState extends State<LoginScreen>
//     with SingleTickerProviderStateMixin {
//   final _phoneController = TextEditingController();
//   final _formKey = GlobalKey<FormState>();
//   bool _isLoading = false;
//   late AnimationController _animController;
//   late Animation<double> _fadeIn;
//   late Animation<Offset> _slideUp;
//
//   @override
//   void initState() {
//     super.initState();
//     _animController = AnimationController(
//       vsync: this,
//       duration: const Duration(milliseconds: 900),
//     );
//     _fadeIn = Tween<double>(begin: 0, end: 1).animate(
//       CurvedAnimation(parent: _animController, curve: Curves.easeIn),
//     );
//     _slideUp = Tween<Offset>(begin: const Offset(0, 0.15), end: Offset.zero).animate(
//       CurvedAnimation(parent: _animController, curve: Curves.easeOut),
//     );
//     _animController.forward();
//   }
//
//   @override
//   void dispose() {
//     _phoneController.dispose();
//     _animController.dispose();
//     super.dispose();
//   }
//
//   Future<void> _sendOtp() async {
//     String phone = _phoneController.text.trim(); // ✅ FIXED
//
//     if (phone.isEmpty || phone.length != 10) {
//       AppHelpers.showError("Enter valid phone number");
//       return;
//     }
//
//     try {
//       await FirebaseAuth.instance.verifyPhoneNumber(
//         phoneNumber: "+91$phone",
//
//         verificationCompleted: (PhoneAuthCredential credential) {},
//
//         verificationFailed: (FirebaseAuthException e) {
//           print("ERROR: $e");
//           AppHelpers.showError("OTP failed to send");
//         },
//
//         codeSent: (String verificationId, int? resendToken) {
//           Get.to(() => const OtpScreen(), arguments: {
//             'phone': phone,
//             'verificationId': verificationId,
//           });
//         },
//
//         codeAutoRetrievalTimeout: (String verificationId) {},
//       );
//     } catch (e) {
//       print("SEND OTP ERROR: $e");
//     }
//   }
//
//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(
//       body: Container(
//         decoration: const BoxDecoration(gradient: AppColors.primaryGradient),
//         child: SafeArea(
//           child: FadeTransition(
//             opacity: _fadeIn,
//             child: SlideTransition(
//               position: _slideUp,
//               child: Column(
//                 children: [
//                   const SizedBox(height: 60),
//                   // Logo and branding
//                   Container(
//                     width: 80,
//                     height: 80,
//                     decoration: BoxDecoration(
//                       color: AppColors.accent,
//                       borderRadius: BorderRadius.circular(20),
//                       boxShadow: [
//                         BoxShadow(
//                           color: AppColors.accent.withOpacity(0.3),
//                           blurRadius: 20,
//                           spreadRadius: 3,
//                         ),
//                       ],
//                     ),
//                     child: const Icon(Icons.shield_outlined, size: 44, color: Colors.white),
//                   ),
//                   const SizedBox(height: 20),
//                   const Text(
//                     'SecurIS Gatekeeper',
//                     style: TextStyle(
//                       fontSize: 28,
//                       fontWeight: FontWeight.w800,
//                       color: Colors.white,
//                       letterSpacing: 1,
//                     ),
//                   ),
//                   const SizedBox(height: 8),
//                   Text(
//                     'Login to manage your gate',
//                     style: TextStyle(
//                       fontSize: 14,
//                       color: Colors.white.withOpacity(0.7),
//                     ),
//                   ),
//                   const SizedBox(height: 48),
//                   // Login card
//                   Expanded(
//                     child: Container(
//                       width: double.infinity,
//                       decoration: const BoxDecoration(
//                         color: AppColors.background,
//                         borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
//                       ),
//                       child: SingleChildScrollView(
//                         padding: const EdgeInsets.all(24),
//                         child: Form(
//                           key: _formKey,
//                           child: Column(
//                             crossAxisAlignment: CrossAxisAlignment.start,
//                             children: [
//                               const SizedBox(height: 12),
//                               const Text(
//                                 'Phone Number',
//                                 style: TextStyle(
//                                   fontSize: 14,
//                                   fontWeight: FontWeight.w600,
//                                   color: AppColors.textPrimary,
//                                 ),
//                               ),
//                               const SizedBox(height: 10),
//                               TextFormField(
//                                 controller: _phoneController,
//                                 keyboardType: TextInputType.phone,
//                                 inputFormatters: [
//                                   FilteringTextInputFormatter.digitsOnly,
//                                   LengthLimitingTextInputFormatter(10),
//                                 ],
//                                 style: const TextStyle(
//                                   fontSize: 18,
//                                   fontWeight: FontWeight.w600,
//                                   color: AppColors.textPrimary,
//                                   letterSpacing: 1.5,
//                                 ),
//                                 decoration: InputDecoration(
//                                   prefixIcon: Container(
//                                     padding: const EdgeInsets.symmetric(horizontal: 14),
//                                     child: Row(
//                                       mainAxisSize: MainAxisSize.min,
//                                       children: [
//                                         const Text('🇮🇳', style: TextStyle(fontSize: 20)),
//                                         const SizedBox(width: 6),
//                                         const Text(
//                                           '+91',
//                                           style: TextStyle(
//                                             fontSize: 18,
//                                             fontWeight: FontWeight.w600,
//                                             color: AppColors.textPrimary,
//                                           ),
//                                         ),
//                                         const SizedBox(width: 10),
//                                         Container(
//                                           width: 1,
//                                           height: 24,
//                                           color: AppColors.divider,
//                                         ),
//                                       ],
//                                     ),
//                                   ),
//                                   hintText: 'Enter 10-digit number',
//                                   hintStyle: const TextStyle(
//                                     fontSize: 16,
//                                     color: AppColors.textHint,
//                                     fontWeight: FontWeight.normal,
//                                   ),
//                                   filled: true,
//                                   fillColor: AppColors.surface,
//                                   border: OutlineInputBorder(
//                                     borderRadius: BorderRadius.circular(14),
//                                     borderSide: const BorderSide(color: AppColors.divider),
//                                   ),
//                                   enabledBorder: OutlineInputBorder(
//                                     borderRadius: BorderRadius.circular(14),
//                                     borderSide: const BorderSide(color: AppColors.divider),
//                                   ),
//                                   focusedBorder: OutlineInputBorder(
//                                     borderRadius: BorderRadius.circular(14),
//                                     borderSide: const BorderSide(color: AppColors.accent, width: 1.5),
//                                   ),
//                                   contentPadding: const EdgeInsets.symmetric(vertical: 18),
//                                 ),
//                                 validator: (val) {
//                                   if (val == null || val.isEmpty) return 'Phone number is required';
//                                   if (val.length != 10) return 'Enter a valid 10-digit number';
//                                   return null;
//                                 },
//                               ),
//                               const SizedBox(height: 28),
//                               SizedBox(
//                                 width: double.infinity,
//                                 height: 54,
//                                 child: ElevatedButton(
//                                   onPressed: _isLoading ? null : _sendOtp,
//                                   style: ElevatedButton.styleFrom(
//                                     backgroundColor: AppColors.accent,
//                                     foregroundColor: Colors.white,
//                                     shape: RoundedRectangleBorder(
//                                       borderRadius: BorderRadius.circular(14),
//                                     ),
//                                     elevation: 0,
//                                   ),
//                                   child: _isLoading
//                                       ? const SizedBox(
//                                           width: 24,
//                                           height: 24,
//                                           child: CircularProgressIndicator(
//                                             strokeWidth: 2.5,
//                                             color: Colors.white,
//                                           ),
//                                         )
//                                       : const Text(
//                                           'Send OTP',
//                                           style: TextStyle(
//                                             fontSize: 16,
//                                             fontWeight: FontWeight.w700,
//                                           ),
//                                         ),
//                                 ),
//                               ),
//                               const SizedBox(height: 24),
//                               Center(
//                                 child: Text(
//                                   'Only authorized guards can login',
//                                   style: TextStyle(
//                                     fontSize: 12,
//                                     color: AppColors.textSecondary,
//                                   ),
//                                 ),
//                               ),
//                             ],
//                           ),
//                         ),
//                       ),
//                     ),
//                   ),
//                 ],
//               ),
//             ),
//           ),
//         ),
//       ),
//     );
//   }
// }
