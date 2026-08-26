import 'dart:io';
import 'dart:convert';
import 'dart:async';
import '../sync/sync_connection.dart';

class NetworkHelper {
  static bool _isValidInterface(NetworkInterface iface) {
    final name = iface.name.toLowerCase();
    return !name.contains('docker') &&
        !name.contains('lo') &&
        !name.contains('veth') &&
        !name.contains('virtual') &&
        !name.contains('vmware') &&
        !name.contains('bluetooth') &&
        !name.contains('tap') &&
        !name.contains('tun') &&
        !name.contains('dummy') &&
        !name.contains('rmnet') &&
        !name.contains('ccmni') &&
        !name.contains('pdp') &&
        !name.contains('wwan') &&
        !name.contains('cellular');
  }

  static Future<List<String>> getLocalIPv4Addresses() async {
    final ips = <String>[];
    try {
      final interfaces = await NetworkInterface.list(
        includeLoopback: false,
        type: InternetAddressType.IPv4,
      );

      for (final iface in interfaces) {
        if (_isValidInterface(iface)) {
          for (final addr in iface.addresses) {
            if (addr.type == InternetAddressType.IPv4 &&
                !addr.address.startsWith('127.') &&
                !addr.address.startsWith('169.254.')) {
              ips.add(addr.address);
            }
          }
        }
      }

      if (ips.isEmpty) {
        for (final iface in interfaces) {
          for (final addr in iface.addresses) {
            if (addr.type == InternetAddressType.IPv4 &&
                !addr.address.startsWith('127.') &&
                !addr.address.startsWith('169.254.')) {
              ips.add(addr.address);
            }
          }
        }
      }
    } catch (_) {}
    return ips;
  }

  static Future<List<String>> getBroadcastAddresses() async {
    final broadcastAddresses = <String>{'255.255.255.255'};
    final localIps = await getLocalIPv4Addresses();
    for (final ip in localIps) {
      final parts = ip.split('.');
      if (parts.length == 4) {
        broadcastAddresses.add('${parts[0]}.${parts[1]}.${parts[2]}.255');
      }
    }
    return broadcastAddresses.toList();
  }
}

class CipherAuthBroadcaster {
  static const int broadcastPort = 34567;
  static const String serviceType = 'CIPHERAUTH_SYNC';
  static const String probeType = 'CIPHERAUTH_PROBE';
  RawDatagramSocket? socket;
  bool isRunning = false;
  Timer? broadcastTimer;

  Future<void> startBroadcasting(String deviceName, {String? model, String? platform}) async {
    if (isRunning) return;
    try {
      socket = await RawDatagramSocket.bind(InternetAddress.anyIPv4, 0, reuseAddress: true);
      socket?.broadcastEnabled = true;
      isRunning = true;

      broadcastTimer = Timer.periodic(const Duration(milliseconds: 1500), (_) {
        unawaited(sendAnnouncements(deviceName, model: model, platform: platform));
      });
      unawaited(sendAnnouncements(deviceName, model: model, platform: platform));
    } catch (e) {
      isRunning = false;
    }
  }

  Future<void> sendAnnouncements(String deviceName, {String? model, String? platform}) async {
    if (!isRunning || socket == null) return;
    try {
      final localIps = await NetworkHelper.getLocalIPv4Addresses();
      final broadcastAddresses = await NetworkHelper.getBroadcastAddresses();
      final primaryIp = localIps.isNotEmpty ? localIps.first : '127.0.0.1';

      final message = {
        'type': serviceType,
        'device_name': deviceName,
        'model': model ?? '',
        'platform': platform ?? '',
        'ip': primaryIp,
        'timestamp': DateTime.now().millisecondsSinceEpoch / 1000,
      };
      final encoded = utf8.encode(jsonEncode(message));

      for (final bcastIp in broadcastAddresses) {
        try {
          socket?.send(encoded, InternetAddress(bcastIp), broadcastPort);
        } catch (_) {}
      }
    } catch (_) {}
  }

  void stopBroadcasting() {
    if (!isRunning) return;
    broadcastTimer?.cancel();
    broadcastTimer = null;
    socket?.close();
    socket = null;
    isRunning = false;
  }

  Future<String> getLocalIP() async {
    final ips = await NetworkHelper.getLocalIPv4Addresses();
    return ips.isNotEmpty ? ips.first : '127.0.0.1';
  }
}

class CipherAuthDiscovery {
  static const int broadcastPort = 34567;
  static const String serviceType = 'CIPHERAUTH_SYNC';
  static const String probeType = 'CIPHERAUTH_PROBE';
  static const int discoveryTimeoutSeconds = 3;

  static Future<List<Map<String, dynamic>>> discoverDevices({
    String? excludeDeviceName,
  }) async {
    final localIps = await NetworkHelper.getLocalIPv4Addresses();

    final results = await Future.wait([
      performDiscovery(localIps: localIps, excludeDeviceName: excludeDeviceName),
      scanNetworkRange(localIps: localIps, excludeDeviceName: excludeDeviceName),
    ]);

    final Map<String, Map<String, dynamic>> combined = {};
    for (final list in results) {
      for (final dev in list) {
        final ip = dev['ip'] as String?;
        if (ip != null && ip.isNotEmpty) {
          if (!localIps.contains(ip)) {
            combined[ip] = dev;
          }
        }
      }
    }

    return combined.values.toList();
  }

