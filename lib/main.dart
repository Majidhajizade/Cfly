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

    final devices = await NativeUsb.devices();

    if (!mounted) return;

    setState(() {
      usbDevices = devices;
      scanning = false;
    });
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
  State<DiagnosticsPage> createState() => _DiagnosticsPageState();
}

class _DiagnosticsPageState extends State<DiagnosticsPage> {
  List<Map<String, dynamic>> _devices = [];
  Map<String, dynamic>? _details;

  bool _loading = false;
  bool _logging = false;

  List<String> _rawLines = [];

  @override
  void initState() {
    super.initState();
    _scanUsb();
  }

  Future<void> _scanUsb() async {
    setState(() {
      _loading = true;
    });

    try {
      final devices = await NativeUsb.devices();

      if (!mounted) return;

      setState(() {
        _devices = devices;
      });
    } catch (_) {
      if (!mounted) return;

      setState(() {
        _devices = [];
      });
    } finally {
      if (!mounted) return;

      setState(() {
        _loading = false;
      });
    }
  }

  Future<void> _requestPermission() async {
    if (_devices.isEmpty) {
      await _scanUsb();
    }

    if (_devices.isEmpty) {
      _showMessage("No USB device detected.");
      return;
    }

    try {
      await NativeUsb.requestPermission(0);

      _showMessage(
        "USB permission request sent. Press Inspect again after Android responds.",
      );
    } catch (_) {
      _showMessage("USB permission request failed.");
    }
  }

  Future<void> _inspectUsb() async {
    setState(() {
      _loading = true;
    });

    try {
      final details = await NativeUsb.details();

      if (!mounted) return;

      setState(() {
        _details = details;
      });
    } catch (_) {
      if (!mounted) return;

      _showMessage("Unable to inspect USB device.");
    } finally {
      if (!mounted) return;

      setState(() {
        _loading = false;
      });
    }
  }

  Future<void> _startLogger() async {
    try {
      await NativeUsb.startLogging();

      if (!mounted) return;

      setState(() {
        _logging = true;
      });

      _refreshRawLog();
    } catch (_) {
      _showMessage("Unable to start USB RX monitor.");
    }
  }

  Future<void> _stopLogger() async {
    try {
      await NativeUsb.stopLogging();

      if (!mounted) return;

      setState(() {
        _logging = false;
      });
    } catch (_) {
      _showMessage("Unable to stop USB RX monitor.");
    }
  }

  Future<void> _refreshRawLog() async {
    if (!_logging) return;

    try {
      final lines = await NativeUsb.rawLog();

      if (!mounted) return;

      setState(() {
        _rawLines = lines;
      });

      Future.delayed(const Duration(milliseconds: 350), () {
        if (mounted && _logging) {
          _refreshRawLog();
        }
      });
    } catch (_) {}
  }

  Future<void> _clearLog() async {
    try {
      await NativeUsb.clearLog();

      if (!mounted) return;

      setState(() {
        _rawLines = [];
      });
    } catch (_) {}
  }

  void _showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final connected = _devices.isNotEmpty;

    return Page(
      title: "Diagnostics",
      subtitle: "Hardware communication and system inspection",
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CardBox(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const CardTitle(
                  icon: Icons.usb_rounded,
                  title: "USB Communication",
                ),
                const SizedBox(height: 14),

                Row(
                  children: [
                    StateBadge(
                      text: connected ? "DEVICE DETECTED" : "NOT DETECTED",
                      color: connected ? const Color(0xFF16A34A) : const Color(0xFF6B7280),
                    ),
                    const Spacer(),
                    IconButton(
                      tooltip: "Scan USB",
                      onPressed: _loading ? null : _scanUsb,
                      icon: const Icon(Icons.refresh_rounded),
                    ),
                  ],
                ),

                const SizedBox(height: 14),

                if (_loading)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 10),
                    child: LinearProgressIndicator(minHeight: 2),
                  ),

                if (!connected && !_loading)
                  const Info(
                    "Status",
                    "No USB device detected",
                  ),

