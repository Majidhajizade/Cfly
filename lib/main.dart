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
        brightness: Brightness.dark,
        scaffoldBackgroundColor: const Color(0xFF090D12),
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF00C8FF),
          brightness: Brightness.dark,
        ),
        useMaterial3: true,
      ),
      home: const FaithControlHome(),
    );
  }
}

class NativeUsb {
  static const MethodChannel _channel =
      MethodChannel('faithcontrol/usb');

  static Future<List<Map<String, dynamic>>> devices() async {
    final result = await _channel.invokeMethod('getUsbDevices');

    if (result == null) return [];

    final list = jsonDecode(result.toString()) as List;

    return list
        .map((e) => Map<String, dynamic>.from(e))
        .toList();
  }

  static Future<String> requestPermission(int index) async {
    final result = await _channel.invokeMethod(
      'requestUsbPermission',
      {'index': index},
    );

    return result?.toString() ?? 'unknown';
  }
}

class FaithControlHome extends StatefulWidget {
  const FaithControlHome({super.key});

  @override
  State<FaithControlHome> createState() => _FaithControlHomeState();
}

class _FaithControlHomeState extends State<FaithControlHome> {
  bool scanning = false;
  List<Map<String, dynamic>> usbDevices = [];

  Future<void> scanUsb() async {
    setState(() => scanning = true);

    try {
      final devices = await NativeUsb.devices();

      if (!mounted) return;

      setState(() {
        usbDevices = devices;
        scanning = false;
      });

      if (devices.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('هیچ دستگاه USB شناسایی نشد'),
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              '${devices.length} دستگاه USB شناسایی شد',
            ),
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;

      setState(() => scanning = false);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('خطای USB: $e'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final connected = usbDevices.isNotEmpty;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(
          title: const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'FaithControl',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                ),
              ),
              Text(
                'C-FLY Faith 2 Pro',
                style: TextStyle(
                  fontSize: 11,
                  color: Colors.white54,
                ),
              ),
            ],
          ),
          actions: [
            IconButton(
              tooltip: 'تنظیمات',
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const SettingsPage(),
                  ),
                );
              },
              icon: const Icon(Icons.settings_outlined),
            ),
          ],
        ),
        body: SafeArea(
          child: RefreshIndicator(
            onRefresh: scanUsb,
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                _ConnectionCard(
                  connected: connected,
                  scanning: scanning,
                  onConnect: scanUsb,
                ),

                const SizedBox(height: 20),

                const Text(
                  'وضعیت سیستم',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                  ),
                ),

                const SizedBox(height: 10),

                GridView.count(
                  crossAxisCount: 2,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  crossAxisSpacing: 10,
                  mainAxisSpacing: 10,
                  childAspectRatio: 1.55,
                  children: [
                    _StatusCard(
                      icon: Icons.flight,
                      title: 'پهپاد',
                      value: connected ? 'USB شناسایی شد' : 'قطع',
                      color: connected
                          ? Colors.greenAccent
                          : Colors.redAccent,
                    ),
                    _StatusCard(
                      icon: Icons.settings_remote,
                      title: 'ریموت',
                      value: connected ? 'شناسایی شد' : 'قطع',
                      color: connected
                          ? Colors.greenAccent
                          : Colors.orangeAccent,
                    ),
                    const _StatusCard(
                      icon: Icons.satellite_alt,
                      title: 'GPS',
                      value: '--',
                      color: Colors.blueAccent,
                    ),
                    const _StatusCard(
                      icon: Icons.battery_full,
                      title: 'باتری',
                      value: '--%',
                      color: Colors.greenAccent,
                    ),
                  ],
                ),

                const SizedBox(height: 20),

                const Text(
                  'ابزارها',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                  ),
                ),

                const SizedBox(height: 10),

                _ToolButton(
                  icon: Icons.build_outlined,
                  title: 'Diagnostics',
                  subtitle: 'بررسی USB و وضعیت ارتباط',
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => DiagnosticsPage(
                          devices: usbDevices,
                        ),
                      ),
                    );
                  },
                ),

                _ToolButton(
                  icon: Icons.data_object,
                  title: 'Raw Data',
                  subtitle: 'داده‌های خام ارتباطی',
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => RawDataPage(
                          devices: usbDevices,
                        ),
                      ),
                    );
                  },
                ),

                _ToolButton(
                  icon: Icons.receipt_long_outlined,
                  title: 'Communication Log',
                  subtitle: 'ثبت رویدادهای ارتباطی',
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const LogsPage(),
                      ),
                    );
                  },
                ),

                _ToolButton(
                  icon: Icons.gamepad_outlined,
                  title: 'Controller',
                  subtitle: 'کنترل پرواز — فعلاً غیرفعال',
                  enabled: false,
                  onTap: () {},
                ),

                const SizedBox(height: 18),

                if (usbDevices.isNotEmpty)
                  ...usbDevices.asMap().entries.map(
                    (entry) {
                      final index = entry.key;
                      final device = entry.value;

                      return Card(
                        color: const Color(0xFF10161E),
                        child: ListTile(
                          leading: const Icon(
                            Icons.usb,
                            color: Color(0xFF00C8FF),
                          ),
                          title: Text(
                            device['productName']?.toString() ??
                                'USB Device',
                          ),
                          subtitle: Text(
                            'VID: ${device['vendorId']}  '
                            'PID: ${device['productId']}',
                          ),
                          trailing: IconButton(
                            icon: const Icon(Icons.link),
                            onPressed: () async {
                              final result =
                                  await NativeUsb.requestPermission(index);

                              if (!mounted) return;

                              ScaffoldMessenger.of(context)
                                  .showSnackBar(
                                SnackBar(
                                  content: Text(result),
                                ),
                              );
                            },
                          ),
                        ),
                      );
                    },
                  ),

                const SizedBox(height: 12),

                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: const Color(0xFF10161E),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: Colors.white.withOpacity(.06),
                    ),
                  ),
                  child: const Row(
                    children: [
                      Icon(
                        Icons.shield_outlined,
                        color: Colors.greenAccent,
                      ),
                      SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'حالت ایمن فعال است؛ هیچ فرمان پروازی ارسال نمی‌شود.',
                          style: TextStyle(
                            color: Colors.white70,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ConnectionCard extends StatelessWidget {
  final bool connected;
  final bool scanning;
  final VoidCallback onConnect;

  const _ConnectionCard({
    required this.connected,
    required this.scanning,
    required this.onConnect,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [
            Color(0xFF101C28),
            Color(0xFF0C1219),
          ],
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: Colors.white.withOpacity(.07),
        ),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: connected
                      ? Colors.greenAccent.withOpacity(.12)
                      : Colors.redAccent.withOpacity(.12),
                ),
                child: Icon(
                  connected ? Icons.usb : Icons.usb_off,
                  color: connected
                      ? Colors.greenAccent
                      : Colors.redAccent,
                  size: 27,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'اتصال USB',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      connected
                          ? 'دستگاه USB شناسایی شد'
                          : 'در انتظار اتصال',
                      style: const TextStyle(
                        color: Colors.white54,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              Text(
                connected ? 'متصل' : 'قطع',
                style: TextStyle(
                  color: connected
                      ? Colors.greenAccent
                      : Colors.redAccent,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          SizedBox(
            width: double.infinity,
            height: 48,
            child: FilledButton.icon(
              onPressed: scanning ? null : onConnect,
              icon: scanning
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                      ),
                    )
                  : const Icon(Icons.search),
              label: Text(
                scanning ? 'در حال بررسی...' : 'بررسی اتصال',
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _StatusCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String value;
  final Color color;

  const _StatusCard({
    required this.icon,
    required this.title,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFF10161E),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: Colors.white.withOpacity(.05),
        ),
      ),
      child: Row(
        children: [
          Icon(icon, color: color, size: 25),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: Colors.white54,
                    fontSize: 11,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  value,
                  style: TextStyle(
                    color: color,
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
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

class _ToolButton extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final bool enabled;

  const _ToolButton({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.enabled = true,
  });

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: enabled ? 1 : .4,
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        child: Material(
          color: const Color(0xFF10161E),
          borderRadius: BorderRadius.circular(15),
          child: InkWell(
            onTap: enabled ? onTap : null,
            borderRadius: BorderRadius.circular(15),
            child: Padding(
              padding: const EdgeInsets.all(15),
              child: Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: const Color(0xFF17232F),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      icon,
                      color: const Color(0xFF00C8FF),
                    ),
                  ),
                  const SizedBox(width: 13),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          subtitle,
                          style: const TextStyle(
                            color: Colors.white54,
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Icon(
                    Icons.chevron_left,
                    color: Colors.white38,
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

class DiagnosticsPage extends StatelessWidget {
  final List<Map<String, dynamic>> devices;

  const DiagnosticsPage({
    super.key,
    required this.devices,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Diagnostics')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _DiagnosticRow(
            title: 'USB',
            value: devices.isEmpty ? 'هیچ دستگاهی' : 'دستگاه شناسایی شد',
            ok: devices.isNotEmpty,
          ),
          const _DiagnosticRow(
            title: 'Telemetry',
            value: 'در انتظار پروتکل',
            ok: false,
          ),
          const _DiagnosticRow(
            title: 'Gimbal',
            value: 'در انتظار ارتباط',
            ok: false,
          ),
          const _DiagnosticRow(
            title: 'Flight Control',
            value: 'غیرفعال — حالت ایمن',
            ok: true,
          ),
          const SizedBox(height: 20),
          Text(
            'دستگاه‌های USB: ${devices.length}',
            style: const TextStyle(
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }
}

class _DiagnosticRow extends StatelessWidget {
  final String title;
  final String value;
  final bool ok;

  const _DiagnosticRow({
    required this.title,
    required this.value,
    required this.ok,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      color: const Color(0xFF10161E),
      child: ListTile(
        leading: Icon(
          ok ? Icons.check_circle : Icons.info_outline,
          color: ok ? Colors.greenAccent : Colors.orangeAccent,
        ),
        title: Text(title),
        subtitle: Text(value),
      ),
    );
  }
}

class RawDataPage extends StatelessWidget {
  final List<Map<String, dynamic>> devices;

  const RawDataPage({
    super.key,
    required this.devices,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Raw Data')),
      body: Center(
        child: Text(
          devices.isEmpty
              ? 'هنوز دستگاه USB شناسایی نشده است.'
              : 'دستگاه شناسایی شد.\nدریافت Packet در مرحله بعد فعال می‌شود.',
          textAlign: TextAlign.center,
        ),
      ),
    );
  }
}

class LogsPage extends StatelessWidget {
  const LogsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Communication Log')),
      body: const Center(
        child: Text(
          'ثبت Packetها در مرحله بعد فعال می‌شود.',
        ),
      ),
    );
  }
}

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: const [
          ListTile(
            leading: Icon(Icons.info_outline),
            title: Text('FaithControl'),
            subtitle: Text('نسخه 0.1 — Diagnostics'),
          ),
          ListTile(
            leading: Icon(Icons.security_outlined),
            title: Text('Safety Mode'),
            subtitle: Text('فعال — بدون فرمان پروازی'),
          ),
          ListTile(
            leading: Icon(Icons.usb),
            title: Text('USB'),
            subtitle: Text('Android USB Host'),
          ),
        ],
      ),
    );
  }
}
