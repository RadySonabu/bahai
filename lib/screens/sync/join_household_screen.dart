import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme/app_theme.dart';
import '../../data/models/sync/device_info.dart';
import '../../providers/lan_sync_provider.dart';

/// Allows a device to join an existing household by selecting a host device
/// from the local network and requesting the household token.
class JoinHouseholdScreen extends ConsumerStatefulWidget {
  const JoinHouseholdScreen({super.key});

  @override
  ConsumerState<JoinHouseholdScreen> createState() =>
      _JoinHouseholdScreenState();
}

class _JoinHouseholdScreenState
    extends ConsumerState<JoinHouseholdScreen> {
  String? _status;
  bool _requesting = false;

  @override
  Widget build(BuildContext context) {
    final peersAsync = ref.watch(activePeersProvider);

    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        title: const Text('Join Household'),
        leading: const BackButton(),
      ),
      body: Column(
        children: [
          // Explainer
          Container(
            margin: const EdgeInsets.all(16),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppTheme.primary.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Row(
              children: [
                Icon(Icons.info_outline,
                    color: AppTheme.primary, size: 20),
                SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Select a device on the same Wi-Fi network. '
                    'The host device must approve your request.',
                    style: TextStyle(
                        fontSize: 13, color: AppTheme.textSecondary),
                  ),
                ),
              ],
            ),
          ),

          // Status message
          if (_status != null)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.amber.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(_status!,
                    style: const TextStyle(
                        fontSize: 13,
                        color: AppTheme.textPrimary)),
              ),
            ),

          const SizedBox(height: 8),

          Expanded(
            child: peersAsync.when(
              data: (peers) {
                final selfId = ref.read(syncRepoProvider).deviceId;
                final others =
                    peers.where((p) => p.deviceId != selfId).toList();
                if (others.isEmpty) {
                  return const Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.wifi_find,
                            size: 48, color: AppTheme.textSecondary),
                        SizedBox(height: 12),
                        Text('Searching for HomeStock devices…',
                            style: TextStyle(
                                fontSize: 14,
                                color: AppTheme.textSecondary)),
                        SizedBox(height: 6),
                        Text(
                            'Make sure the host device is on the same Wi-Fi',
                            style: TextStyle(
                                fontSize: 12,
                                color: AppTheme.textSecondary)),
                      ],
                    ),
                  );
                }
                return ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: others.length,
                  separatorBuilder: (ctx, i) => const SizedBox(height: 10),
                  itemBuilder: (_, i) => _DeviceCard(
                    peer: others[i],
                    requesting: _requesting,
                    onTap: () => _sendPairRequest(others[i]),
                  ),
                );
              },
              loading: () =>
                  const Center(child: CircularProgressIndicator()),
              error: (e, _) =>
                  Center(child: Text('Discovery error: $e')),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _sendPairRequest(DeviceInfo peer) async {
    if (_requesting) return;
    setState(() {
      _requesting = true;
      _status = 'Sending request to ${peer.deviceName}…';
    });

    try {
      final repo = ref.read(syncRepoProvider);
      final client = HttpClient()
        ..connectionTimeout = const Duration(seconds: 10);
      final req = await client.postUrl(
          Uri.parse('http://${peer.ipAddress}:${peer.port}/sync/pair'));
      req.headers.set(
          HttpHeaders.contentTypeHeader, 'application/json');
      req.write(jsonEncode({
        'deviceId': repo.deviceId,
        'deviceName': repo.deviceName,
      }));
      final resp = await req.close();
      client.close();

      if (resp.statusCode == 200) {
        setState(() =>
            _status = 'Request sent. Waiting for ${peer.deviceName} to accept…');

        // Wait for the household token to arrive via POST /sync/push
        // The host will POST the full data set to our server once accepted.
        // We poll our own householdToken for up to 60 seconds.
        bool accepted = false;
        for (int i = 0; i < 12; i++) {
          await Future.delayed(const Duration(seconds: 5));
          if (repo.hasHouseholdToken) {
            accepted = true;
            break;
          }
        }
        if (accepted && mounted) {
          setState(() => _status = '✓ Joined! Syncing data…');
          await Future.delayed(const Duration(seconds: 2));
          if (mounted) context.pop();
        } else if (mounted) {
          setState(() =>
              _status = 'Request timed out or was rejected.');
        }
      } else {
        setState(() => _status = 'Request failed (${resp.statusCode}).');
      }
    } catch (e) {
      setState(() => _status = 'Error: $e');
    } finally {
      setState(() => _requesting = false);
    }
  }
}

class _DeviceCard extends StatelessWidget {
  final DeviceInfo peer;
  final bool requesting;
  final VoidCallback onTap;
  const _DeviceCard({
    required this.peer,
    required this.requesting,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: requesting ? null : onTap,
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppTheme.surface,
            borderRadius: BorderRadius.circular(14),
            boxShadow: const [
              BoxShadow(
                  color: Color(0x0A000000),
                  blurRadius: 6,
                  offset: Offset(0, 2)),
            ],
          ),
          child: Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: AppTheme.primary.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(_platformIcon(peer.platform),
                    color: AppTheme.primary, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(peer.deviceName,
                        style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.textPrimary)),
                    Text(
                      '${peer.platform} · ${peer.ipAddress}',
                      style: const TextStyle(
                          fontSize: 11,
                          color: AppTheme.textSecondary),
                    ),
                  ],
                ),
              ),
              if (requesting)
                const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2))
              else
                const Icon(Icons.chevron_right,
                    color: AppTheme.textSecondary),
            ],
          ),
        ),
      );

  IconData _platformIcon(String platform) => switch (platform) {
        'android' => Icons.android,
        'iOS' => Icons.apple,
        _ => Icons.devices,
      };
}
