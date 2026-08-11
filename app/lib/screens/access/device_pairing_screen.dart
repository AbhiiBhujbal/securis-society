import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:network_info_plus/network_info_plus.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tuya_flutter_ha_sdk/tuya_flutter_ha_sdk.dart';

import '../../controllers/tuya_device_controller.dart';
import '../../utils/colors.dart';

class DevicePairingScreen extends StatefulWidget {
  final int homeId;
  const DevicePairingScreen({super.key, required this.homeId});

  @override
  State<DevicePairingScreen> createState() => _DevicePairingScreenState();
}

class _DevicePairingScreenState extends State<DevicePairingScreen>
    with TickerProviderStateMixin {
  // ── State ──
  _PairingPhase _phase = _PairingPhase.scanning;
  Map<String, dynamic>? _discoveredDevice;
  // ── WiFi fields ──
  String _status = 'Searching for nearby devices\u2026';
  bool _pairing = false;
  StreamSubscription? _pairingEventSub;

  final _ssidController = TextEditingController();
  final _wifiPwdController = TextEditingController();
  bool _obscureWifiPwd = true;

  // ── Radar animation ──
  late AnimationController _radarController;
  late AnimationController _pulseController;
  late Animation<double> _pulseAnimation;

  // ── Saved WiFi prefs ──
  static const _prefSsid = 'pairing_wifi_ssid';
  static const _prefPwd = 'pairing_wifi_pwd';

  @override
  void initState() {
    super.initState();

    // Radar rotation: continuous 360 spin
    _radarController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 3),
    )..repeat();

    // Pulse animation for the rings
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2000),
    )..repeat();
    _pulseAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeOut),
    );

    _listenPairingEvents();
    // Load WiFi first, then start scanning (avoids concurrent platform calls)
    _initAndScan();
  }

  Future<void> _initAndScan() async {
    await _loadSavedWifi();
    // Small delay to ensure native SDK is fully ready after screen transition
    await Future.delayed(const Duration(milliseconds: 500));
    if (mounted) _startBleScan();
  }

  void _listenPairingEvents() {
    _pairingEventSub = TuyaFlutterHaSdk.pairingEvents.listen((event) {
      debugPrint('Pairing event: $event');
      final eventType = event['event']?.toString() ?? '';

      if (eventType == 'onPairingSuccess') {
        final devId = event['deviceId'] ?? event['devId'] ?? '';
        setState(() {
          _phase = _PairingPhase.success;
          _status = 'Paired successfully!';
          _pairing = false;
        });
        // Show bind dialog instead of immediately popping back
        Future.delayed(const Duration(milliseconds: 500), () {
          if (mounted) _showBindDialog(devId.toString());
        });
      } else if (eventType == 'onPairingError' ||
          eventType == 'onConfigError') {
        setState(() {
          _phase = _PairingPhase.error;
          _status = event['message']?.toString() ?? 'Pairing failed';
          _pairing = false;
        });
      } else if (eventType == 'onConfigSent') {
        setState(() => _status = 'Config sent, connecting to WiFi\u2026');
      }
    }, onError: (e) {
      debugPrint('Pairing event error: $e');
    });
  }

  Future<void> _loadSavedWifi() async {
    // Load current SSID from device
    try {
      final ssid = await TuyaFlutterHaSdk.getSSID();
      if (ssid is String && ssid.isNotEmpty) {
        _ssidController.text = _cleanSsid(ssid);
      }
    } catch (_) {}

    // Load saved password for this SSID
    try {
      final prefs = await SharedPreferences.getInstance();
      final savedSsid = prefs.getString(_prefSsid);
      final savedPwd = prefs.getString(_prefPwd);
      if (savedPwd != null && savedPwd.isNotEmpty) {
        _wifiPwdController.text = savedPwd;
      }
      // If SSID wasn't detected, use saved one
      if (_ssidController.text.isEmpty && savedSsid != null) {
        _ssidController.text = _cleanSsid(savedSsid);
      }
    } catch (_) {}
  }

