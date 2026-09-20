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
      title: 'FaithControl',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.light,
        scaffoldBackgroundColor: const Color(0xFFF7F8FA),
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF2563EB),
          brightness: Brightness.light,
        ),
        fontFamily: 'sans',
        appBarTheme: const AppBarTheme(
          backgroundColor: Colors.white,
          foregroundColor: Color(0xFF111827),
          elevation: 0,
          centerTitle: false,
        ),
      ),
      home: const MainShell(),
    );
  }
}

// ============================================================
// Native USB bridge
// ============================================================

class NativeUsb {
  static const MethodChannel _channel =
      MethodChannel('faithcontrol/usb');

  static Future<List<Map<String, dynamic>>> getDevices() async {
    try {
      final result = await _channel.invokeMethod('getUsbDevices');

      if (result == null) {
        return [];
      }

      final decoded = jsonDecode(result.toString());

      if (decoded is! List) {
        return [];
      }

      return decoded
          .map<Map<String, dynamic>>(
            (item) => Map<String, dynamic>.from(item as Map),
          )
          .toList();
    } catch (_) {
      return [];
    }
  }

  static Future<String?> requestPermission(int index) async {
    try {
      final result = await _channel.invokeMethod(
        'requestUsbPermission',
        {'index': index},
      );

      return result?.toString();
    } catch (_) {
      return null;
    }
  }
}

// ============================================================
// App shell
// ============================================================

class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int selectedIndex = 0;

  bool usbConnected = false;
  bool usbScanning = false;

  List<Map<String, dynamic>> usbDevices = [];

  @override
  void initState() {
    super.initState();
    scanUsb();
  }

  Future<void> scanUsb() async {
    if (usbScanning) return;

    setState(() {
      usbScanning = true;
    });

    final devices = await NativeUsb.getDevices();

    if (!mounted) return;

    setState(() {
      usbDevices = devices;
      usbConnected = devices.isNotEmpty;
      usbScanning = false;
    });
  }

  void selectPage(int index) {
    setState(() {
      selectedIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      DashboardPage(
        usbConnected: usbConnected,
        usbDevices: usbDevices,
        usbScanning: usbScanning,
        onScan: scanUsb,
        onOpenDiagnostics: () => selectPage(3),
        onOpenCamera: () => selectPage(2),
      ),
      const FlightPage(),
      const CameraPage(),
      DiagnosticsPage(
        usbConnected: usbConnected,
        usbDevices: usbDevices,
        usbScanning: usbScanning,
        onScan: scanUsb,
      ),
      const SettingsPage(),
    ];

    return Scaffold(
      body: SafeArea(
        child: Row(
          children: [
            NavigationRail(
              backgroundColor: Colors.white,
              selectedIndex: selectedIndex,
              onDestinationSelected: selectPage,
              labelType: NavigationRailLabelType.all,
              minWidth: 92,
              selectedIconTheme: const IconThemeData(
                color: Color(0xFF2563EB),
              ),
              unselectedIconTheme: const IconThemeData(
                color: Color(0xFF64748B),
              ),
              selectedLabelTextStyle: const TextStyle(
                color: Color(0xFF2563EB),
                fontWeight: FontWeight.w700,
                fontSize: 11,
              ),
              unselectedLabelTextStyle: const TextStyle(
                color: Color(0xFF64748B),
                fontSize: 11,
              ),
              destinations: const [
                NavigationRailDestination(
                  icon: Icon(Icons.dashboard_outlined),
                  selectedIcon: Icon(Icons.dashboard_rounded),
                  label: Text('Dashboard'),
                ),
                NavigationRailDestination(
                  icon: Icon(Icons.flight_outlined),
                  selectedIcon: Icon(Icons.flight),
                  label: Text('Flight'),
                ),
                NavigationRailDestination(
                  icon: Icon(Icons.camera_alt_outlined),
                  selectedIcon: Icon(Icons.camera_alt),
                  label: Text('Camera'),
                ),
                NavigationRailDestination(
                  icon: Icon(Icons.health_and_safety_outlined),
                  selectedIcon: Icon(Icons.health_and_safety),
                  label: Text('Diagnostics'),
                ),
                NavigationRailDestination(
                  icon: Icon(Icons.settings_outlined),
                  selectedIcon: Icon(Icons.settings),
                  label: Text('Settings'),
                ),
              ],
            ),
            const VerticalDivider(
              width: 1,
              thickness: 1,
              color: Color(0xFFE5E7EB),
            ),
            Expanded(
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 220),
                child: pages[selectedIndex],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ============================================================
// Shared widgets
// ============================================================

class PageContainer extends StatelessWidget {
  final String title;
  final String subtitle;
  final Widget child;

  const PageContainer({
    super.key,
    required this.title,
    required this.subtitle,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(28, 24, 28, 36),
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
                      style: const TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF111827),
                        letterSpacing: -0.7,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        fontSize: 13,
                        color: Color(0xFF64748B),
                      ),
                    ),
                  ],
                ),
              ),
              const BrandMark(),
            ],
          ),
          const SizedBox(height: 26),
          child,
        ],
      ),
    );
  }
}