                if (connected) ...[
                  const SizedBox(height: 4),

                  Info(
                    "Device",
                    _devices.first["productName"]?.toString() ??
                        "USB Device",
                  ),

                  Info(
                    "Manufacturer",
                    _devices.first["manufacturerName"]?.toString() ??
                        "—",
                  ),

                  Info(
                    "VID",
                    _devices.first["vendorId"]?.toString() ?? "—",
                  ),

                  Info(
                    "PID",
                    _devices.first["productId"]?.toString() ?? "—",
                  ),

                  Info(
                    "Interfaces",
                    _devices.first["interfaceCount"]?.toString() ?? "—",
                  ),

                  const SizedBox(height: 16),

                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      OutlinedButton.icon(
                        onPressed: _requestPermission,
                        icon: const Icon(Icons.lock_open_rounded),
                        label: const Text("Request Permission"),
                      ),
                      FilledButton.icon(
                        onPressed: _loading ? null : _inspectUsb,
                        icon: const Icon(Icons.search_rounded),
                        label: const Text("Inspect USB"),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),

          const SizedBox(height: 16),

          if (_details != null)
            _UsbInspectorCard(
              details: _details!,
            ),

          const SizedBox(height: 16),

          _RawUsbMonitorCard(
            logging: _logging,
            lines: _rawLines,
            onStart: _startLogger,
            onStop: _stopLogger,
            onClear: _clearLog,
          ),

          const SizedBox(height: 16),

          DiagnosticGroup(
            title: "Aircraft",
            icon: Icons.flight_rounded,
            items: [
              ["Connection", "Not Available"],
              ["Battery", "Not Available"],
              ["Flight Controller", "Not Available"],
              ["ESC / Motors", "Not Available"],
            ],
          ),

          const SizedBox(height: 12),

          DiagnosticGroup(
            title: "Sensors",
            icon: Icons.sensors_rounded,
            items: [
              ["IMU", "Not Available"],
              ["Gyroscope", "Not Available"],
              ["Accelerometer", "Not Available"],
              ["Compass", "Not Available"],
              ["Barometer", "Not Available"],
              ["GPS / GLONASS", "Not Available"],
              ["Optical Flow", "Not Available"],
              ["Ultrasonic", "Not Available"],
              ["Obstacle Avoidance", "Not Available"],
            ],
          ),

          const SizedBox(height: 12),

          DiagnosticGroup(
            title: "Gimbal",
            icon: Icons.videocam_rounded,
            items: [
              ["Connection", "Not Available"],
              ["Roll", "Not Available"],
              ["Pitch", "Not Available"],
              ["Yaw", "Not Available"],
              ["Gimbal IMU", "Not Available"],
              ["Calibration", "Not Available"],
              ["Horizon Alignment", "Not Available"],
              ["Motor Status", "Not Available"],
            ],
          ),

          const SizedBox(height: 12),

          DiagnosticGroup(
            title: "Camera",
            icon: Icons.camera_alt_rounded,
            items: [
              ["Connection", "Not Available"],
              ["Live View", "Not Available"],
              ["Recording", "Not Available"],
              ["SD Card", "Not Available"],
              ["Camera Status", "Not Available"],
            ],
          ),
        ],
      ),
    );
  }
}

class _UsbInspectorCard extends StatelessWidget {
  final Map<String, dynamic> details;

  const _UsbInspectorCard({
    required this.details,
  });

  @override
  Widget build(BuildContext context) {
    final interfaces =
        (details["interfaces"] as List?) ?? const [];

    return CardBox(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const CardTitle(
            icon: Icons.account_tree_rounded,
            title: "USB Inspector",
          ),

          const SizedBox(height: 14),

          Row(
            children: [
              StateBadge(
                text: details["hasPermission"] == true
                    ? "PERMISSION GRANTED"
                    : "PERMISSION REQUIRED",
                color: details["hasPermission"] == true ? const Color(0xFF16A34A) : const Color(0xFFDC2626),
              ),
            ],
          ),

          const SizedBox(height: 14),

          Info(
            "Device",
            details["productName"]?.toString() ?? "—",
          ),

          Info(
            "Manufacturer",
            details["manufacturerName"]?.toString() ?? "—",
          ),

          Info(
            "VID",
            details["vendorId"]?.toString() ?? "—",
          ),

          Info(
            "PID",
            details["productId"]?.toString() ?? "—",
          ),

          Info(
            "Interfaces",
            interfaces.length.toString(),
          ),

          const SizedBox(height: 18),

          if (interfaces.isEmpty)
            const Info(
              "Inspector",
              "No interface information available",
            ),

          ...List.generate(
            interfaces.length,
            (index) {
              final item =
                  Map<String, dynamic>.from(
                interfaces[index] as Map,
              );

              return _UsbInterfaceTile(
                index: index,
                data: item,
              );
            },
          ),
        ],
      ),
    );
  }
}

class _UsbInterfaceTile extends StatelessWidget {
  final int index;
  final Map<String, dynamic> data;

  const _UsbInterfaceTile({
    required this.index,
    required this.data,
  });

  @override
  Widget build(BuildContext context) {
    final endpoints =
        (data["endpoints"] as List?) ?? const [];

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(top: 10),
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: const Color(0xFFE5E7EB),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            "Interface ${data["id"] ?? index}",
            style: const TextStyle(
              fontWeight: FontWeight.w700,
              fontSize: 15,
            ),
          ),

          const SizedBox(height: 8),

          Info(
            "Class",
            data["class"]?.toString() ?? "—",
          ),

          Info(
            "Subclass",
            data["subclass"]?.toString() ?? "—",
          ),

          Info(
            "Protocol",
            data["protocol"]?.toString() ?? "—",
          ),

          Info(
            "Endpoints",
            endpoints.length.toString(),
          ),