  static Future<List<Map<String, dynamic>>> performDiscovery({required List<String> localIps, String? excludeDeviceName}) async {
    final devices = <String, Map<String, dynamic>>{};

    try {
      final socket = await RawDatagramSocket.bind(
        InternetAddress.anyIPv4,
        broadcastPort,
        reuseAddress: true,
      );
      socket.broadcastEnabled = true;
      socket.readEventsEnabled = true;

      unawaited(sendDiscoveryProbes(socket, excludeDeviceName));

      final completer = Completer<void>();
      final subscription = socket.asBroadcastStream().listen(
        (RawSocketEvent event) {
          if (event == RawSocketEvent.read) {
            final datagram = socket.receive();
            if (datagram == null) return;

            try {
              final message = jsonDecode(utf8.decode(datagram.data));

              if (message['type'] == serviceType) {
                final deviceName = message['device_name'] ?? 'Unknown Device';
                final deviceIp = datagram.address.address;

                if (localIps.contains(deviceIp)) {
                  return;
                }

                devices[deviceIp] = {
                  'name': deviceName,
                  'ip': deviceIp,
                  'model': message['model'] ?? '',
                  'platform': message['platform'] ?? '',
                  'timestamp': message['timestamp'] ?? 0,
                };
              }
            } catch (_) {}
          }
        },
        onDone: () {
          if (!completer.isCompleted) {
            completer.complete();
          }
        },
      );

      await completer.future
          .timeout(const Duration(seconds: discoveryTimeoutSeconds))
          .catchError((e) {});

      await subscription.cancel();
      socket.close();
      return devices.values.toList();
    } catch (e) {
      return [];
    }
  }

  static Future<void> sendDiscoveryProbes(
    RawDatagramSocket socket,
    String? myDeviceName,
  ) async {
    try {
      final broadcastAddresses = await NetworkHelper.getBroadcastAddresses();
      final probeMsg = utf8.encode(
        jsonEncode({
          'type': probeType,
          'device_name': myDeviceName ?? '',
          'timestamp': DateTime.now().millisecondsSinceEpoch / 1000,
        }),
      );

      for (final bcastIp in broadcastAddresses) {
        try {
          socket.send(probeMsg, InternetAddress(bcastIp), broadcastPort);
        } catch (_) {}
      }
    } catch (_) {}
  }

  static Future<List<Map<String, dynamic>>> scanNetworkRange({
    required List<String> localIps,
    String? excludeDeviceName,
  }) async {
    final devices = <String, Map<String, dynamic>>{};

    try {
      if (localIps.isEmpty) return [];

      final prefixes = <String>{};
      for (final localIP in localIps) {
        final parts = localIP.split('.');
        if (parts.length == 4) {
          prefixes.add('${parts[0]}.${parts[1]}.${parts[2]}');
        }
      }

      for (final networkPrefix in prefixes) {
        final allIps = <String>[];
        for (int i = 1; i <= 254; i++) {
          final ip = '$networkPrefix.$i';
          if (!localIps.contains(ip)) {
            allIps.add(ip);
          }
        }

        const batchSize = 32;
        for (int i = 0; i < allIps.length; i += batchSize) {
          final end = (i + batchSize < allIps.length) ? i + batchSize : allIps.length;
          final batch = allIps.sublist(i, end);
          await Future.wait(
            batch.map((ip) => probeDeviceIP(ip, devices, localIps)),
            eagerError: false,
          ).timeout(const Duration(milliseconds: 600)).catchError((_) => <void>[]);
        }
      }

      return devices.values.toList();
    } catch (e) {
      return [];
    }
  }

  static Future<void> probeDeviceIP(
    String ip,
    Map<String, Map<String, dynamic>> devices,
    List<String> localIps,
  ) async {
    if (localIps.contains(ip)) return;
    Socket? socket;
    try {
      socket = await Socket.connect(
        ip,
        SyncConnection.syncPort,
        timeout: const Duration(milliseconds: 350),
      );

      final req = jsonEncode({'type': 'DEVICE_INFO'});
      socket.write('$req\n');
      await socket.flush();

      final completer = Completer<Map<String, String>?>();
      final buffer = <int>[];

      final sub = socket.listen(
        (data) {
          buffer.addAll(data);
          if (buffer.contains(10)) {
            final idx = buffer.indexOf(10);
            final line = utf8.decode(buffer.sublist(0, idx)).trim();
            if (!completer.isCompleted) {
              try {
                final json = jsonDecode(line);
                if (json['type'] == 'DEVICE_INFO_RES') {
                  completer.complete({'name': (json['deviceName'] as String?) ?? '', 'model': (json['model'] as String?) ?? '', 'platform': (json['platform'] as String?) ?? ''});
                  return;
                }
              } catch (_) {}
              completer.complete(null);
            }
          }
        },
        onError: (_) {
          if (!completer.isCompleted) completer.complete(null);
        },
        onDone: () {
          if (!completer.isCompleted) completer.complete(null);
        },
      );

      final remoteInfo = await completer.future
          .timeout(const Duration(milliseconds: 400), onTimeout: () => null);
      await sub.cancel();

      final rawName = remoteInfo?['name'];
      final finalName = (rawName != null && rawName.trim().isNotEmpty)
          ? rawName.trim()
          : 'CipherAuth Device ($ip)';

      devices[ip] = {
        'name': finalName,
        'ip': ip,
        'model': remoteInfo?['model'] ?? '',
        'platform': remoteInfo?['platform'] ?? '',
        'timestamp': DateTime.now().millisecondsSinceEpoch / 1000,
      };
    } catch (_) {
      //
    } finally {
      try {
        socket?.destroy();
      } catch (_) {}
    }
  }
}
