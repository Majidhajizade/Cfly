import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

void main() {
  runApp(const FaithControlApp());
}

class FaithControlApp extends StatelessWidget {
  const FaithControlApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'FaithControl',
      theme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.light,
        scaffoldBackgroundColor: const Color(0xFFF7F8FA),
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF2563EB),
          brightness: Brightness.light,
        ),
      ),
      home: const FaithHome(),
    );
  }
}

// ============================================================
// USB
// ============================================================

class NativeUsb {
  static const MethodChannel channel =
      MethodChannel('faithcontrol/usb');

  static Future<List<Map<String, dynamic>>> devices() async {
    try {
      final result =
          await channel.invokeMethod('getUsbDevices');

      if (result == null) return [];

      final data =
          jsonDecode(result.toString());

      if (data is! List) return [];

      return data
          .map<Map<String, dynamic>>(
            (e) => Map<String, dynamic>.from(e),
          )
          .toList();
    } catch (_) {
      return [];
    }
  }

  static Future<bool> requestPermission(
    int index,
  ) async {
    try {
      final result =
          await channel.invokeMethod(
        'requestUsbPermission',
        {'index': index},
      );

      return result == true;
    } catch (_) {
      return false;
    }
  }

  static Future<bool> requestAccessoryPermission() async {
    try {
      final result =
          await channel.invokeMethod(
        'requestUsbAccessoryPermission',
      );

      return result == true;
    } catch (_) {
      return false;
    }
  }

  static Future<Map<String, dynamic>> details() async {
    try {
      final result =
          await channel.invokeMethod(
        'getUsbDetails',
      );

      if (result == null) return {};

      return Map<String, dynamic>.from(
        jsonDecode(result.toString()),
      );
    } catch (_) {
      return {};
    }
  }

  static Future<void> startLogging() async {
    try {
      await channel.invokeMethod(
        'startRawLogging',
      );
    } catch (_) {}
  }

  static Future<void> stopLogging() async {
    try {
      await channel.invokeMethod(
        'stopRawLogging',
      );
    } catch (_) {}
  }

  static Future<List<String>> rawLog() async {
    try {
      final result =
          await channel.invokeMethod(
        'getRawLog',
      );

      if (result == null) return [];

      final data =
          jsonDecode(result.toString());

      if (data is! List) return [];

      return data
          .map((e) => e.toString())
          .toList();
    } catch (_) {
      return [];
    }
  }

  static Future<void> clearLog() async {
    try {
      await channel.invokeMethod(
        'clearRawLog',
      );
    } catch (_) {}
  }

  static Future<bool> startAccessoryRx() async {
    try {
      final result =
          await channel.invokeMethod('startAccessoryRx');
      return result == true;
    } catch (_) {
      return false;
    }
  }

  static Future<void> stopAccessoryRx() async {
    try {
      await channel.invokeMethod('stopAccessoryRx');
    } catch (_) {}
  }

  static Future<Map<String, dynamic>> accessoryRxDetails() async {
    try {
      final result =
          await channel.invokeMethod('accessoryRxDetails');

      if (result == null) return {};

      return Map<String, dynamic>.from(result);
    } catch (_) {
      return {};
    }
  }
}

// ============================================================
// HOME
// ============================================================

class FaithHome extends StatefulWidget {
  const FaithHome({super.key});

  @override
  State<FaithHome> createState() => _FaithHomeState();
}

class _FaithHomeState extends State<FaithHome> {
  int index = 0;
  bool scanning = false;
  List<Map<String, dynamic>> usbDevices = [];

  @override
  void initState() {
    super.initState();
    scanUsb();
  }

  Future<void> scanUsb() async {
    if (scanning) return;

    setState(() => scanning = true);

    try {
      final devices = await NativeUsb.devices();

      if (!mounted) return;

      setState(() {
        usbDevices = devices;
      });

      // Request Android USB permission for the first detected
      // device that does not already have permission.
      for (var i = 0; i < devices.length; i++) {
        final device = devices[i];
        final permission = device['permission'] == true;

        if (!permission) {
          await NativeUsb.requestPermission(i);
          break;
        }
      }

      // C-FLY2 uses an Android USB accessory named DataProxy.
      // Request accessory permission without sending any data.
      await NativeUsb.requestAccessoryPermission();

      // Refresh the device list after the permission dialog.
      final refreshed = await NativeUsb.devices();

      if (!mounted) return;

      setState(() {
        usbDevices = refreshed;
      });
    } catch (_) {
      if (!mounted) return;

      setState(() {
        usbDevices = [];
      });
    } finally {
      if (!mounted) return;

      setState(() {
        scanning = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      DashboardPage(
        usbConnected: usbDevices.isNotEmpty,
        onScan: scanUsb,
      ),
      PreFlightPage(
        usbConnected: usbDevices.isNotEmpty,
        scanning: scanning,
        onScan: scanUsb,
      ),
      const SettingsPage(),
    ];

    return Scaffold(
      body: SafeArea(
        child: IndexedStack(
          index: index,
          children: pages,
        ),
      ),
      bottomNavigationBar: Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 14),
        child: Container(
          height: 64,
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(34),
            border: Border.all(
              color: const Color(0xFFE5E7EB),
            ),
            boxShadow: const [
              BoxShadow(
                color: Color(0x14000000),
                blurRadius: 18,
                offset: Offset(0, 6),
              ),
            ],
          ),
          child: Row(
            children: [
              Expanded(
                child: _NavCapsuleItem(
                  icon: Icons.home_rounded,
                  label: 'Home',
                  selected: index == 0,
                  onTap: () => setState(() => index = 0),
                ),
              ),
              Expanded(
                child: _NavCapsuleItem(
                  icon: Icons.check_circle_outline_rounded,
                  label: 'Pre-Flight',
                  selected: index == 1,
                  onTap: () => setState(() => index = 1),
                ),
              ),
              Expanded(
                child: _NavCapsuleItem(
                  icon: Icons.settings_outlined,
                  label: 'Settings',
                  selected: index == 2,
                  onTap: () => setState(() => index = 2),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ============================================================
// COMMON
// ============================================================

class Page extends StatelessWidget {
  final String title;
  final String subtitle;
  final Widget child;

  const Page({
    super.key,
    required this.title,
    required this.subtitle,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 25,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF111827),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12,
                        color: Color(0xFF64748B),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              const Logo(),
            ],
          ),
          const SizedBox(height: 22),
          child,
        ],
      ),
    );
  }
}

class Logo extends StatelessWidget {
  const Logo({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 38,
      height: 38,
      decoration: BoxDecoration(
        color: const Color(0xFF111827),
        borderRadius: BorderRadius.circular(12),
      ),
      child: const Icon(
        Icons.flight,
        color: Colors.white,
        size: 19,
      ),
    );
  }
}

class CardBox extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry? padding;

  const CardBox({
    super.key,
    required this.child,
    this.padding,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: padding ?? const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: const Color(0xFFE5E7EB),
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x08000000),
            blurRadius: 16,
            offset: Offset(0, 5),
          ),
        ],
      ),
      child: child,
    );
  }
}

