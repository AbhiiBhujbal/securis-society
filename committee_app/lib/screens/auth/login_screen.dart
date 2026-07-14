import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import '../../api/api_client.dart';
import '../../controllers/auth_controller.dart';
import '../../utils/colors.dart';
import '../../utils/helpers.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen>
    with SingleTickerProviderStateMixin {
  final _phoneController = TextEditingController();

  final AuthController authController = Get.find<AuthController>();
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
    _slideUp = Tween<Offset>(begin: const Offset(0, 0.15), end: Offset.zero)
        .animate(CurvedAnimation(parent: _animController, curve: Curves.easeOut));
    _animController.forward();
  }

  @override
  void dispose() {
    _phoneController.dispose();
    _animController.dispose();
    super.dispose();
  }

  // Future<void> _sendOtp() async {
  //   if (!_formKey.currentState!.validate()) return;
  //   setState(() => _isLoading = true);
  //
  //   try {
  //     final response = await ApiClient.post('auth/send-otp', body: {
  //       'phone': '+91${_phoneController.text.trim()}',
  //       'role': 'committee',
  //     });
  //
  //     if (response['success'] == true) {
  //       AppHelpers.showSuccess('OTP sent successfully');
  //       Get.toNamed('/otp', arguments: {
  //         'phone': '+91${_phoneController.text.trim()}',
  //       });
  //     } else {
  //       AppHelpers.showError(response['message'] ?? 'Failed to send OTP');
  //     }
  //   } catch (e) {
  //     AppHelpers.showError('Something went wrong. Please try again.');
  //   } finally {
  //     setState(() => _isLoading = false);
  //   }
  // }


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
                    child: const Icon(
                      Icons.admin_panel_settings,
                      size: 44,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 20),
                  const Text(
                    'SecurIS Committee',
                    style: TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                      letterSpacing: 1,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Login to manage your society',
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
                        borderRadius:
                            BorderRadius.vertical(top: Radius.circular(32)),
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
                              // TextFormField(
                              //   controller: _phoneController,
                              //   keyboardType: TextInputType.phone,
                              //   inputFormatters: [
                              //     FilteringTextInputFormatter.digitsOnly,
                              //     LengthLimitingTextInputFormatter(10),
                              //   ],
                              //   style: const TextStyle(
                              //     fontSize: 18,
                              //     fontWeight: FontWeight.w600,
                              //     color: AppColors.textPrimary,
                              //     letterSpacing: 1.5,
                              //   ),
                              //   decoration: InputDecoration(
                              //     prefixIcon: Container(
                              //       padding: const EdgeInsets.symmetric(
                              //           horizontal: 14),
                              //       child: Row(
                              //         mainAxisSize: MainAxisSize.min,
                              //         children: [
                              //           const Text('\u{1F1EE}\u{1F1F3}',
                              //               style: TextStyle(fontSize: 20)),
                              //           const SizedBox(width: 6),
                              //           const Text(
                              //             '+91',
                              //             style: TextStyle(
                              //               fontSize: 18,
                              //               fontWeight: FontWeight.w600,
                              //               color: AppColors.textPrimary,
                              //             ),
                              //           ),
                              //           const SizedBox(width: 10),
                              //           Container(
                              //             width: 1,
                              //             height: 24,
                              //             color: AppColors.divider,
                              //           ),
                              //         ],
                              //       ),
                              //     ),
                              //     hintText: 'Enter 10-digit number',
                              //     hintStyle: const TextStyle(
                              //       fontSize: 16,
                              //       color: AppColors.textHint,
                              //       fontWeight: FontWeight.normal,
                              //     ),
                              //     filled: true,
                              //     fillColor: AppColors.surface,
                              //     border: OutlineInputBorder(
                              //       borderRadius: BorderRadius.circular(14),
                              //       borderSide:
                              //           const BorderSide(color: AppColors.divider),
                              //     ),
                              //     enabledBorder: OutlineInputBorder(
                              //       borderRadius: BorderRadius.circular(14),
                              //       borderSide:
                              //           const BorderSide(color: AppColors.divider),
                              //     ),
                              //     focusedBorder: OutlineInputBorder(
                              //       borderRadius: BorderRadius.circular(14),
                              //       borderSide: const BorderSide(
                              //           color: AppColors.accent, width: 1.5),
                              //     ),
                              //     contentPadding:
                              //         const EdgeInsets.symmetric(vertical: 18),
                              //   ),
                              //   validator: (val) {
                              //     if (val == null || val.isEmpty) {
                              //       return 'Phone number is required';
                              //     }
                              //     if (val.length != 10) {
                              //       return 'Enter a valid 10-digit number';
                              //     }
                              //     return null;
                              //   },
                              // ),
                              TextFormField(
                                controller: authController.emailController,
                                keyboardType: TextInputType.emailAddress,
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.textPrimary,
                                ),
                                decoration: InputDecoration(
                                  prefixIcon: const Icon(
                                    Icons.email_outlined,
                                    color: AppColors.textSecondary,
                                  ),
                                  hintText: 'Enter your email',
                                  hintStyle: const TextStyle(
                                    fontSize: 16,
                                    color: AppColors.textHint,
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
                                    borderSide: const BorderSide(
                                      color: AppColors.accent,
                                      width: 1.5,
                                    ),
                                  ),
                                  contentPadding: const EdgeInsets.symmetric(
                                    horizontal: 16,
                                    vertical: 18,
                                  ),
                                ),
                                validator: (value) {
                                  if (value == null || value.trim().isEmpty) {
                                    return 'Email is required';
                                  }
                                  if (!GetUtils.isEmail(value.trim())) {
                                    return 'Enter a valid email';
                                  }
                                  return null;
                                },
                              ),
                              const SizedBox(height: 20),

                              TextFormField(
                                controller: authController.passwordController,
                                obscureText: true,
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.textPrimary,
                                ),
                                decoration: InputDecoration(
                                  prefixIcon: const Icon(
                                    Icons.lock_outline,
                                    color: AppColors.textSecondary,
                                  ),
                                  hintText: 'Enter your password',
                                  hintStyle: const TextStyle(
                                    fontSize: 16,
                                    color: AppColors.textHint,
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
                                    borderSide: const BorderSide(
                                      color: AppColors.accent,
                                      width: 1.5,
                                    ),
                                  ),
                                  contentPadding: const EdgeInsets.symmetric(
                                    horizontal: 16,
                                    vertical: 18,
                                  ),
                                ),
                                validator: (value) {
                                  if (value == null || value.isEmpty) {
                                    return 'Password is required';
                                  }
                                  return null;
                                },
                              ),
                              const SizedBox(height: 28),
                              SizedBox(
                                width: double.infinity,
                                height: 54,
                                child: ElevatedButton(
                                  onPressed: () {
                                    debugPrint("LOGIN BUTTON PRESSED");
                                    authController.login();
                                  },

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
                                          'Login',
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
                                  'Only authorized committee members can login',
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
