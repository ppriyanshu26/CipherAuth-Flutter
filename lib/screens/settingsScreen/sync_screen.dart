import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'dart:io';
import 'package:shared_preferences/shared_preferences.dart';
import '../../utils/services/sync_service.dart';
import '../../utils/sync/sync_connection.dart';
import '../../utils/sync/device_helper.dart';
import '../../utils/crypto/totp_store.dart';
import '../../utils/crypto/password_store.dart';
import '../../utils/crypto/runtime_key.dart';
import '../../widgets/app_snackbars.dart';

class SyncScreen extends StatefulWidget {
  const SyncScreen({super.key});

  @override
  State<SyncScreen> createState() => SyncScreenState();
}

class SyncScreenState extends State<SyncScreen> {
  static const String deviceNamePrefsKey = 'sync_device_name';
  late CipherAuthBroadcaster broadcaster;
  List<Map<String, dynamic>> discoveredDevices = [];
  bool isDiscovering = false;
  late String deviceName;
  final TextEditingController deviceNameController = TextEditingController();
  List<Map<String, String>> localTotps = [];
  List<Map<String, String>> localPasswords = [];
  List<Map<String, String>> localPasswordRecycleBin = [];
  List<Map<String, String>> localTotpRecycleBin = [];
  DeviceSummary? myDeviceInfo;
  String myLocalIp = '';

  @override
  void initState() {
    super.initState();
    broadcaster = CipherAuthBroadcaster();
    loadDeviceInfo();
    initializeDeviceName();
  }

  Future<void> loadDeviceInfo() async {
    final summary = await DeviceHelper.getDeviceSummary();
    final ips = await NetworkHelper.getLocalIPv4Addresses();
    if (!mounted) return;
    setState(() {
      myDeviceInfo = summary;
      myLocalIp = ips.isNotEmpty ? ips.first : 'Unavailable';
    });
    if (broadcaster.isRunning) {
      try {
        broadcaster.stopBroadcasting();
      } catch (_) {}
      broadcaster.startBroadcasting(
        deviceName,
        model: summary.model,
        platform: summary.platform,
      );
    }
  }

  String getDefaultDeviceName() {
    if (kIsWeb) return 'CipherAuth Web';
    if (Platform.isAndroid) return 'CipherAuth Android';
    if (Platform.isWindows) return 'CipherAuth Windows';
    if (Platform.isIOS) return 'CipherAuth iOS';
    if (Platform.isMacOS) return 'CipherAuth macOS';
    if (Platform.isLinux) return 'CipherAuth Linux';
    return 'CipherAuth Device';
  }

  Future<void> initializeDeviceName() async {
    final prefs = await SharedPreferences.getInstance();
    final savedName = prefs.getString(deviceNamePrefsKey)?.trim();
    final initialName = savedName == null || savedName.isEmpty ? getDefaultDeviceName() : savedName;

    if (!mounted) return;
    setState(() {
      deviceName = initialName;
      deviceNameController.text = initialName;
    });

    await loadLocalData();
    if (!mounted) return;

    startListeningAsServer();
    scanForDevices();
  }

  Future<void> loadLocalData() async {
    localTotps = await TotpStore.load();
    localPasswords = await PasswordStore.load();
    localPasswordRecycleBin = await PasswordStore.getRecycleBin(
      purgeExpired: true,
    );
    localTotpRecycleBin = await TotpStore.getRecycleBin(purgeExpired: true);
  }

  Future<void> saveDeviceName() async {
    final updatedName = deviceNameController.text.trim();
    if (updatedName.isEmpty) return;

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(deviceNamePrefsKey, updatedName);
    if (!mounted) return;

    setState(() {
      deviceName = updatedName;
      deviceNameController.text = updatedName;
      deviceNameController.selection = TextSelection.collapsed(
        offset: updatedName.length,
      );
    });

    try {
      broadcaster.stopBroadcasting();
    } catch (_) {}

    await broadcaster.startBroadcasting(deviceName, model: myDeviceInfo?.model, platform: myDeviceInfo?.platform);
    if (!mounted) return;
    AppSnackBars.showCustomSnackBar(context: context, message: 'Device name updated', textColor: Colors.green);
    await scanForDevices();
  }

  void startListeningAsServer() {
    final masterPass = RuntimeKey.rawPassword ?? '';
    if (masterPass.isEmpty) return;

    SyncConnection.startListening(
      masterPass,
      () => localTotps,
      () => localPasswords,
      () => localPasswordRecycleBin,
      () => localTotpRecycleBin,
      (mergedTotps, mergedPasswords, peerName) async {
        await loadLocalData();
        if (mounted) {
          AppSnackBars.showCustomSnackBar(context: context, message: 'Sync successful', textColor: Colors.greenAccent.shade700);
        }
      },
      getDeviceName: () => deviceName,
      getDeviceInfo: () => {
        'model': myDeviceInfo?.model ?? '',
        'platform': myDeviceInfo?.platform ?? '',
      },
    );
    broadcaster.startBroadcasting(deviceName, model: myDeviceInfo?.model, platform: myDeviceInfo?.platform);
  }

  Future<void> scanForDevices() async {
    setState(() => isDiscovering = true);
    loadDeviceInfo();
    final devices = await CipherAuthDiscovery.discoverDevices(
      excludeDeviceName: deviceName,
    );
    if (mounted) {
      setState(() {
        discoveredDevices = devices;
        isDiscovering = false;
      });
    }
  }