class StateBadge extends StatelessWidget {
  final String text;
  final Color color;

  const StateBadge({
    super.key,
    required this.text,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 10,
        vertical: 6,
      ),
      decoration: BoxDecoration(
        color: color.withOpacity(.09),
        borderRadius: BorderRadius.circular(30),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 7,
            height: 7,
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 7),
          Text(
            text,
            style: TextStyle(
              color: color,
              fontSize: 10,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class Metric extends StatelessWidget {
  final IconData icon;
  final String title;
  final String value;
  final String unit;

  const Metric({
    super.key,
    required this.icon,
    required this.title,
    required this.value,
    required this.unit,
  });

  @override
  Widget build(BuildContext context) {
    return CardBox(
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: const Color(0xFFF1F5F9),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              icon,
              size: 19,
              color: const Color(0xFF334155),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11,
                    color: Color(0xFF64748B),
                  ),
                ),
                const SizedBox(height: 3),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      value,
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF111827),
                      ),
                    ),
                    if (unit.isNotEmpty) ...[
                      const SizedBox(width: 3),
                      Padding(
                        padding: const EdgeInsets.only(bottom: 2),
                        child: Text(
                          unit,
                          style: const TextStyle(
                            fontSize: 10,
                            color: Color(0xFF64748B),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================
// DASHBOARD
// ============================================================

class DashboardPage extends StatelessWidget {
  final bool usbConnected;
  final VoidCallback onScan;

  const DashboardPage({
    super.key,
    required this.usbConnected,
    required this.onScan,
  });

  @override
  Widget build(BuildContext context) {
    return Page(
      title: 'Dashboard',
      subtitle: 'Faith 2 Pro system overview',
      child: Column(
        children: [
          CardBox(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                Container(
                  height: 215,
                  width: double.infinity,
                  decoration: const BoxDecoration(
                    color: Color(0xFFF1F5F9),
                    borderRadius: BorderRadius.all(
                      Radius.circular(18),
                    ),
                  ),
                  child: const Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.videocam_outlined,
                        size: 40,
                        color: Color(0xFF94A3B8),
                      ),
                      SizedBox(height: 10),
                      Text(
                        'LIVE VIEW',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF475569),
                          letterSpacing: 1,
                        ),
                      ),
                      SizedBox(height: 5),
                      Text(
                        'Waiting for camera stream',
                        style: TextStyle(
                          fontSize: 11,
                          color: Color(0xFF94A3B8),
                        ),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(14),
                  child: Row(
                    children: [
                      Expanded(
                        child: StateBadge(
                          text: usbConnected
                              ? 'USB Connected'
                              : 'USB Not Connected',
                          color: usbConnected
                              ? const Color(0xFF16A34A)
                              : const Color(0xFFF59E0B),
                        ),
                      ),
                      const SizedBox(width: 8),
                      IconButton(
                        onPressed: onScan,
                        tooltip: 'Scan USB',
                        icon: const Icon(Icons.refresh),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // One column on mobile.
          const Metric(
            icon: Icons.battery_5_bar,
            title: 'Aircraft Battery',
            value: '—',
            unit: '%',
          ),
          const SizedBox(height: 10),
          const Metric(
            icon: Icons.gps_fixed,
            title: 'GPS',
            value: '—',
            unit: 'satellites',
          ),
          const SizedBox(height: 10),
          const Metric(
            icon: Icons.height,
            title: 'Altitude',
            value: '—',
            unit: 'm',
          ),
          const SizedBox(height: 10),
          const Metric(
            icon: Icons.social_distance,
            title: 'Distance',
            value: '—',
            unit: 'm',
          ),

          const SizedBox(height: 14),

          const CardBox(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CardTitle(
                  icon: Icons.threed_rotation,
                  title: 'Gimbal',
                ),
                SizedBox(height: 15),
                StateBadge(
                  text: 'Not Available',
                  color: Color(0xFF64748B),
                ),
                SizedBox(height: 15),
                Info('Roll', '—'),
                Info('Pitch', '—'),
                Info('Yaw', '—'),
              ],
            ),
          ),

          const SizedBox(height: 14),

          const CardBox(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CardTitle(
                  icon: Icons.health_and_safety_outlined,
                  title: 'System Health',
                ),
                SizedBox(height: 15),
                StateBadge(
                  text: 'Waiting for aircraft',
                  color: Color(0xFF64748B),
                ),
                SizedBox(height: 14),
                Text(
                  'Health data will appear when aircraft telemetry becomes available.',
                  style: TextStyle(
                    fontSize: 11,
                    color: Color(0xFF64748B),
                    height: 1.5,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================
// FLIGHT
// ============================================================

class FlightPage extends StatelessWidget {
  const FlightPage({super.key});

  @override
  Widget build(BuildContext context) {
    return const Page(
      title: 'Flight',
      subtitle: 'Telemetry and flight control',
      child: Column(
        children: [
          CardBox(
            child: Column(
              children: [
                StateBadge(
                  text: 'Flight Controls Locked',
                  color: Color(0xFFF59E0B),
                ),
                SizedBox(height: 15),
                Text(
                  'Aircraft connection required',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF111827),
                  ),
                ),
                SizedBox(height: 6),
                Text(
                  'Flight commands remain disabled until the aircraft protocol is verified.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 11,
                    color: Color(0xFF64748B),
                    height: 1.5,
                  ),
                ),
              ],
            ),
          ),
          SizedBox(height: 14),
          Metric(
            icon: Icons.height,
            title: 'Altitude',
            value: '—',
            unit: 'm',
          ),
          SizedBox(height: 10),
          Metric(
            icon: Icons.speed,
            title: 'Speed',
            value: '—',
            unit: 'm/s',
          ),
          SizedBox(height: 10),
          Metric(
            icon: Icons.social_distance,
            title: 'Distance',
            value: '—',
            unit: 'm',
          ),
          SizedBox(height: 10),
          Metric(
            icon: Icons.home_outlined,
            title: 'Home Point',
            value: '—',
            unit: '',
          ),
        ],
      ),
    );
  }
}

// ============================================================
// CAMERA
// ============================================================

class CameraPage extends StatelessWidget {
  const CameraPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Page(
      title: 'Camera',
      subtitle: 'Live view and recording',
      child: Column(
        children: [
          CardBox(
            padding: EdgeInsets.zero,
            child: Container(
              height: 230,
              decoration: const BoxDecoration(
                color: Color(0xFFF1F5F9),
                borderRadius: BorderRadius.all(
                  Radius.circular(18),
                ),
              ),
              child: const Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.camera_outlined,
                    size: 42,
                    color: Color(0xFF94A3B8),
                  ),
                  SizedBox(height: 10),
                  Text(
                    'LIVE VIEW',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF475569),
                    ),
                  ),
                  SizedBox(height: 5),
                  Text(
                    'Camera stream not connected',
                    style: TextStyle(
                      fontSize: 11,
                      color: Color(0xFF94A3B8),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          const CardBox(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CardTitle(
                  icon: Icons.threed_rotation,
                  title: 'Gimbal',
                ),
                SizedBox(height: 15),
                Info('Roll', '—'),
                Info('Pitch', '—'),
                Info('Yaw', '—'),
                SizedBox(height: 8),
                StateBadge(
                  text: 'Calibration Unavailable',
                  color: Color(0xFF64748B),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          const CardBox(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CardTitle(
                  icon: Icons.mic_none,
                  title: 'Phone Audio',
                ),
                SizedBox(height: 15),
                StateBadge(
                  text: 'Not Recording',
                  color: Color(0xFF64748B),
                ),
                SizedBox(height: 12),
                Text(
                  'Phone microphone recording will be available in the recording module.',
                  style: TextStyle(
                    fontSize: 11,
                    color: Color(0xFF64748B),
                    height: 1.5,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================
// DIAGNOSTICS
// ============================================================




class DiagnosticsPage extends StatefulWidget {
  final List<Map<String, dynamic>> usbDevices;
  final bool scanning;
  final VoidCallback? onScan;

  const DiagnosticsPage({
    super.key,
    this.usbDevices = const [],
    this.scanning = false,
    this.onScan,
  });

  @override
  State<DiagnosticsPage> createState() =>
      _DiagnosticsPageState();
}


class _DiagnosticsPageState
    extends State<DiagnosticsPage> {

  Map<String, dynamic> _usbDetails = const {};
  Map<String, dynamic> _accessoryRx = const {};
  bool _loading = true;
  bool _rxStarting = false;

  @override
  void initState() {
    super.initState();
    _loadDiagnostics();
  }

  Future<void> _loadDiagnostics() async {
    try {
      final details = await NativeUsb.details();
      final rx = await NativeUsb.accessoryRxDetails();

      if (!mounted) return;

      setState(() {
        _usbDetails = details;
        _accessoryRx = rx;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;

      setState(() {
        _usbDetails = const {};
        _loading = false;
      });
    }
  }

  String _value(String key) {
    final value = _usbDetails[key];

    if (value == null ||
        value.toString().isEmpty) {
      return 'Not available';
    }

    return value.toString();
  }

  bool get _hasUsb {
    return widget.usbDevices.isNotEmpty ||
        _usbDetails.isNotEmpty;
  }

  Future<void> _startAccessoryRx() async {
    if (_rxStarting) return;

    setState(() {
      _rxStarting = true;
    });

    await NativeUsb.startAccessoryRx();
    await Future<void>.delayed(
      const Duration(milliseconds: 250),
    );
    await _loadDiagnostics();

    if (!mounted) return;

    setState(() {
      _rxStarting = false;
    });
  }

  Future<void> _stopAccessoryRx() async {
    await NativeUsb.stopAccessoryRx();
    await _loadDiagnostics();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7F8FA),

      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        surfaceTintColor: Colors.white,

        title: const Text(
          'Diagnostics',
          style: TextStyle(
            color: Color(0xFF111827),
            fontSize: 20,
            fontWeight: FontWeight.w700,
          ),
        ),

        actions: [
          IconButton(
            tooltip: 'Refresh',
            onPressed: _loadDiagnostics,
            icon: const Icon(
              Icons.refresh_rounded,
              color: Color(0xFF374151),
            ),
          ),
        ],
      ),

      body: _loading
          ? const Center(
              child: CircularProgressIndicator(),
            )
          : ListView(
              padding: const EdgeInsets.fromLTRB(
                16,
                18,
                16,
                30,
              ),
              children: [

                _DiagnosticConnectionCard(
                  connected: _hasUsb,
                ),

                const SizedBox(height: 14),

                _DiagnosticSection(
                  title: 'USB Connection',
                  icon: Icons.usb_rounded,
                  items: [
                    _DiagnosticRow(
                      label: 'Device',
                      value: _value(
                        'deviceName',
                      ),
                    ),
                    _DiagnosticRow(
                      label: 'Manufacturer',
                      value: _value(
                        'manufacturerName',
                      ),
                    ),
                    _DiagnosticRow(
                      label: 'Product',
                      value: _value(
                        'productName',
                      ),
                    ),
                    _DiagnosticRow(
                      label: 'Vendor ID',
                      value: _value(
                        'vendorId',
                      ),
                    ),
                    _DiagnosticRow(
                      label: 'Product ID',
                      value: _value(
                        'productId',
                      ),
                    ),
                    _DiagnosticRow(
                      label: 'Permission',
                      value: _value(
                        'hasPermission',
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 14),

                _AccessoryRxCard(
                  details: _accessoryRx,
                  starting: _rxStarting,
                  onStart: _startAccessoryRx,
                  onStop: _stopAccessoryRx,
                  onRefresh: _loadDiagnostics,
                ),

                const SizedBox(height: 14),

                _DiagnosticSection(
                  title: 'System Checks',
                  icon: Icons.memory_rounded,
                  items: [
                    _DiagnosticStatusRow(
                      label: 'USB Service',
                      status: _hasUsb
                          ? 'Detected'
                          : 'Not available',
                      active: _hasUsb,
                    ),
                    _DiagnosticStatusRow(
                      label: 'USB Permission',
                      status:
                          _value('hasPermission'),
                      active:
                          _value('hasPermission')
                              .toLowerCase() ==
                          'true',
                    ),
                    _DiagnosticStatusRow(
                      label: 'Telemetry',
                      status:
                          'Waiting for telemetry',
                      active: false,
                    ),
                    _DiagnosticStatusRow(
                      label: 'Aircraft',
                      status:
                          'Not detected',
                      active: false,
                    ),
                  ],
                ),

                const SizedBox(height: 14),

                _DiagnosticSection(
                  title: 'Flight Systems',
                  icon: Icons.flight_takeoff_rounded,
                  items: [
                    _DiagnosticStatusRow(
                      label: 'GPS',
                      status: 'Not available',
                      active: false,
                    ),
                    _DiagnosticStatusRow(
                      label: 'Compass',
                      status: 'Not available',
                      active: false,
                    ),
                    _DiagnosticStatusRow(
                      label: 'IMU',
                      status: 'Not available',
                      active: false,
                    ),
                    _DiagnosticStatusRow(
                      label: 'Gimbal',
                      status: 'Not available',
                      active: false,
                    ),
                    _DiagnosticStatusRow(
                      label: 'Camera',
                      status: 'Not available',
                      active: false,
                    ),
                  ],
                ),

                const SizedBox(height: 14),

                _DiagnosticSection(
                  title: 'Safety',
                  icon: Icons.shield_outlined,
                  items: [
                    _DiagnosticStatusRow(
                      label: 'Flight Commands',
                      status: 'Disabled',
                      active: false,
                    ),
                    _DiagnosticStatusRow(
                      label: 'Protocol Mode',
                      status: 'Receive-only',
                      active: true,
                    ),
                    _DiagnosticStatusRow(
                      label: 'Raw RX Logging',
                      status: 'Available',
                      active: true,
                    ),
                  ],
                ),

                const SizedBox(height: 20),

                if (widget.onScan != null)
                  SizedBox(
                    height: 48,
                    child: OutlinedButton.icon(
                      onPressed: widget.scanning
                          ? null
                          : widget.onScan,
                      icon: widget.scanning
                          ? const SizedBox(
                              width: 17,
                              height: 17,
                              child:
                                  CircularProgressIndicator(
                                strokeWidth: 2,
                              ),
                            )
                          : const Icon(
                              Icons.search_rounded,
                            ),
                      label: Text(
                        widget.scanning
                            ? 'Scanning...'
                            : 'Scan Connection',
                      ),
                    ),
                  ),
              ],
            ),
    );
  }
}



class _AccessoryRxCard extends StatelessWidget {
  final Map<String, dynamic> details;
  final bool starting;
  final VoidCallback onStart;
  final VoidCallback onStop;
  final VoidCallback onRefresh;

  const _AccessoryRxCard({
    required this.details,
    required this.starting,
    required this.onStart,
    required this.onStop,
    required this.onRefresh,
  });

  String _text(String key) {
    final value = details[key];
    if (value == null || value.toString().isEmpty) {
      return 'Not available';
    }
    return value.toString();
  }

  bool _bool(String key) => details[key] == true;

  @override
  Widget build(BuildContext context) {
    final detected = _bool('detected');
    final permission = _bool('permission');
    final connected = _bool('connected');

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: const Color(0xFFE5E7EB),
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x08000000),
            blurRadius: 12,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.usb_rounded,
                color: Color(0xFF374151),
              ),
              const SizedBox(width: 10),
              const Expanded(
                child: Text(
                  'USB Accessory RX',
                  style: TextStyle(
                    color: Color(0xFF111827),
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Container(
                width: 9,
                height: 9,
                decoration: BoxDecoration(
                  color: connected
                      ? const Color(0xFF22C55E)
                      : detected
                          ? const Color(0xFFF59E0B)
                          : const Color(0xFFD1D5DB),
                  shape: BoxShape.circle,
                ),
              ),
            ],
          ),

          const SizedBox(height: 14),

          _DiagnosticRow(
            label: 'Accessory',
            value: detected ? 'Detected' : 'Not detected',
          ),
          _DiagnosticRow(
            label: 'Permission',
            value: permission ? 'Granted' : 'Not granted',
          ),
          _DiagnosticRow(
            label: 'RX Connection',
            value: connected ? 'Open' : 'Closed',
          ),
          _DiagnosticRow(
            label: 'Manufacturer',
            value: _text('manufacturer'),
          ),
          _DiagnosticRow(
            label: 'Model',
            value: _text('model'),
          ),
          _DiagnosticRow(
            label: 'Version',
            value: _text('version'),
          ),
          _DiagnosticRow(
            label: 'RX Packets',
            value: _text('rxPackets'),
          ),
          _DiagnosticRow(
            label: 'RX Bytes',
            value: _text('rxBytes'),
          ),

          const SizedBox(height: 12),

          Text(
            'Last HEX',
            style: const TextStyle(
              color: Color(0xFF6B7280),
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 5),
          SelectableText(
            _text('lastHex'),
            style: const TextStyle(
              color: Color(0xFF111827),
              fontSize: 11,
              fontFamily: 'monospace',
              height: 1.35,
            ),
          ),

          const SizedBox(height: 10),

          Text(
            'Last ASCII',
            style: const TextStyle(
              color: Color(0xFF6B7280),
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 5),
          SelectableText(
            _text('lastAscii'),
            style: const TextStyle(
              color: Color(0xFF111827),
              fontSize: 11,
              fontFamily: 'monospace',
              height: 1.35,
            ),
          ),

          const SizedBox(height: 14),

          Row(
            children: [
              Expanded(
                child: SizedBox(
                  height: 44,
                  child: ElevatedButton.icon(
                    onPressed:
                        starting || connected ? null : onStart,
                    icon: starting
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                            ),
                          )
                        : const Icon(Icons.play_arrow_rounded),
                    label: const Text('Start RX'),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: SizedBox(
                  height: 44,
                  child: OutlinedButton.icon(
                    onPressed: connected ? onStop : null,
                    icon: const Icon(Icons.stop_rounded),
                    label: const Text('Stop RX'),
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 10),

          SizedBox(
            width: double.infinity,
            height: 42,
            child: TextButton.icon(
              onPressed: onRefresh,
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Refresh RX Status'),
            ),
          ),
        ],
      ),
    );
  }
}


class _DiagnosticConnectionCard
    extends StatelessWidget {

  final bool connected;

  const _DiagnosticConnectionCard({
    required this.connected,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: const Color(0xFFE5E7EB),
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x08000000),
            blurRadius: 12,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [

          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: connected
                  ? const Color(0xFFF0FDF4)
                  : const Color(0xFFF3F4F6),
              borderRadius:
                  BorderRadius.circular(14),
            ),
            child: Icon(
              connected
                  ? Icons.link_rounded
                  : Icons.link_off_rounded,
              color: connected
                  ? const Color(0xFF15803D)
                  : const Color(0xFF6B7280),
              size: 23,
            ),
          ),

          const SizedBox(width: 14),

          Expanded(
            child: Column(
              crossAxisAlignment:
                  CrossAxisAlignment.start,
              children: [

                Text(
                  connected
                      ? 'USB Device Detected'
                      : 'No USB Device Detected',
                  style: const TextStyle(
                    color: Color(0xFF111827),
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),

                const SizedBox(height: 4),

                Text(
                  connected
                      ? 'Connection is available for inspection'
                      : 'Connect the controller and scan again',
                  style: const TextStyle(
                    color: Color(0xFF737B87),
                    fontSize: 12,
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),

          Container(
            width: 9,
            height: 9,
            decoration: BoxDecoration(
              color: connected
                  ? const Color(0xFF22C55E)
                  : const Color(0xFFD1D5DB),
              shape: BoxShape.circle,
            ),
          ),
        ],
      ),
    );
  }
}


class _DiagnosticSection
    extends StatelessWidget {

  final String title;
  final IconData icon;
  final List<Widget> items;

  const _DiagnosticSection({
    required this.title,
    required this.icon,
    required this.items,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(
        16,
        15,
        16,
        12,
      ),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: const Color(0xFFE5E7EB),
        ),
      ),
      child: Column(
        crossAxisAlignment:
            CrossAxisAlignment.start,
        children: [

          Row(
            children: [

              Icon(
                icon,
                size: 19,
                color: const Color(0xFF374151),
              ),

              const SizedBox(width: 9),

              Text(
                title,
                style: const TextStyle(
                  color: Color(0xFF111827),
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),

          const SizedBox(height: 13),

          ...items,
        ],
      ),
    );
  }
}


class _DiagnosticRow extends StatelessWidget {

  final String label;
  final String value;

  const _DiagnosticRow({
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(
        bottom: 9,
      ),
      child: Row(
        children: [

          Expanded(
            child: Text(
              label,
              style: const TextStyle(
                color: Color(0xFF737B87),
                fontSize: 12.5,
              ),
            ),
          ),

          const SizedBox(width: 12),

          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: const TextStyle(
                color: Color(0xFF374151),
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}


class _DiagnosticStatusRow
    extends StatelessWidget {

  final String label;
  final String status;
  final bool active;

  const _DiagnosticStatusRow({
    required this.label,
    required this.status,
    required this.active,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(
        bottom: 10,
      ),
      child: Row(
        children: [

          Container(
            width: 8,
            height: 8,
            margin: const EdgeInsets.only(
              right: 10,
            ),
            decoration: BoxDecoration(
              color: active
                  ? const Color(0xFF22C55E)
                  : const Color(0xFFD1D5DB),
              shape: BoxShape.circle,
            ),
          ),

          Expanded(
            child: Text(
              label,
              style: const TextStyle(
                color: Color(0xFF374151),
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),

          Text(
            status,
            textAlign: TextAlign.right,
            style: TextStyle(
              color: active
                  ? const Color(0xFF15803D)
                  : const Color(0xFF737B87),
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}






class _NavCapsuleItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _NavCapsuleItem({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(28),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOut,
          padding: const EdgeInsets.symmetric(horizontal: 10),
          decoration: BoxDecoration(
            color: selected
                ? const Color(0xFFF1F5F9)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(28),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 21,
                color: selected
                    ? const Color(0xFF111827)
                    : const Color(0xFF6B7280),
              ),
              const SizedBox(width: 7),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight:
                        selected ? FontWeight.w700 : FontWeight.w600,
                    color: selected
                        ? const Color(0xFF111827)
                        : const Color(0xFF6B7280),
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


class PreFlightPage extends StatelessWidget {
  final bool usbConnected;
  final bool scanning;
  final VoidCallback onScan;

  const PreFlightPage({
    super.key,
    required this.usbConnected,
    required this.scanning,
    required this.onScan,
  });

  Widget checkRow(
    String title,
    String value,
    bool ok,
    IconData icon,
  ) {
    final color = ok
        ? const Color(0xFF16A34A)
        : const Color(0xFF9CA3AF);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: color.withOpacity(.08),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(
              icon,
              size: 18,
              color: color,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 11,
                    color: Color(0xFF6B7280),
                  ),
                ),
              ],
            ),
          ),
          Icon(
            ok
                ? Icons.check_circle_rounded
                : Icons.remove_circle_outline_rounded,
            size: 20,
            color: color,
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ready = usbConnected;

    return Page(
      title: 'Pre-Flight',
      subtitle: 'Aircraft readiness check',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          CardBox(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CardTitle(
                  icon: Icons.check_circle_outline_rounded,
                  title: 'Flight Readiness',
                ),
                const SizedBox(height: 14),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: ready
                        ? const Color(0xFF16A34A).withOpacity(.07)
                        : const Color(0xFFF3F4F6),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        ready
                            ? Icons.check_circle_rounded
                            : Icons.info_outline_rounded,
                        color: ready
                            ? const Color(0xFF16A34A)
                            : const Color(0xFF6B7280),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          ready
                              ? 'Connection detected'
                              : 'Waiting for aircraft connection',
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          CardBox(
            child: Column(
              children: [
                checkRow(
                  'Remote',
                  usbConnected
                      ? 'Connected'
                      : 'Not connected',
                  usbConnected,
                  Icons.settings_remote_rounded,
                ),
                checkRow(
                  'Aircraft',
                  usbConnected
                      ? 'Connection detected'
                      : 'Not available',
                  usbConnected,
                  Icons.flight_rounded,
                ),
                checkRow(
                  'Battery',
                  'Not available',
                  false,
                  Icons.battery_std_rounded,
                ),
                checkRow(
                  'GPS',
                  'Waiting for telemetry',
                  false,
                  Icons.gps_fixed_rounded,
                ),
                checkRow(
                  'Compass',
                  'Waiting for telemetry',
                  false,
                  Icons.explore_rounded,
                ),
                checkRow(
                  'IMU',
                  'Waiting for telemetry',
                  false,
                  Icons.speed_rounded,
                ),
                checkRow(
                  'Gimbal',
                  'Waiting for telemetry',
                  false,
                  Icons.camera_alt_outlined,
                ),
                checkRow(
                  'Camera / SD',
                  'Waiting for camera data',
                  false,
                  Icons.sd_card_outlined,
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 48,
            child: OutlinedButton.icon(
              onPressed: scanning ? null : onScan,
              icon: scanning
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                      ),
                    )
                  : const Icon(Icons.refresh_rounded),
              label: Text(
                scanning ? 'Scanning...' : 'Scan Connection',
              ),
            ),
          ),
        ],
      ),
    );
  }
}






class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  void _openUsbInspector(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => const UsbInspectorPage(),
      ),
    );
  }

  void _openDiagnosticLog(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => const DiagnosticLogPage(),
      ),
    );
  }

  void _openDiagnostics(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => const DiagnosticsPage(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7F8FA),

      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        surfaceTintColor: Colors.white,

        title: const Text(
          'Settings',
          style: TextStyle(
            color: Color(0xFF111827),
            fontSize: 22,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),

      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          18,
          20,
          18,
          32,
        ),
        children: [

          const _SettingsSectionTitle(
            title: 'Connection',
          ),

          const SizedBox(height: 10),

          _SettingsGroup(
            children: [
              _SettingsTile(
                icon: Icons.usb_rounded,
                title: 'USB Inspector',
                subtitle:
                    'Inspect connected devices and USB endpoints',
                onTap: () => _openUsbInspector(context),
              ),

              _SettingsDivider(),

              _SettingsTile(
                icon: Icons.article_outlined,
                title: 'Diagnostic Log',
                subtitle:
                    'View, copy and clear communication logs',
                onTap: () => _openDiagnosticLog(context),
              ),
            ],
          ),

          const SizedBox(height: 28),

          const _SettingsSectionTitle(
            title: 'Diagnostics',
          ),

          const SizedBox(height: 10),

          _SettingsGroup(
            children: [
              _SettingsTile(
                icon: Icons.health_and_safety_outlined,
                title: 'Diagnostics',
                subtitle:
                    'Connection, USB and system diagnostics',
                onTap: () => _openDiagnostics(context),
              ),
            ],
          ),

          const SizedBox(height: 28),

          const _SettingsSectionTitle(
            title: 'Application',
          ),

          const SizedBox(height: 10),

          _SettingsGroup(
            children: const [

              _SettingsTile(
                icon: Icons.language_rounded,
                title: 'Language',
                subtitle: 'English',
              ),

              _SettingsDivider(),

              _SettingsTile(
                icon: Icons.info_outline_rounded,
                title: 'About FaithControl',
                subtitle: 'C-FLY controller and diagnostics',
              ),
            ],
          ),

          const SizedBox(height: 34),

          Center(
            child: Text(
              'FaithControl',
              style: TextStyle(
                color: Color(0xFF9CA3AF),
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),

          const SizedBox(height: 4),

          Center(
            child: Text(
              'C-FLY Faith 2 Pro',
              style: TextStyle(
                color: Color(0xFFB7BDC7),
                fontSize: 11,
              ),
            ),
          ),
        ],
      ),
    );
  }
}


class _SettingsSectionTitle extends StatelessWidget {
  final String title;

  const _SettingsSectionTitle({
    required this.title,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 3),
      child: Text(
        title.toUpperCase(),
        style: const TextStyle(
          color: Color(0xFF7A8290),
          fontSize: 11,
          fontWeight: FontWeight.w800,
          letterSpacing: 1.0,
        ),
      ),
    );
  }
}


class _SettingsGroup extends StatelessWidget {
  final List<Widget> children;

  const _SettingsGroup({
    required this.children,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: const Color(0xFFE7E9ED),
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x08000000),
            blurRadius: 12,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(18),
        child: Column(
          children: children,
        ),
      ),
    );
  }
}


class _SettingsDivider extends StatelessWidget {
  const _SettingsDivider();

  @override
  Widget build(BuildContext context) {
    return const Divider(
      height: 1,
      thickness: 1,
      indent: 76,
      endIndent: 16,
      color: Color(0xFFEDEFF2),
    );
  }
}


class _SettingsTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback? onTap;

  const _SettingsTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 14,
          ),
          child: Row(
            children: [

              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: const Color(0xFFF3F4F6),
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Icon(
                  icon,
                  size: 21,
                  color: const Color(0xFF374151),
                ),
              ),

              const SizedBox(width: 14),

              Expanded(
                child: Column(
                  crossAxisAlignment:
                      CrossAxisAlignment.start,
                  children: [

                    Text(
                      title,
                      style: const TextStyle(
                        color: Color(0xFF111827),
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),

                    const SizedBox(height: 3),

                    Text(
                      subtitle,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Color(0xFF737B87),
                        fontSize: 11.5,
                        height: 1.35,
                      ),
                    ),
                  ],
                ),
              ),

              if (onTap != null)
                const Padding(
                  padding: EdgeInsets.only(left: 8),
                  child: Icon(
                    Icons.chevron_right_rounded,
                    color: Color(0xFFB0B6C0),
                    size: 21,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}


class DiagnosticLogPage extends StatefulWidget {
  const DiagnosticLogPage({super.key});

  @override
  State<DiagnosticLogPage> createState() =>
      _DiagnosticLogPageState();
}


class _DiagnosticLogPageState
    extends State<DiagnosticLogPage> {

  List<String> _logs = const [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadLogs();
  }

  Future<void> _loadLogs() async {
    try {
      final logs = await NativeUsb.rawLog();

      if (!mounted) return;

      setState(() {
        _logs = logs;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;

      setState(() {
        _logs = const [
          'Unable to read diagnostic log.'
        ];
        _loading = false;
      });
    }
  }

  Future<void> _copyLog() async {
    final buffer = StringBuffer();

    buffer.writeln(
      '=== FAITHCONTROL DIAGNOSTIC LOG ===',
    );

    buffer.writeln();
    buffer.writeln('=== USB RAW RX ===');

    if (_logs.isEmpty) {
      buffer.writeln(
        'No raw RX data available.',
      );
    } else {
      for (final line in _logs) {
        buffer.writeln(line);
      }
    }

    buffer.writeln();
    buffer.writeln('=== END ===');

    await Clipboard.setData(
      ClipboardData(
        text: buffer.toString(),
      ),
    );

    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          'Diagnostic log copied',
        ),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _clearLog() async {
    await NativeUsb.clearLog();
    await _loadLogs();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7F8FA),

      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        surfaceTintColor: Colors.white,

        title: const Text(
          'Diagnostic Log',
          style: TextStyle(
            color: Color(0xFF111827),
            fontSize: 20,
            fontWeight: FontWeight.w700,
          ),
        ),

        actions: [
          IconButton(
            tooltip: 'Refresh',
            onPressed: _loadLogs,
            icon: const Icon(
              Icons.refresh_rounded,
              color: Color(0xFF374151),
            ),
          ),
        ],
      ),

      body: Column(
        children: [

          Container(
            color: Colors.white,
            padding: const EdgeInsets.fromLTRB(
              16,
              12,
              16,
              12,
            ),
            child: Row(
              children: [

                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _copyLog,
                    icon: const Icon(
                      Icons.copy_rounded,
                      size: 17,
                    ),
                    label: const Text(
                      'Copy Log',
                    ),
                  ),
                ),

                const SizedBox(width: 10),

                OutlinedButton.icon(
                  onPressed: _clearLog,
                  icon: const Icon(
                    Icons.delete_outline_rounded,
                    size: 17,
                  ),
                  label: const Text(
                    'Clear',
                  ),
                ),
              ],
            ),
          ),

          Expanded(
            child: Container(
              margin: const EdgeInsets.fromLTRB(
                14,
                14,
                14,
                14,
              ),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: const Color(0xFFE5E7EB),
                ),
              ),
              child: _loading
                  ? const Center(
                      child: CircularProgressIndicator(),
                    )
                  : _logs.isEmpty
                      ? const Center(
                          child: Text(
                            'No raw RX data available.',
                            style: TextStyle(
                              color: Color(0xFF737B87),
                              fontSize: 13,
                            ),
                          ),
                        )
                      : SingleChildScrollView(
                          child: SelectableText(
                            _logs.join('\n'),
                            style: const TextStyle(
                              fontFamily: 'monospace',
                              fontSize: 11,
                              height: 1.5,
                              color: Color(0xFF374151),
                            ),
                          ),
                        ),
            ),
          ),
        ],
      ),
    );
  }
}


class UsbInspectorPage extends StatefulWidget {
  const UsbInspectorPage({super.key});

  @override
  State<UsbInspectorPage> createState() =>
      _UsbInspectorPageState();
}


class _UsbInspectorPageState
    extends State<UsbInspectorPage> {

  Map<String, dynamic> _details = const {};
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadDetails();
  }

  Future<void> _loadDetails() async {
    try {
      final details = await NativeUsb.details();

      if (!mounted) return;

      setState(() {
        _details = details;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;

      setState(() {
        _details = const {};
        _loading = false;
      });
    }
  }

  String _value(
    String key,
  ) {
    final value = _details[key];

    if (value == null ||
        value.toString().isEmpty) {
      return 'Not available';
    }

    return value.toString();
  }

  @override
  Widget build(BuildContext context) {
    final interfaces =
        (_details['interfaces'] as List?)
                ?.cast<dynamic>() ??
            const [];

    return Scaffold(
      backgroundColor: const Color(0xFFF7F8FA),

      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        surfaceTintColor: Colors.white,

        title: const Text(
          'USB Inspector',
          style: TextStyle(
            color: Color(0xFF111827),
            fontSize: 20,
            fontWeight: FontWeight.w700,
          ),
        ),

        actions: [
          IconButton(
            tooltip: 'Refresh',
            onPressed: _loadDetails,
            icon: const Icon(
              Icons.refresh_rounded,
              color: Color(0xFF374151),
            ),
          ),
        ],
      ),

      body: _loading
          ? const Center(
              child: CircularProgressIndicator(),
            )
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [

                _InspectorStatusCard(),

                const SizedBox(height: 14),

                _InspectorCard(
                  title: 'USB Device',
                  icon: Icons.usb_rounded,
                  children: [

                    _InspectorRow(
                      title: 'Device',
                      value: _value(
                        'deviceName',
                      ),
                    ),

                    _InspectorRow(
                      title: 'Manufacturer',
                      value: _value(
                        'manufacturerName',
                      ),
                    ),

                    _InspectorRow(
                      title: 'Product',
                      value: _value(
                        'productName',
                      ),
                    ),

                    _InspectorRow(
                      title: 'Vendor ID',
                      value: _value(
                        'vendorId',
                      ),
                    ),

                    _InspectorRow(
                      title: 'Product ID',
                      value: _value(
                        'productId',
                      ),
                    ),

                    _InspectorRow(
                      title: 'Interfaces',
                      value: _value(
                        'interfaceCount',
                      ),
                    ),

                    _InspectorRow(
                      title: 'Permission',
                      value: _value(
                        'hasPermission',
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 14),

                _InspectorCard(
                  title: 'Interfaces',
                  icon: Icons.account_tree_outlined,
                  children: interfaces.isEmpty
                      ? const [
                          Padding(
                            padding: EdgeInsets.all(4),
                            child: Text(
                              'No USB interfaces available.',
                              style: TextStyle(
                                color: Color(0xFF737B87),
                                fontSize: 13,
                              ),
                            ),
                          ),
                        ]
                      : interfaces
                          .map(
                            (item) => _InterfaceCard(
                              data:
                                  Map<String, dynamic>.from(
                                item as Map,
                              ),
                            ),
                          )
                          .toList(),
                ),
              ],
            ),
    );
  }
}


class _InspectorStatusCard extends StatelessWidget {
  const _InspectorStatusCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: const Color(0xFFE5E7EB),
        ),
      ),
      child: Row(
        children: [

          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: const Color(0xFFF3F4F6),
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(
              Icons.usb_rounded,
              color: Color(0xFF374151),
            ),
          ),

          const SizedBox(width: 14),

          const Expanded(
            child: Column(
              crossAxisAlignment:
                  CrossAxisAlignment.start,
              children: [

                Text(
                  'USB Connection',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF111827),
                  ),
                ),

                SizedBox(height: 4),

                Text(
                  'Passive inspection only',
                  style: TextStyle(
                    fontSize: 12,
                    color: Color(0xFF737B87),
                  ),
                ),
              ],
            ),
          ),

          Container(
            width: 9,
            height: 9,
            decoration: const BoxDecoration(
              color: Color(0xFF9CA3AF),
              shape: BoxShape.circle,
            ),
          ),
        ],
      ),
    );
  }
}


class _InspectorCard extends StatelessWidget {
  final String title;
  final IconData icon;
  final List<Widget> children;

  const _InspectorCard({
    required this.title,
    required this.icon,
    required this.children,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(
        16,
        15,
        16,
        12,
      ),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: const Color(0xFFE5E7EB),
        ),
      ),
      child: Column(
        crossAxisAlignment:
            CrossAxisAlignment.start,
        children: [

          Row(
            children: [

              Icon(
                icon,
                size: 19,
                color: const Color(0xFF374151),
              ),

              const SizedBox(width: 9),

              Text(
                title,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF111827),
                ),
              ),
            ],
          ),

          const SizedBox(height: 13),

          ...children,
        ],
      ),
    );
  }
}


class _InspectorRow extends StatelessWidget {
  final String title;
  final String value;

  const _InspectorRow({
    required this.title,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(
        bottom: 9,
      ),
      child: Row(
        children: [

          Expanded(
            child: Text(
              title,
              style: const TextStyle(
                fontSize: 12.5,
                color: Color(0xFF737B87),
              ),
            ),
          ),

          const SizedBox(width: 12),

          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: const TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: Color(0xFF374151),
              ),
            ),
          ),
        ],
      ),
    );
  }
}


class _InterfaceCard extends StatelessWidget {
  final Map<String, dynamic> data;

  const _InterfaceCard({
    required this.data,
  });

  String value(
    String key,
  ) {
    final v = data[key];

    if (v == null) {
      return '—';
    }

    return v.toString();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(
        bottom: 10,
      ),
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: const Color(0xFFF8F9FA),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: const Color(0xFFE7E9ED),
        ),
      ),
      child: Column(
        crossAxisAlignment:
            CrossAxisAlignment.start,
        children: [

          Text(
            'Interface ${value('id')}',
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: Color(0xFF111827),
            ),
          ),

          const SizedBox(height: 8),

          _InspectorRow(
            title: 'Class',
            value: value('class'),
          ),

          _InspectorRow(
            title: 'Subclass',
            value: value('subclass'),
          ),

          _InspectorRow(
            title: 'Protocol',
            value: value('protocol'),
          ),

          _InspectorRow(
            title: 'Endpoints',
            value: value('endpointCount'),
          ),
        ],
      ),
    );
  }
}








class SettingsGroup extends StatelessWidget {
  final String title;
  final IconData icon;
  final List<String> items;

  const SettingsGroup({
    super.key,
    required this.title,
    required this.icon,
    required this.items,
  });

  @override
  Widget build(BuildContext context) {
    return CardBox(
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: const Color(0xFFF1F5F9),
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Icon(
                  icon,
                  size: 18,
                  color: const Color(0xFF334155),
                ),
              ),
              const SizedBox(width: 11),
              Text(
                title,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF111827),
                ),
              ),
            ],
          ),
          const SizedBox(height: 7),
          ...items.map(
            (item) => ListTile(
              contentPadding: EdgeInsets.zero,
              dense: true,
              title: Text(
                item,
                style: const TextStyle(
                  fontSize: 12,
                  color: Color(0xFF334155),
                ),
              ),
              trailing: const Icon(
                Icons.chevron_right,
                size: 18,
                color: Color(0xFF94A3B8),
              ),
              onTap: () {},
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================
// SMALL COMPONENTS
// ============================================================

class CardTitle extends StatelessWidget {
  final IconData icon;
  final String title;

  const CardTitle({
    super.key,
    required this.icon,
    required this.title,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: const Color(0xFFF1F5F9),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(
            icon,
            size: 18,
            color: const Color(0xFF334155),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w800,
              color: Color(0xFF111827),
            ),
          ),
        ),
      ],
    );
  }
}

class Info extends StatelessWidget {
  final String title;
  final String value;

  const Info(
    this.title,
    this.value, {
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          Expanded(
            child: Text(
              title,
              style: const TextStyle(
                fontSize: 11,
                color: Color(0xFF64748B),
              ),
            ),
          ),
          Text(
            value,
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: Color(0xFF111827),
            ),
          ),
        ],
      ),
    );
  }
}