          if (endpoints.isNotEmpty) ...[
            const SizedBox(height: 8),

            const Text(
              "Endpoints",
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
              ),
            ),

            const SizedBox(height: 6),

            ...List.generate(
              endpoints.length,
              (endpointIndex) {
                final endpoint =
                    Map<String, dynamic>.from(
                  endpoints[endpointIndex] as Map,
                );

                return _UsbEndpointRow(
                  data: endpoint,
                );
              },
            ),
          ],
        ],
      ),
    );
  }
}

class _UsbEndpointRow extends StatelessWidget {
  final Map<String, dynamic> data;

  const _UsbEndpointRow({
    required this.data,
  });

  @override
  Widget build(BuildContext context) {
    final direction =
        data["direction"]?.toString() ?? "—";

    final type =
        data["type"]?.toString() ?? "—";

    return Container(
      margin: const EdgeInsets.only(top: 5),
      padding: const EdgeInsets.symmetric(
        horizontal: 10,
        vertical: 8,
      ),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: const Color(0xFFE5E7EB),
        ),
      ),
      child: Row(
        children: [
          Icon(
            direction == "IN"
                ? Icons.south_rounded
                : Icons.north_rounded,
            size: 17,
          ),

          const SizedBox(width: 8),

          Expanded(
            child: Text(
              "0x${data["address"]?.toString() ?? "—"}",
              style: const TextStyle(
                fontWeight: FontWeight.w600,
                fontSize: 13,
              ),
            ),
          ),

          Text(
            direction,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),

          const SizedBox(width: 10),

          Text(
            type,
            style: const TextStyle(
              fontSize: 12,
            ),
          ),

          const SizedBox(width: 10),

          Text(
            "${data["maxPacketSize"] ?? "—"} B",
            style: const TextStyle(
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }
}

class _RawUsbMonitorCard extends StatelessWidget {
  final bool logging;
  final List<String> lines;
  final VoidCallback onStart;
  final VoidCallback onStop;
  final VoidCallback onClear;

  const _RawUsbMonitorCard({
    required this.logging,
    required this.lines,
    required this.onStart,
    required this.onStop,
    required this.onClear,
  });

  @override
  Widget build(BuildContext context) {
    return CardBox(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const CardTitle(
            icon: Icons.terminal_rounded,
            title: "Raw USB Monitor",
          ),

          const SizedBox(height: 6),

          const Text(
            "Receive-only monitor. No outbound commands are sent.",
            style: TextStyle(
              fontSize: 12,
              color: Color(0xFF6B7280),
            ),
          ),

          const SizedBox(height: 14),

          Row(
            children: [
              StateBadge(
                text: logging ? "RX ACTIVE" : "STOPPED",
                color: logging ? const Color(0xFF16A34A) : const Color(0xFF6B7280),
              ),

              const Spacer(),

              if (!logging)
                FilledButton.icon(
                  onPressed: onStart,
                  icon: const Icon(Icons.play_arrow_rounded),
                  label: const Text("START RX"),
                )
              else
                OutlinedButton.icon(
                  onPressed: onStop,
                  icon: const Icon(Icons.stop_rounded),
                  label: const Text("STOP"),
                ),
            ],
          ),

          const SizedBox(height: 10),

          Align(
            alignment: Alignment.centerRight,
            child: TextButton.icon(
              onPressed: onClear,
              icon: const Icon(Icons.delete_outline_rounded),
              label: const Text("CLEAR"),
            ),
          ),

          const SizedBox(height: 4),

          Container(
            width: double.infinity,
            height: 220,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFFF8FAFC),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: const Color(0xFFE5E7EB),
              ),
            ),
            child: lines.isEmpty
                ? const Center(
                    child: Text(
                      "No received USB data",
                      style: TextStyle(
                        color: Color(0xFF6B7280),
                        fontSize: 13,
                      ),
                    ),
                  )
                : ListView.builder(
                    itemCount: lines.length,
                    itemBuilder: (context, index) {
                      return Padding(
                        padding: const EdgeInsets.only(
                          bottom: 4,
                        ),
                        child: SelectableText(
                          lines[index],
                          style: const TextStyle(
                            fontFamily: "monospace",
                            fontSize: 11,
                            height: 1.35,
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}


class DiagnosticGroup extends StatelessWidget {
  final String title;
  final IconData icon;
  final List<List<String>> items;

  const DiagnosticGroup({
    super.key,
    required this.title,
    required this.icon,
    required this.items,
  });

  @override
  Widget build(BuildContext context) {
    return CardBox(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CardTitle(
            icon: icon,
            title: title,
          ),
          const SizedBox(height: 14),
          ...items.map(
            (item) => Padding(
              padding: const EdgeInsets.only(bottom: 9),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      item[0],
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  Text(
                    item[1],
                    style: const TextStyle(
                      fontSize: 13,
                      color: Color(0xFF6B7280),
                    ),
                  ),
                ],
              ),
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