  Future<void> connectToDevice(String ip, String name) async {
    final masterPass = RuntimeKey.rawPassword ?? '';
    if (masterPass.isEmpty) return;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => const Center(child: CircularProgressIndicator()),
    );

    try {
      await SyncConnection.sendSyncAndMerge( ip, masterPass, localTotps, localPasswords, localPasswordRecycleBin, localTotpRecycleBin, deviceName);
      await loadLocalData();

      if (!mounted) return;
      Navigator.pop(context);
      AppSnackBars.showCustomSnackBar(context: context, message: 'Sync successful', textColor: Colors.greenAccent.shade700);
    } catch (e) {
      if (!mounted) return;
      Navigator.pop(context);

      final errorMsg = e is FormatException && e.message.contains('password mismatch')
          ? 'Password mismatch'
          : 'Sync failed';
      AppSnackBars.showCustomSnackBar(context: context, message: errorMsg, textColor: Colors.red);
    }
  }

  Widget buildInfoChip(IconData icon, String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(
          color: Theme.of(context).colorScheme.outlineVariant.withValues(alpha: 0.5),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: Theme.of(context).colorScheme.onSurfaceVariant),
          const SizedBox(width: 5),
          Text(
            label,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w500,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    try {
      broadcaster.stopBroadcasting();
    } catch (_) {}
    SyncConnection.stopListening();
    deviceNameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Device Sync'), scrolledUnderElevation: 0,
        actions: [IconButton(icon: const Icon(Icons.refresh), tooltip: 'Refresh Devices', onPressed: scanForDevices)],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600),
          child: Column(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                margin: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.primaryContainer.withValues(alpha: 0.3),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.5)),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.info_outline, color: Theme.of(context).colorScheme.primary, size: 20),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text('Sync is now compatible only with CipherAuth version 8 or later.\nDevices must be on the same Wi-Fi.\nPlease disable any VPNs or services that change your IP address.',
                        style: TextStyle(fontSize: 13, color: Theme.of(context).colorScheme.onSurface),
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(16),
                child: TextField(
                  controller: deviceNameController,
                  textInputAction: TextInputAction.done,
                  decoration: InputDecoration(
                    labelText: 'This Device Name',
                    border: const OutlineInputBorder(),
                    suffixIcon: IconButton(icon: const Icon(Icons.check), onPressed: saveDeviceName, tooltip: 'Save Device Name'),
                  ),
                  onSubmitted: (_) => saveDeviceName(),
                ),
              ),
              Container(
                margin: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.surfaceContainerHighest.withValues(alpha: 0.35),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: Theme.of(context).colorScheme.outlineVariant.withValues(alpha: 0.5)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(myDeviceInfo?.icon ?? Icons.devices, size: 15, color: Theme.of(context).colorScheme.primary),
                        const SizedBox(width: 6),
                        Text('This Device', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, letterSpacing: 0.3, color: Theme.of(context).colorScheme.primary)),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: [
                        buildInfoChip(Icons.devices_other, myDeviceInfo?.model ?? 'Detecting model...'),
                        buildInfoChip(Icons.memory, myDeviceInfo?.platform ?? 'Detecting OS...'),
                        buildInfoChip(Icons.wifi, myLocalIp.isNotEmpty ? myLocalIp : 'Detecting IP...'),
                      ],
                    ),
                  ],
                ),
              ),
              const Divider(height: 1),
              Expanded(
                child: isDiscovering
                    ? const Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            CircularProgressIndicator(),
                            SizedBox(height: 16),
                            Text('Searching for devices on network...'),
                          ],
                        ),
                      )
                    : discoveredDevices.isEmpty
                    ? Center(
                        child: Text('No devices found on local network.\nEnsure both devices are on the same Wi-Fi.',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: Theme.of(context).colorScheme.outline),
                        ),
                      )
                    : ListView.builder(
                        itemCount: discoveredDevices.length,
                        itemBuilder: (context, index) {
                          final device = discoveredDevices[index];
                          final platform = (device['platform'] as String?)?.trim() ?? '';
                          final model = (device['model'] as String?)?.trim() ?? '';
                          final ip = (device['ip'] as String?)?.trim() ?? 'Unknown IP';

                          final subtitleParts = [
                            if (model.isNotEmpty) model,
                            if (platform.isNotEmpty) platform,
                            ip,
                          ];

                          final icon = DeviceHelper.getIconForPlatform(platform.isNotEmpty ? platform : device['name']);

                          return Card(
                            margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                            child: ListTile(
                              leading: CircleAvatar(
                                backgroundColor: Theme.of(context).colorScheme.primaryContainer,
                                child: Icon(icon, color: Theme.of(context).colorScheme.onPrimaryContainer),
                              ),
                              title: Text(device['name'] ?? 'Unknown Device', style: const TextStyle(fontWeight: FontWeight.bold)),
                              subtitle: Text(subtitleParts.join(' • ')),
                              trailing: ElevatedButton.icon(
                                onPressed: () => connectToDevice(ip, device['name'] ?? 'Unknown'),
                                icon: const Icon(Icons.sync),
                                label: const Text('Sync'),
                              ),
                            ),
                          );
                        },
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
