import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:razorpay_flutter/razorpay_flutter.dart';
import '../api/api_client.dart';
import '../utils/constants.dart';
import '../utils/helpers.dart';

class PaymentController extends GetxController {
  final RxBool isLoading = false.obs;
  final Rx<Map<String, dynamic>?> lastPaymentResult = Rx(null);

  Razorpay? _razorpay;

  @override
  void onInit() {
    super.onInit();
    if (AppConstants.enableRazorpay) {
      _razorpay = Razorpay();
      _razorpay!.on(Razorpay.EVENT_PAYMENT_SUCCESS, _onPaymentSuccess);
      _razorpay!.on(Razorpay.EVENT_PAYMENT_ERROR, _onPaymentError);
      _razorpay!.on(Razorpay.EVENT_EXTERNAL_WALLET, _onExternalWallet);
    }
  }

  @override
  void onClose() {
    _razorpay?.clear();
    super.onClose();
  }

  /// Record a manual/cash/UPI payment when Razorpay is disabled
  Future<void> recordCashPayment(int billId, double amount, String mode, {String? transactionId, String? notes}) async {
    isLoading.value = true;

    final body = <String, dynamic>{
      'amount': amount,
      'payment_mode': mode,
    };
    if (transactionId != null && transactionId.isNotEmpty) body['transaction_id'] = transactionId;
    if (notes != null && notes.isNotEmpty) body['notes'] = notes;

    final response = await ApiClient.post('maintenance/pay/$billId', body: body);

    isLoading.value = false;

    if (response['success'] == true) {
      lastPaymentResult.value = response['data'];
      AppHelpers.showSuccess('Payment recorded successfully!');

      final paymentId = response['data']?['payment_id'];
      if (paymentId != null) {
        Get.offNamed('/bills/receipt', arguments: paymentId is int ? paymentId : int.tryParse(paymentId.toString()) ?? 0);
      } else {
        Get.back(result: true);
      }
    } else {
      AppHelpers.showError(response['message'] ?? 'Failed to record payment');
    }
  }

  Future<void> initiatePayment(int billId) async {
    if (!AppConstants.enableRazorpay) {
      AppHelpers.showInfo('Online payments coming soon. Please pay via cash/UPI.');
      return;
    }
    isLoading.value = true;

    final response = await ApiClient.post('payment/create-order', body: {
      'bill_id': billId,
    });

    isLoading.value = false;

    if (response['success'] != true) {
      AppHelpers.showError(response['message'] ?? 'Failed to create payment order');
      return;
    }

    final data = response['data'] ?? {};
    final orderId = data['order_id'];
    final keyId = data['key_id'];
    final amount = data['amount']; // In paise

    if (orderId == null || keyId == null) {
      AppHelpers.showError('Invalid payment order response');
      return;
    }

    // Open Razorpay checkout
    final options = {
      'key': keyId,
      'amount': amount,
      'order_id': orderId,
      'name': ApiClient.societyName ?? 'Securis',
      'description': 'Maintenance Bill Payment',
      'prefill': {
        'contact': '',
        'email': '',
      },
      'theme': {
        'color': '#1A73E8',
      },
    };

    try {
      _razorpay?.open(options);
    } catch (e) {
      AppHelpers.showError('Failed to open payment gateway');
    }
  }

  void _onPaymentSuccess(PaymentSuccessResponse response) async {
    isLoading.value = true;

    final verifyResponse = await ApiClient.post('payment/verify', body: {
      'razorpay_order_id': response.orderId ?? '',
      'razorpay_payment_id': response.paymentId ?? '',
      'razorpay_signature': response.signature ?? '',
    });

    isLoading.value = false;

    if (verifyResponse['success'] == true) {
      lastPaymentResult.value = verifyResponse['data'];
      AppHelpers.showSuccess('Payment successful!');

      // Navigate to receipt if available
      final paymentId = verifyResponse['data']?['payment_id'];
      if (paymentId != null) {
        Get.offNamed('/bills/receipt', arguments: paymentId);
      } else {
        Get.back(result: true); // Return to bill detail with refresh signal
      }
    } else {
      AppHelpers.showError(verifyResponse['message'] ?? 'Payment verification failed');
    }
  }

  void _onPaymentError(PaymentFailureResponse response) {
    debugPrint('Razorpay error: ${response.code} - ${response.message}');
    AppHelpers.showError('Payment failed. Please try again.');
  }

  void _onExternalWallet(ExternalWalletResponse response) {
    AppHelpers.showInfo('External wallet selected: ${response.walletName}');
  }
}