// Strips wrapping quotes (Android often returns SSID as "Xrda3" with quotes included)
  String _cleanSsid(String raw) => raw.replaceAll('"', '').trim();

  Future<void> _saveWifiCredentials() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_prefSsid, _ssidController.text);
      await prefs.setString(_prefPwd, _wifiPwdController.text);
    } catch (_) {}
  }

  // ─────────────────────────────────────────────
  // Phase 1: BLE Scan (auto-starts)
  // ─────────────────────────────────────────────
  Future<void> _startBleScan() async {
    setState(() {
      _phase = _PairingPhase.scanning;
      _discoveredDevice = null;
      _status = 'Searching for nearby devices\u2026';
    });

    try {
      // The native discoverDeviceInfo() never completes if no device is found,
      // so we wrap it with a timeout to avoid hanging forever.
      final device = await TuyaFlutterHaSdk.discoverDeviceInfo()
          .timeout(const Duration(seconds: 60), onTimeout: () => null);
      debugPrint("BLE scan result -> $device");
      debugPrint("==================================");
      debugPrint("BLE SCAN RESULT");
      debugPrint(device.toString());
      debugPrint("==================================");

      if (device != null && mounted) {
        setState(() {
          _discoveredDevice = device;
          _phase = _PairingPhase.found;
          _status = 'Found: ${device['name'] ?? device['uuid'] ?? 'Device'}';
        });
      } else if (mounted) {
        setState(() {
          _phase = _PairingPhase.error;
          _status = 'No device found. Make sure it\'s in pairing mode.';
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _phase = _PairingPhase.error;
          _status =
          'Scan failed: ${e.toString().replaceAll('PlatformException', '').trim()}';
        });
      }
    }
  }


  Future<bool> _validateWifiBeforePairing() async {
    // Check Location permission
    final locStatus = await Permission.locationWhenInUse.status;

    if (!locStatus.isGranted) {
      final result = await Permission.locationWhenInUse.request();

      if (!result.isGranted) {
        _showError(
          'Location permission is required for WiFi pairing. Please enable it in Settings.',
        );
        return false;
      }
    }

    // Check phone is actually connected to WiFi
    final info = NetworkInfo();
    String? currentSsid;

    try {
      currentSsid = await info.getWifiName();
      currentSsid = currentSsid?.replaceAll('"', '');
    } catch (e) {
      debugPrint('getWifiName error: $e');
    }

    if (currentSsid == null || currentSsid.isEmpty) {
      _showError(
        'Phone is not connected to WiFi. Please connect and try again.',
      );
      return false;
    }

    final enteredSsid = _ssidController.text.trim();

    if (enteredSsid != currentSsid) {
      _showError(
        'Entered WiFi ("$enteredSsid") does not match your phone\'s '
            'current WiFi ("$currentSsid"). '
            'Please connect your phone to the same network as the device.',
      );
      return false;
    }

    return true;
  }

  void _showError(String message) {
    setState(() {
      _phase = _PairingPhase.error;
      _status = message;
      _pairing = false;
    });
  }

  // ─────────────────────────────────────────────
  // Phase 2: WiFi Credentials Popup
  // ─────────────────────────────────────────────
  void _showWifiDialog() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(
          24, 24, 24, MediaQuery.of(ctx).viewInsets.bottom + 24,
        ),
        child: StatefulBuilder(
          builder: (ctx, setSheetState) => Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Handle bar
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.outlineVariant,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  Icon(Icons.wifi, color: AppColors.primary),
                  const SizedBox(width: 10),
                  Text('Connect to WiFi',
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                      )),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                'Your device needs WiFi to complete setup.',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 20),
              TextField(
                controller: _ssidController,
                decoration: InputDecoration(
                  labelText: 'WiFi Network',
                  prefixIcon: const Icon(Icons.wifi),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  filled: true,
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _wifiPwdController,
                obscureText: _obscureWifiPwd,
                decoration: InputDecoration(
                  labelText: 'Password',
                  prefixIcon: const Icon(Icons.lock_outline),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  filled: true,
                  suffixIcon: IconButton(
                    icon: Icon(_obscureWifiPwd
                        ? Icons.visibility_off
                        : Icons.visibility),
                    onPressed: () {
                      setSheetState(
                              () => _obscureWifiPwd = !_obscureWifiPwd);
                      setState(() {}); // sync outer state
                    },
                  ),
                ),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                height: 52,
                child: FilledButton.icon(
                  onPressed: () {
                    if (_ssidController.text.isEmpty) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Enter WiFi SSID')),
                      );
                      return;
                    }
                    Navigator.pop(ctx);
                    _saveWifiCredentials();
                    _pairCombo();
                  },
                  icon: const Icon(Icons.link),
                  label: const Text('Connect & Pair'),
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Center(
                child: Text(
                  'Credentials are saved for next time',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ─────────────────────────────────────────────
  // Phase 3a: BLE-only pairing
  // ─────────────────────────────────────────────
  Future<void> _pairBle() async {
    if (_discoveredDevice == null) return;

    final uuid = _discoveredDevice!['uuid']?.toString() ?? '';
    final productId = _discoveredDevice!['productId']?.toString() ?? '';
    final deviceType = _discoveredDevice!['deviceType'] as int?;
    final address = _discoveredDevice!['address']?.toString();
    final flag = _discoveredDevice!['flag'] as int?;

    setState(() {
      _phase = _PairingPhase.pairing;
      _pairing = true;
      _status = 'Connecting\u2026';
    });

    try {
      await TuyaFlutterHaSdk.getToken(homeId: widget.homeId);
      setState(() => _status = 'Pairing via Bluetooth\u2026');

      final result = await TuyaFlutterHaSdk.pairBleDevice(
        uuid: uuid,
        productId: productId,
        homeId: widget.homeId,
        deviceType: deviceType,
        address: address,
        flag: flag,
        timeout: 120,
      );

      if (result != null && mounted) {
        final devId = result['devId'] ?? result['deviceId'] ?? '';
        final name = result['name'] ?? 'Device';
        setState(() {
          _phase = _PairingPhase.success;
          _pairing = false;
          _status = 'Paired! ($name)';
        });
        // Show bind dialog instead of immediately popping back
        Future.delayed(const Duration(milliseconds: 500), () {
          if (mounted) _showBindDialog(devId.toString());
        });
      } else {
        setState(() => _status = 'Waiting for device activation\u2026');
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _phase = _PairingPhase.error;
          _pairing = false;
          _status =
          'Pairing failed: ${e.toString().replaceAll('PlatformException', '').trim()}';
        });
      }
    }
  }

  // ─────────────────────────────────────────────
  // Phase 3b: Combo pairing (BLE -> WiFi)
  // ─────────────────────────────────────────────
  Future<void> _pairCombo() async {
    if (_discoveredDevice == null) return;

    final isValid = await _validateWifiBeforePairing();
    if (!isValid) return;

    final uuid = _discoveredDevice!['uuid']?.toString() ?? '';
    final productId = _discoveredDevice!['productId']?.toString() ?? '';
    final deviceType = _discoveredDevice!['deviceType'] as int?;
    final address = _discoveredDevice!['address']?.toString();
    final flag = _discoveredDevice!['flag'] as int?;

    setState(() {
      _phase = _PairingPhase.pairing;
      _pairing = true;
      _status = 'Getting token\u2026';
    });

    try {
      final token = await TuyaFlutterHaSdk.getToken(homeId: widget.homeId);
      debugPrint("==================================");
      debugPrint("PAIRING DATA");
      debugPrint("HomeId      : ${widget.homeId}");
      debugPrint("Token       : $token");
      debugPrint("UUID        : $uuid");
      debugPrint("ProductId   : $productId");
      debugPrint("DeviceType  : $deviceType");
      debugPrint("Address     : $address");
      debugPrint("Flag        : $flag");
      debugPrint("SSID        : ${_ssidController.text}");
      debugPrint("Password    : ${_wifiPwdController.text}");
      debugPrint("==================================");
      setState(() => _status = 'Connecting via BLE + WiFi\u2026');
      debugPrint("Calling startComboPairing...");
      final result = await TuyaFlutterHaSdk.startComboPairing(
        uuid: uuid,
        productId: productId,
        homeId: widget.homeId,
        ssid: _ssidController.text.trim(),   // trimmed
        password: _wifiPwdController.text,
        token: token,
        deviceType: deviceType,
        address: address,
        flag: flag,
        timeout: 120,
      );
      debugPrint("Pairing Result : $result");
      if (result != null && mounted) {
        final devId = result['devId'] ?? result['deviceId'] ?? '';
        final name = result['name'] ?? 'Device';
        setState(() {
          _phase = _PairingPhase.success;
          _pairing = false;
          _status = 'Paired! ($name)';
        });
        // Show bind dialog instead of immediately popping back
        Future.delayed(const Duration(milliseconds: 500), () {
          if (mounted) _showBindDialog(devId.toString());
        });
      } else {
        setState(() => _status = 'Config sent, waiting for activation\u2026');
      }
    } catch (e, stackTrace) {
      debugPrint("==================================");
      debugPrint("PAIRING ERROR");
      debugPrint(e.toString());
      debugPrint(stackTrace.toString());
      debugPrint("==================================");
      if (mounted) {
        setState(() {
          _phase = _PairingPhase.error;
          _pairing = false;
          _status =
          'Pairing failed: ${e.toString().replaceAll('PlatformException', '').trim()}';
        });
      }
    }
  }

  Future<void> _stopPairing() async {
    try {
      await TuyaFlutterHaSdk.stopConfigWiFi();
    } catch (_) {}
    setState(() {
      _pairing = false;
      _phase = _PairingPhase.scanning;
      _status = 'Pairing cancelled';
    });
  }

  // ─────────────────────────────────────────────
  // Post-pairing: Bind dialog
  // ─────────────────────────────────────────────
  Future<void> _showBindDialog(String devId) async {
    // Auto-generate SECURIS name from device ID
    final autoCode = devId.length >= 4 ? devId.substring(devId.length - 4).toUpperCase() : devId.toUpperCase();
    final autoName = 'SECURIS-$autoCode';
    final locationController = TextEditingController();
    bool isCommon = false;
    bool isSaving = false;

    final result = await showModalBottomSheet<bool>(
      context: context,
      isDismissible: false,
      enableDrag: false,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(
          24, 24, 24, MediaQuery.of(ctx).viewInsets.bottom + 24,
        ),
        child: StatefulBuilder(
          builder: (ctx, setSheetState) => Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Handle bar
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.outlineVariant,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  Icon(Icons.check_circle, color: AppColors.success),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Device Paired!',
                      style:
                      Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                'Your lock will be auto-linked to your flat.',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 16),
              // Auto-generated name display
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                decoration: BoxDecoration(
                  color: AppColors.accentLight,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.accentDark.withOpacity(0.2)),
                ),
                child: Row(
                  children: [
                    Icon(Icons.lock_outline, color: AppColors.accentDark, size: 20),
                    const SizedBox(width: 10),
                    Text(
                      autoName,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: AppColors.accentDark,
                        letterSpacing: 1.0,
                      ),
                    ),
                    const Spacer(),
                    Icon(Icons.auto_awesome, color: AppColors.accentDark.withOpacity(0.5), size: 16),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: locationController,
                decoration: InputDecoration(
                  labelText: 'Location (optional)',
                  hintText: 'e.g. Building A, Floor 2',
                  prefixIcon: const Icon(Icons.location_on_outlined),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  filled: true,
                ),
              ),
              const SizedBox(height: 16),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Common door'),
                subtitle: Text(
                  'Main gate, building entrance, etc.',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
                value: isCommon,
                activeColor: AppColors.primary,
                onChanged: (val) => setSheetState(() => isCommon = val),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                height: 52,
                child: FilledButton.icon(
                  onPressed: isSaving
                      ? null
                      : () async {
                    setSheetState(() => isSaving = true);
                    try {
                      final controller =
                      Get.find<TuyaDeviceController>();
                      await controller.bindDevice(
                        tuyaDeviceId: devId,
                        tuyaHomeId: widget.homeId,
                        isCommon: isCommon,
                        location: locationController.text,
                      );
                      if (ctx.mounted) Navigator.pop(ctx, true);
                    } catch (e) {
                      debugPrint('Bind error: $e');
                      if (ctx.mounted) {
                        setSheetState(() => isSaving = false);
                        ScaffoldMessenger.of(ctx).showSnackBar(
                          SnackBar(
                            content: Text(
                                'Failed to register device: $e'),
                          ),
                        );
                      }
                    }
                  },
                  icon: isSaving
                      ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                      : const Icon(Icons.save),
                  label: Text(isSaving ? 'Saving\u2026' : 'Save'),
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );

    // Pop the pairing screen returning the devId
    if (mounted) Navigator.pop(context, devId);
  }

  @override
  void dispose() {
    _radarController.dispose();
    _pulseController.dispose();
    _pairingEventSub?.cancel();
    _ssidController.dispose();
    _wifiPwdController.dispose();
    if (_pairing) TuyaFlutterHaSdk.stopConfigWiFi();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final isActive = _phase == _PairingPhase.scanning ||
        _phase == _PairingPhase.pairing;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Add Device'),
        actions: [
          if (_pairing)
            TextButton(
              onPressed: _stopPairing,
              child: const Text('Cancel'),
            ),
        ],
      ),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            const Spacer(flex: 1),

            // ── Radar Animation Area ──
            SizedBox(
              width: 260,
              height: 260,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  // Pulsing rings
                  if (isActive)
                    AnimatedBuilder(
                      animation: _pulseAnimation,
                      builder: (context, child) {
                        return CustomPaint(
                          size: const Size(260, 260),
                          painter: _RadarRingsPainter(
                            progress: _pulseAnimation.value,
                            color: AppColors.primary,
                          ),
                        );
                      },
                    ),

                  // Radar sweep line
                  if (_phase == _PairingPhase.scanning)
                    AnimatedBuilder(
                      animation: _radarController,
                      builder: (context, child) {
                        return Transform.rotate(
                          angle: _radarController.value * 2 * pi,
                          child: CustomPaint(
                            size: const Size(260, 260),
                            painter:
                            _RadarSweepPainter(color: AppColors.primary),
                          ),
                        );
                      },
                    ),

                  // Device blip on radar when found
                  if (_discoveredDevice != null &&
                      (_phase == _PairingPhase.found ||
                          _phase == _PairingPhase.pairing))
                    Positioned(
                      top: 45,
                      right: 65,
                      child: TweenAnimationBuilder<double>(
                        tween: Tween(begin: 0.0, end: 1.0),
                        duration: const Duration(milliseconds: 600),
                        curve: Curves.elasticOut,
                        builder: (context, value, child) => Transform.scale(
                          scale: value,
                          child: child,
                        ),
                        child: Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: AppColors.success,
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white, width: 2),
                            boxShadow: [
                              BoxShadow(
                                color: AppColors.success.withOpacity(0.4),
                                blurRadius: 10,
                                spreadRadius: 2,
                              ),
                            ],
                          ),
                          child: const Icon(Icons.lock_outline,
                              size: 18, color: Colors.white),
                        ),
                      ),
                    ),

                  // Center icon
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 400),
                    child: Container(
                      key: ValueKey(_phase),
                      width: 90,
                      height: 90,
                      decoration: BoxDecoration(
                        color: _centerColor(cs),
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: _centerColor(cs).withOpacity(0.3),
                            blurRadius: 20,
                            spreadRadius: 4,
                          ),
                        ],
                      ),
                      child: Icon(
                        _centerIcon,
                        size: 40,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 32),

            // ── Status text ──
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 40),
              child: Text(
                _status,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),

            const SizedBox(height: 8),

            // ── Subtitle / instructions ──
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 48),
              child: Text(
                _subtitle,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
            ),

            // ── Device info chip (when found) ──
            if (_discoveredDevice != null &&
                _phase != _PairingPhase.scanning) ...[
              const SizedBox(height: 20),
              Container(
                margin: const EdgeInsets.symmetric(horizontal: 40),
                padding:
                const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                decoration: BoxDecoration(
                  color: AppColors.primaryLight.withOpacity(0.5),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.bluetooth, size: 18, color: AppColors.primary),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        _discoveredDevice!['name']?.toString().isNotEmpty ==
                            true
                            ? _discoveredDevice!['name'].toString()
                            : _discoveredDevice!['uuid']?.toString() ??
                            'Device',
                        style: TextStyle(
                          color: AppColors.primaryDark,
                          fontWeight: FontWeight.w500,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
            ],

            const Spacer(flex: 1),

            // ── Bottom action buttons ──
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 40),
              child: Column(
                children: [
                  if (_phase == _PairingPhase.found &&
                      _discoveredDevice != null) ...[
                    SizedBox(
                      width: double.infinity,
                      height: 52,
                      child: FilledButton.icon(
                        onPressed: _showWifiDialog,
                        icon: const Icon(Icons.wifi),
                        label: const Text('Connect & Pair'),
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],
                  if (_phase == _PairingPhase.error) ...[
                    SizedBox(
                      width: double.infinity,
                      height: 52,
                      child: FilledButton.icon(
                        onPressed: _startBleScan,
                        icon: const Icon(Icons.refresh),
                        label: const Text('Scan Again'),
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],
                  if (_pairing)
                    SizedBox(
                      width: double.infinity,
                      height: 52,
                      child: OutlinedButton.icon(
                        onPressed: _stopPairing,
                        icon: const Icon(Icons.stop),
                        label: const Text('Stop'),
                        style: OutlinedButton.styleFrom(
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                      ),
                    ),
                  // Instructions at very bottom
                  const SizedBox(height: 16),
                  Text(
                    'Make sure your device is in pairing mode\n'
                        '(usually long-press reset for 5 seconds)',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Color _centerColor(ColorScheme cs) {
    switch (_phase) {
      case _PairingPhase.scanning:
        return AppColors.primary;
      case _PairingPhase.found:
        return AppColors.info;
      case _PairingPhase.pairing:
        return cs.tertiary;
      case _PairingPhase.success:
        return AppColors.success;
      case _PairingPhase.error:
        return AppColors.error;
    }
  }

  IconData get _centerIcon {
    switch (_phase) {
      case _PairingPhase.scanning:
        return Icons.bluetooth_searching;
      case _PairingPhase.found:
        return Icons.devices;
      case _PairingPhase.pairing:
        return Icons.sync;
      case _PairingPhase.success:
        return Icons.check;
      case _PairingPhase.error:
        return Icons.close;
    }
  }

  String get _subtitle {
    switch (_phase) {
      case _PairingPhase.scanning:
        return 'Keep your device nearby with Bluetooth enabled';
      case _PairingPhase.found:
        return 'Tap "Connect & Pair" to set up this device';
      case _PairingPhase.pairing:
        return 'This may take up to 2 minutes. Don\'t close the app.';
      case _PairingPhase.success:
        return 'Your device is ready to use!';
      case _PairingPhase.error:
        return 'Check that the device is in pairing mode and try again.';
    }
  }
}

// ── Pairing phases ──
enum _PairingPhase { scanning, found, pairing, success, error }

// ── Radar rings painter (concentric pulsing circles) ──
class _RadarRingsPainter extends CustomPainter {
  final double progress;
  final Color color;

  _RadarRingsPainter({required this.progress, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final maxRadius = size.width / 2;

    // Draw 3 expanding rings at different phases
    for (int i = 0; i < 3; i++) {
      final ringProgress = (progress + i * 0.33) % 1.0;
      final radius = maxRadius * ringProgress;
      final opacity = (1.0 - ringProgress) * 0.3;

      if (opacity > 0) {
        final paint = Paint()
          ..color = color.withOpacity(opacity)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.0;
        canvas.drawCircle(center, radius, paint);
      }
    }

    // Static grid circles
    for (int i = 1; i <= 3; i++) {
      final paint = Paint()
        ..color = color.withOpacity(0.08)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0;
      canvas.drawCircle(center, maxRadius * i / 3, paint);
    }

    // Cross lines
    final linePaint = Paint()
      ..color = color.withOpacity(0.06)
      ..strokeWidth = 1.0;
    canvas.drawLine(Offset(0, size.height / 2),
        Offset(size.width, size.height / 2), linePaint);
    canvas.drawLine(Offset(size.width / 2, 0),
        Offset(size.width / 2, size.height), linePaint);
  }

  @override
  bool shouldRepaint(covariant _RadarRingsPainter old) =>
      old.progress != progress;
}

// ── Radar sweep painter (rotating gradient line) ──
class _RadarSweepPainter extends CustomPainter {
  final Color color;

  _RadarSweepPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2;

    // Draw a gradient sweep from center going up
    final sweepPaint = Paint()
      ..shader = SweepGradient(
        startAngle: -0.15,
        endAngle: 0.0,
        colors: [
          color.withOpacity(0.0),
          color.withOpacity(0.15),
        ],
        transform: const GradientRotation(-pi / 2),
      ).createShader(Rect.fromCircle(center: center, radius: radius));

    canvas.drawCircle(center, radius, sweepPaint);

    // Draw the leading line
    final linePaint = Paint()
      ..color = color.withOpacity(0.6)
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(center, Offset(center.dx, center.dy - radius), linePaint);
  }

  @override
  bool shouldRepaint(covariant _RadarSweepPainter old) => false;
}