class BrandMark extends StatelessWidget {
  const BrandMark({super.key});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            color: const Color(0xFF111827),
            borderRadius: BorderRadius.circular(10),
          ),
          child: const Icon(
            Icons.flight,
            size: 18,
            color: Colors.white,
          ),
        ),
        const SizedBox(width: 10),
        const Text(
          'FAITHCONTROL',
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w800,
            letterSpacing: 1.2,
            color: Color(0xFF111827),
          ),
        ),
      ],
    );
  }
}

class LuxuryCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;

  const LuxuryCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(20),
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: const Color(0xFFE7EAF0),
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0A000000),
            blurRadius: 18,
            offset: Offset(0, 6),
          ),
        ],
      ),
      child: child,
    );
  }
}

class StatusDot extends StatelessWidget {
  final Color color;

  const StatusDot({
    super.key,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 9,
      height: 9,
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
      ),
    );
  }
}

class StatusPill extends StatelessWidget {
  final String text;
  final Color color;

  const StatusPill({
    super.key,
    required this.text,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 11,
        vertical: 7,
      ),
      decoration: BoxDecoration(
        color: color.withOpacity(.09),
        borderRadius: BorderRadius.circular(30),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          StatusDot(color: color),
          const SizedBox(width: 7),
          Text(
            text,
            style: TextStyle(
              color: color,
              fontSize: 11,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class MetricCard extends StatelessWidget {
  final String label;
  final String value;
  final String unit;
  final IconData icon;

  const MetricCard({
    super.key,
    required this.label,
    required this.value,
    required this.unit,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return LuxuryCard(
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: const Color(0xFFF1F5F9),
              borderRadius: BorderRadius.circular(13),
            ),
            child: Icon(
              icon,
              size: 20,
              color: const Color(0xFF334155),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    color: Color(0xFF64748B),
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      value,
                      style: const TextStyle(
                        color: Color(0xFF111827),
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    if (unit.isNotEmpty) ...[
                      const SizedBox(width: 4),
                      Padding(
                        padding: const EdgeInsets.only(bottom: 3),
                        child: Text(
                          unit,
                          style: const TextStyle(
                            color: Color(0xFF64748B),
                            fontSize: 11,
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
// Dashboard
// ============================================================

class DashboardPage extends StatelessWidget {
  final bool usbConnected;
  final bool usbScanning;
  final List<Map<String, dynamic>> usbDevices;
  final VoidCallback onScan;
  final VoidCallback onOpenDiagnostics;
  final VoidCallback onOpenCamera;

  const DashboardPage({
    super.key,
    required this.usbConnected,
    required this.usbScanning,
    required this.usbDevices,
    required this.onScan,
    required this.onOpenDiagnostics,
    required this.onOpenCamera,
  });

  @override
  Widget build(BuildContext context) {
    return PageContainer(
      title: 'Dashboard',
      subtitle: 'Faith 2 Pro control and system overview',
      child: Column(
        children: [
          LuxuryCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                Container(
                  height: 310,
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: const Color(0xFFF1F5F9),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.videocam_outlined,
                        size: 42,
                        color: Color(0xFF94A3B8),
                      ),
                      SizedBox(height: 12),
                      Text(
                        'LIVE VIEW',
                        style: TextStyle(
                          color: Color(0xFF475569),
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1.1,
                        ),
                      ),
                      SizedBox(height: 6),
                      Text(
                        'Waiting for camera stream',
                        style: TextStyle(
                          color: Color(0xFF94A3B8),
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(18),
                  child: Row(
                    children: [
                      StatusPill(
                        text: usbConnected
                            ? 'USB Connected'
                            : 'USB Not Connected',
                        color: usbConnected
                            ? const Color(0xFF16A34A)
                            : const Color(0xFFF59E0B),
                      ),
                      const Spacer(),
                      OutlinedButton.icon(
                        onPressed: onScan,
                        icon: usbScanning
                            ? const SizedBox(
                                width: 14,
                                height: 14,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const Icon(Icons.refresh, size: 17),
                        label: const Text('Scan'),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          LayoutBuilder(
            builder: (context, constraints) {
              final wide = constraints.maxWidth > 900;

              final cards = [
                const MetricCard(
                  label: 'Aircraft Battery',
                  value: '—',
                  unit: '%',
                  icon: Icons.battery_5_bar,
                ),
                const MetricCard(
                  label: 'GPS',
                  value: '—',
                  unit: 'satellites',
                  icon: Icons.gps_fixed,
                ),
                const MetricCard(
                  label: 'Altitude',
                  value: '—',
                  unit: 'm',
                  icon: Icons.height,
                ),
                const MetricCard(
                  label: 'Distance',
                  value: '—',
                  unit: 'm',
                  icon: Icons.social_distance,
                ),
              ];

              return GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: cards.length,
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: wide ? 4 : 2,
                  crossAxisSpacing: 14,
                  mainAxisSpacing: 14,
                  childAspectRatio: wide ? 1.65 : 1.45,
                ),
                itemBuilder: (_, index) => cards[index],
              );
            },
          ),
          const SizedBox(height: 18),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: LuxuryCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SectionHeader(
                        title: 'Gimbal',
                        subtitle: 'Stabilization status',
                        icon: Icons.threed_rotation,
                      ),
                      const SizedBox(height: 18),
                      const StatusPill(
                        text: 'Not Available',
                        color: Color(0xFF64748B),
                      ),
                      const SizedBox(height: 16),
                      const InfoRow(
                        label: 'Roll',
                        value: '—',
                      ),
                      const InfoRow(
                        label: 'Pitch',
                        value: '—',
                      ),
                      const InfoRow(
                        label: 'Yaw',
                        value: '—',
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 18),
              Expanded(
                child: LuxuryCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SectionHeader(
                        title: 'System Health',
                        subtitle: 'Pre-flight overview',
                        icon: Icons.health_and_safety_outlined,
                      ),
                      const SizedBox(height: 18),
                      const StatusPill(
                        text: 'Waiting for aircraft',
                        color: Color(0xFF64748B),
                      ),
                      const SizedBox(height: 18),
                      LinearProgressIndicator(
                        value: 0,
                        minHeight: 6,
                        borderRadius: BorderRadius.circular(20),
                        backgroundColor: const Color(0xFFE2E8F0),
                      ),
                      const SizedBox(height: 12),
                      const Text(
                        'System health will be evaluated when aircraft telemetry becomes available.',
                        style: TextStyle(
                          color: Color(0xFF64748B),
                          fontSize: 12,
                          height: 1.5,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(
                child: ActionCard(
                  icon: Icons.videocam_outlined,
                  title: 'Camera',
                  subtitle: 'Live view and camera controls',
                  onTap: onOpenCamera,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: ActionCard(
                  icon: Icons.health_and_safety_outlined,
                  title: 'Diagnostics',
                  subtitle: 'Aircraft, sensors and gimbal',
                  onTap: onOpenDiagnostics,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ============================================================
// Flight
// ============================================================

class FlightPage extends StatelessWidget {
  const FlightPage({super.key});

  @override
  Widget build(BuildContext context) {
    return const PageContainer(
      title: 'Flight',
      subtitle: 'Flight telemetry and controls',
      child: Column(
        children: [
          LuxuryCard(
            child: Column(
              children: [
                StatusPill(
                  text: 'Flight Controls Locked',
                  color: Color(0xFFF59E0B),
                ),
                SizedBox(height: 18),
                Text(
                  'Aircraft connection required',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF111827),
                  ),
                ),
                SizedBox(height: 7),
                Text(
                  'Flight commands will remain disabled until the aircraft protocol is verified.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Color(0xFF64748B),
                    fontSize: 13,
                    height: 1.5,
                  ),
                ),
              ],
            ),
          ),
          SizedBox(height: 18),
          Row(
            children: [
              Expanded(
                child: MetricCard(
                  label: 'Altitude',
                  value: '—',
                  unit: 'm',
                  icon: Icons.height,
                ),
              ),
              SizedBox(width: 14),
              Expanded(
                child: MetricCard(
                  label: 'Speed',
                  value: '—',
                  unit: 'm/s',
                  icon: Icons.speed,
                ),
              ),
            ],
          ),
          SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: MetricCard(
                  label: 'Distance',
                  value: '—',
                  unit: 'm',
                  icon: Icons.social_distance,
                ),
              ),
              SizedBox(width: 14),
              Expanded(
                child: MetricCard(
                  label: 'Home Point',
                  value: '—',
                  unit: '',
                  icon: Icons.home_outlined,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ============================================================
// Camera
// ============================================================

class CameraPage extends StatelessWidget {
  const CameraPage({super.key});

  @override
  Widget build(BuildContext context) {
    return PageContainer(
      title: 'Camera',
      subtitle: 'Live view, recording and gimbal control',
      child: Column(
        children: [
          LuxuryCard(
            padding: EdgeInsets.zero,
            child: Container(
              height: 380,
              width: double.infinity,
              decoration: BoxDecoration(
                color: const Color(0xFFF1F5F9),
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.camera_outlined,
                    size: 46,
                    color: Color(0xFF94A3B8),
                  ),
                  SizedBox(height: 14),
                  Text(
                    'LIVE VIEW',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1,
                      color: Color(0xFF475569),
                    ),
                  ),
                  SizedBox(height: 6),
                  Text(
                    'Camera stream not connected',
                    style: TextStyle(
                      fontSize: 12,
                      color: Color(0xFF94A3B8),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(
                child: LuxuryCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SectionHeader(
                        title: 'Gimbal',
                        subtitle: '3-axis stabilization',
                        icon: Icons.threed_rotation,
                      ),
                      const SizedBox(height: 18),
                      const InfoRow(
                        label: 'Roll',
                        value: '—',
                      ),
                      const InfoRow(
                        label: 'Pitch',
                        value: '—',
                      ),
                      const InfoRow(
                        label: 'Yaw',
                        value: '—',
                      ),
                      const SizedBox(height: 10),
                      OutlinedButton(
                        onPressed: null,
                        child: const Text('Calibration'),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 18),
              Expanded(
                child: LuxuryCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SectionHeader(
                        title: 'Phone Audio',
                        subtitle: 'Microphone recording',
                        icon: Icons.mic_none,
                      ),
                      const SizedBox(height: 18),
                      const StatusPill(
                        text: 'Not Recording',
                        color: Color(0xFF64748B),
                      ),
                      const SizedBox(height: 18),
                      const Text(
                        'Phone microphone recording will be available when the recording module is connected.',
                        style: TextStyle(
                          fontSize: 12,
                          color: Color(0xFF64748B),
                          height: 1.5,
                        ),
                      ),
                      const SizedBox(height: 14),
                      FilledButton.icon(
                        onPressed: null,
                        icon: const Icon(Icons.mic),
                        label: const Text('Start Recording'),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ============================================================
// Diagnostics
// ============================================================

class DiagnosticsPage extends StatelessWidget {
  final bool usbConnected;
  final bool usbScanning;
  final List<Map<String, dynamic>> usbDevices;
  final VoidCallback onScan;

  const DiagnosticsPage({
    super.key,
    required this.usbConnected,
    required this.usbScanning,
    required this.usbDevices,
    required this.onScan,
  });

  @override
  Widget build(BuildContext context) {
    return PageContainer(
      title: 'Diagnostics',
      subtitle: 'Aircraft health and communication diagnostics',
      child: Column(
        children: [
          LuxuryCard(
            child: Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: usbConnected
                        ? const Color(0xFFDCFCE7)
                        : const Color(0xFFFEF3C7),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(
                    usbConnected
                        ? Icons.usb_rounded
                        : Icons.usb_off_rounded,
                    color: usbConnected
                        ? const Color(0xFF16A34A)
                        : const Color(0xFFD97706),
                  ),
                ),
                const SizedBox(width: 15),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'USB Communication',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF111827),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        usbConnected
                            ? '${usbDevices.length} device(s) detected'
                            : 'No USB device detected',
                        style: const TextStyle(
                          fontSize: 12,
                          color: Color(0xFF64748B),
                        ),
                      ),
                    ],
                  ),
                ),
                OutlinedButton.icon(
                  onPressed: usbScanning ? null : onScan,
                  icon: usbScanning
                      ? const SizedBox(
                          width: 14,
                          height: 14,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                          ),
                        )
                      : const Icon(Icons.refresh, size: 17),
                  label: const Text('Scan'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          DiagnosticSection(
            title: 'Aircraft',
            icon: Icons.flight_outlined,
            items: const [
              DiagnosticItem(
                title: 'Flight Controller',
                subtitle: 'Aircraft controller status',
              ),
              DiagnosticItem(
                title: 'Motors & ESC',
                subtitle: 'Motor and electronic speed controller health',
              ),
              DiagnosticItem(
                title: 'Battery',
                subtitle: 'Voltage, percentage and battery status',
              ),
            ],
          ),
          const SizedBox(height: 14),
          DiagnosticSection(
            title: 'Sensors',
            icon: Icons.sensors_outlined,
            items: const [
              DiagnosticItem(
                title: 'IMU',
                subtitle: 'Gyroscope and accelerometer',
              ),
              DiagnosticItem(
                title: 'Compass',
                subtitle: 'Magnetometer and heading',
              ),
              DiagnosticItem(
                title: 'GPS / GLONASS',
                subtitle: 'Satellite positioning',
              ),
              DiagnosticItem(
                title: 'Optical Flow',
                subtitle: 'Ground movement detection',
              ),
              DiagnosticItem(
                title: 'Ultrasonic',
                subtitle: 'Low-altitude distance sensing',
              ),
              DiagnosticItem(
                title: 'Obstacle Sensors',
                subtitle: 'Obstacle detection module',
              ),
            ],
          ),
          const SizedBox(height: 14),
          DiagnosticSection(
            title: 'Gimbal',
            icon: Icons.threed_rotation,
            items: const [
              DiagnosticItem(
                title: 'Gimbal Motors',
                subtitle: 'Roll, pitch and yaw motor status',
              ),
              DiagnosticItem(
                title: 'Gimbal IMU',
                subtitle: 'Gimbal motion sensor',
              ),
              DiagnosticItem(
                title: 'Alignment',
                subtitle: 'Horizon and center alignment',
              ),
              DiagnosticItem(
                title: 'Calibration',
                subtitle: 'Non-contact calibration workflow',
              ),
            ],
          ),
          const SizedBox(height: 14),
          DiagnosticSection(
            title: 'Camera',
            icon: Icons.camera_alt_outlined,
            items: const [
              DiagnosticItem(
                title: 'Camera',
                subtitle: 'Camera communication status',
              ),
              DiagnosticItem(
                title: 'Live Stream',
                subtitle: 'Video stream availability',
              ),
              DiagnosticItem(
                title: 'SD Card',
                subtitle: 'Storage and recording status',
              ),
            ],
          ),
          if (usbDevices.isNotEmpty) ...[
            const SizedBox(height: 18),
            LuxuryCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SectionHeader(
                    title: 'Detected USB Devices',
                    subtitle: 'Raw Android USB information',
                    icon: Icons.usb,
                  ),
                  const SizedBox(height: 14),
                  ...List.generate(
                    usbDevices.length,
                    (index) {
                      final device = usbDevices[index];

                      return Container(
                        margin: const EdgeInsets.only(bottom: 10),
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF8FAFC),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              device['productName']?.toString() ??
                                  'USB Device',
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                                color: Color(0xFF111827),
                              ),
                            ),
                            const SizedBox(height: 7),
                            Text(
                              'VID: ${device['vendorId'] ?? '—'}   '
                              'PID: ${device['productId'] ?? '—'}',
                              style: const TextStyle(
                                fontSize: 11,
                                color: Color(0xFF64748B),
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Manufacturer: '
                              '${device['manufacturerName'] ?? '—'}',
                              style: const TextStyle(
                                fontSize: 11,
                                color: Color(0xFF64748B),
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

// ============================================================
// Diagnostic components
// ============================================================

class DiagnosticSection extends StatelessWidget {
  final String title;
  final IconData icon;
  final List<DiagnosticItem> items;

  const DiagnosticSection({
    super.key,
    required this.title,
    required this.icon,
    required this.items,
  });

  @override
  Widget build(BuildContext context) {
    return LuxuryCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionHeader(
            title: title,
            subtitle: 'System diagnostic module',
            icon: icon,
          ),
          const SizedBox(height: 15),
          ...items,
        ],
      ),
    );
  }
}

class DiagnosticItem extends StatelessWidget {
  final String title;
  final String subtitle;

  const DiagnosticItem({
    super.key,
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 9),
      padding: const EdgeInsets.symmetric(
        horizontal: 14,
        vertical: 13,
      ),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          const StatusDot(
            color: Color(0xFF94A3B8),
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
                    color: Color(0xFF1E293B),
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  subtitle,
                  style: const TextStyle(
                    fontSize: 11,
                    color: Color(0xFF64748B),
                  ),
                ),
              ],
            ),
          ),
          const Text(
            'Not Available',
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w700,
              color: Color(0xFF94A3B8),
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================
// Settings
// ============================================================

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return const PageContainer(
      title: 'Settings',
      subtitle: 'FaithControl configuration',
      child: Column(
        children: [
          SettingsSection(
            title: 'Flight',
            icon: Icons.flight_outlined,
            items: [
              'Flight Limits',
              'Return to Home',
              'Units',
            ],
          ),
          SizedBox(height: 14),
          SettingsSection(
            title: 'Camera & Gimbal',
            icon: Icons.camera_alt_outlined,
            items: [
              'Camera Settings',
              'Gimbal Settings',
              'Recording',
              'Phone Audio',
            ],
          ),
          SizedBox(height: 14),
          SettingsSection(
            title: 'Safety',
            icon: Icons.shield_outlined,
            items: [
              'Pre-Flight Check',
              'Warnings',
              'Emergency Settings',
            ],
          ),
          SizedBox(height: 14),
          SettingsSection(
            title: 'About',
            icon: Icons.info_outline,
            items: [
              'FaithControl',
              'Version',
              'Safety Information',
            ],
          ),
        ],
      ),
    );
  }
}

class SettingsSection extends StatelessWidget {
  final String title;
  final IconData icon;
  final List<String> items;

  const SettingsSection({
    super.key,
    required this.title,
    required this.icon,
    required this.items,
  });

  @override
  Widget build(BuildContext context) {
    return LuxuryCard(
      child: Column(
        children: [
          Row(
            children: [
              Icon(
                icon,
                size: 21,
                color: const Color(0xFF334155),
              ),
              const SizedBox(width: 12),
              Text(
                title,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF111827),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ...items.map(
            (item) => ListTile(
              contentPadding: EdgeInsets.zero,
              dense: true,
              title: Text(
                item,
                style: const TextStyle(
                  fontSize: 13,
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
// Small UI components
// ============================================================

class SectionHeader extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;

  const SectionHeader({
    super.key,
    required this.title,
    required this.subtitle,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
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
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF111827),
                ),
              ),
              const SizedBox(height: 3),
              Text(
                subtitle,
                style: const TextStyle(
                  fontSize: 11,
                  color: Color(0xFF64748B),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class InfoRow extends StatelessWidget {
  final String label;
  final String value;

  const InfoRow({
    super.key,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 11),
      child: Row(
        children: [
          Text(
            label,
            style: const TextStyle(
              color: Color(0xFF64748B),
              fontSize: 12,
            ),
          ),
          const Spacer(),
          Text(
            value,
            style: const TextStyle(
              color: Color(0xFF111827),
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class ActionCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const ActionCard({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: LuxuryCard(
        child: Row(
          children: [
            Container(
              width: 46,
              height: 46,
              decoration: BoxDecoration(
                color: const Color(0xFFEFF6FF),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(
                icon,
                color: const Color(0xFF2563EB),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF111827),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      fontSize: 11,
                      color: Color(0xFF64748B),
                    ),
                  ),
                ],
              ),
            ),
            const Icon(
              Icons.arrow_forward_ios,
              size: 14,
              color: Color(0xFF94A3B8),
            ),
          ],
        ),
      ),
    );
  }
}
