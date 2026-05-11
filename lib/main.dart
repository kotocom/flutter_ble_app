import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:grpc/grpc.dart';
import 'package:multicast_dns/multicast_dns.dart';
import 'src/generated/switch.pbgrpc.dart';

const String kDefaultHost   = '0.0.0.0';
const int    kServerPort    = 50051;
const String kMdnsName   = '_grpc._tcp.local';
const String kMdnsService      = 'bt-switch._grpc._tcp.local';

// ── Log ───────────────────────────────────────────────────────────────────────

enum _L { info, ok, err }

class _Entry {
  final _L     level;
  final String msg;
  final DateTime time;
  _Entry(this.level, this.msg) : time = DateTime.now();
}

// ── IPv4 validator ────────────────────────────────────────────────────────────

bool _isValidIpv4(String s) {
  final parts = s.split('.');
  if (parts.length != 4) return false;
  for (final p in parts) {
    final n = int.tryParse(p);
    if (n == null || n < 0 || n > 255) return false;
    if (p.length > 1 && p.startsWith('0')) return false;
  }
  return true;
}

// ── App ───────────────────────────────────────────────────────────────────────

void main() => runApp(const SwitchApp());

class SwitchApp extends StatelessWidget {
  const SwitchApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'BT Switch',
    debugShowCheckedModeBanner: false,
    theme: ThemeData.dark(useMaterial3: true).copyWith(
      scaffoldBackgroundColor: const Color(0xFF0A0A0A),
    ),
    home: const SwitchScreen(),
  );
}

// ── Screen ────────────────────────────────────────────────────────────────────

class SwitchScreen extends StatefulWidget {
  const SwitchScreen({super.key});
  @override
  State<SwitchScreen> createState() => _SwitchScreenState();
}

class _SwitchScreenState extends State<SwitchScreen> {
  bool _state = false;
  bool _busy  = false;

  // IP field
  late final TextEditingController _ipCtrl;
  String  _activeHost    = kDefaultHost;  // host currently in use by gRPC
  String? _mdnsHost;                      // last mDNS-discovered host
  bool    _userEditedIp  = false;         // true once user touches the field
  bool    _ipFieldError  = false;

  ClientChannel? _channel;
  SwitchClient?  _stub;

  // mDNS
  MDnsClient? _mdns;
  bool        _mdnsRunning = false;

  final _logs   = <_Entry>[];
  final _scroll = ScrollController();

  // ── Lifecycle ─────────────────────────────────────────────────────────────

  @override
  void initState() {
    super.initState();
    _ipCtrl = TextEditingController(text: kDefaultHost);
    _ipCtrl.addListener(_onIpFieldChanged);
    _connect(_activeHost);
    _startMdns();
  }

  @override
  void dispose() {
    _mdns?.stop();
    _ipCtrl.dispose();
    _channel?.shutdown();
    _scroll.dispose();
    super.dispose();
  }

  // ── Logging ───────────────────────────────────────────────────────────────

  void _log(_L level, String msg) {
    debugPrint('[${level.name.toUpperCase()}] $msg');
    if (!mounted) return;
    setState(() => _logs.add(_Entry(level, msg)));
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) {
        _scroll.animateTo(
          _scroll.position.maxScrollExtent,
          duration: const Duration(milliseconds: 100),
          curve: Curves.easeOut,
        );
      }
    });
  }

  // ── IP field ──────────────────────────────────────────────────────────────

  void _onIpFieldChanged() {
    final text = _ipCtrl.text.trim();
    final valid = _isValidIpv4(text);

    // Mark user has manually touched the field (vs programmatic set)
    if (!_userEditedIp && text != kDefaultHost) {
      _userEditedIp = true;
      _log(_L.info, 'user editing IP field');
    }

    setState(() => _ipFieldError = text.isNotEmpty && !valid);
  }

  void _onIpSubmitted(String value) {
    final text = value.trim();
    if (!_isValidIpv4(text)) {
      _log(_L.err, 'invalid IPv4: "$text" — rejected');
      setState(() => _ipFieldError = true);
      return;
    }
    _log(_L.info, 'IP set by user: $text');
    _userEditedIp = true;
    _ipFieldError = false;
    _activeHost   = text;
    _connect(_activeHost);
    FocusScope.of(context).unfocus();
  }

  // Sets the IP field programmatically (mDNS discovery).
  // Only applies if user hasn't manually changed the field.
  void _setDiscoveredIp(String ip) {
    _mdnsHost = ip;
    if (!_userEditedIp) {
      _log(_L.ok, 'mDNS: applying discovered IP $ip to field');
      _ipCtrl.text = ip;
      _activeHost  = ip;
      _connect(_activeHost);
      setState(() => _ipFieldError = false);
    } else {
      _log(_L.info,
          'mDNS: found $ip but user has custom IP — not overwriting field');
    }
  }

  // ── mDNS ──────────────────────────────────────────────────────────────────

  Future<void> _startMdns() async {
    if (_mdnsRunning) return;
    _mdnsRunning = true;
    _log(_L.info, 'mDNS: starting discovery for $kMdnsName');

    _mdns?.stop();
    _mdns = MDnsClient(
      rawDatagramSocketFactory: (dynamic host, int port,
          {bool? reuseAddress, bool? reusePort, int? ttl}) {
        return RawDatagramSocket.bind(
          host, port,
          reuseAddress: true, reusePort: false, ttl: ttl ?? 255,
        );
      },
    );

    try {
      await _mdns!.start();
      _log(_L.info, 'mDNS: client started — querying PTR records');

      bool found = false;
      for (int attempt = 1; attempt <= 10 && !found; attempt++) {
        _log(_L.info, 'mDNS: attempt $attempt/10');

        await for (final PtrResourceRecord ptr in _mdns!
            .lookup<PtrResourceRecord>(
            ResourceRecordQuery.serverPointer(kMdnsName),
            timeout: const Duration(seconds: 2))) {
          _log(_L.info, 'mDNS: PTR → ${ptr.domainName}');

          await for (final SrvResourceRecord srv in _mdns!
              .lookup<SrvResourceRecord>(
              ResourceRecordQuery.service(ptr.domainName),
              timeout: const Duration(seconds: 2))) {
            _log(_L.info, 'mDNS: SRV → ${srv.target}:${srv.port}');

            await for (final IPAddressResourceRecord a in _mdns!
                .lookup<IPAddressResourceRecord>(
                ResourceRecordQuery.addressIPv4(srv.target),
                timeout: const Duration(seconds: 2))) {
              final ip = a.address.address;
              _log(_L.ok, 'mDNS: resolved → $ip:${srv.port}');
              _setDiscoveredIp(ip);
              found = true;
              break;
            }
            if (found) break;
          }
          if (found) break;
        }

        if (!found) await Future.delayed(const Duration(seconds: 2));
      }

      if (!found) _log(_L.err, 'mDNS: no server found after 10 attempts');

    } catch (e) {
      _log(_L.err, 'mDNS: error — $e');
    } finally {
      _mdns?.stop();
      _mdnsRunning = false;
      _log(_L.info, 'mDNS: stopped');
    }
  }

  // ── gRPC ──────────────────────────────────────────────────────────────────

  void _connect(String host) {
    if (!_isValidIpv4(host)) {
      _log(_L.err, 'connect: invalid IP "$host"');
      return;
    }
    _channel?.shutdown();
    _activeHost   = host;
    _userEditedIp = false; // reset — reconnect accepts mDNS again
    _log(_L.info, 'gRPC: channel → $host:$kServerPort');
    _channel = ClientChannel(
      host,
      port: kServerPort,
      options: const ChannelOptions(
        credentials: ChannelCredentials.insecure(),
        connectTimeout: Duration(seconds: 5),
      ),
    );
    _stub = SwitchClient(_channel!);
    _log(_L.ok, 'gRPC: channel ready');
  }

  void _onReconnect() {
    FocusScope.of(context).unfocus();
    //final text = _ipCtrl.text.trim();
    //if (!_isValidIpv4(text)) {
    //  _log(_L.err, 'reconnect: invalid IP "$text" — fix it first');
    //  setState(() => _ipFieldError = true);
    //  return;
    //}
    _log(_L.info, 'start mDNS and reconnect');
    //_activeHost   = text;
    //_connect(_activeHost);
    // If mDNS has a result and user just reconnected, it may apply next cycle
    //if (_mdnsHost != null && _mdnsHost != text) {
    //  _log(_L.info,
    //      'mDNS has ${ _mdnsHost} — will apply on next reconnect if field unchanged');
    //}
    // Restart mDNS scan in background
    _startMdns();
  }

  Future<void> _toggle() async {
    if (_busy || _stub == null) return;
    final next = !_state;
    setState(() => _busy = true);
    _log(_L.info, 'SetState(on=$next) → $_activeHost:$kServerPort');
    final sw = Stopwatch()..start();
    try {
      final resp = await _stub!.setState(
        SetStateRequest(on: next),
        options: CallOptions(timeout: const Duration(seconds: 5)),
      );
      sw.stop();
      _log(_L.ok,
          'SetState ← currentState=${resp.currentState}  ${sw.elapsedMilliseconds}ms');
      setState(() { _state = resp.currentState; _busy = false; });
    } on GrpcError catch (e) {
      sw.stop();
      _log(_L.err, 'gRPC ${e.code}: ${e.message}  ${sw.elapsedMilliseconds}ms');
      setState(() => _busy = false);
    } catch (e) {
      sw.stop();
      _log(_L.err, '$e  ${sw.elapsedMilliseconds}ms');
      setState(() => _busy = false);
    }
  }

  // ── UI ────────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final color = _state ? const Color(0xFF00FF88) : const Color(0xFF444455);

    return Scaffold(
      body: Column(
        children: [

          // ── Top 2/3: controls ────────────────────────────────────────────
          Expanded(
            flex: 2,
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [

                  // Power button
                  GestureDetector(
                    onTap: _busy ? null : _toggle,
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      width: 140, height: 140,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: const Color(0xFF111118),
                        border: Border.all(color: color, width: 3),
                        boxShadow: _state
                            ? [BoxShadow(color: color.withOpacity(0.4),
                            blurRadius: 40, spreadRadius: 4)]
                            : [],
                      ),
                      child: _busy
                          ? Padding(
                          padding: const EdgeInsets.all(36),
                          child: CircularProgressIndicator(
                              color: color, strokeWidth: 2))
                          : Icon(Icons.power_settings_new,
                          color: color, size: 56),
                    ),
                  ),

                  const SizedBox(height: 20),

                  // ON / OFF label
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 150),
                    child: Text(
                      _state ? 'ON' : 'OFF',
                      key: ValueKey(_state),
                      style: TextStyle(
                        color: color, fontSize: 22,
                        fontWeight: FontWeight.bold, letterSpacing: 6,
                        fontFamily: 'monospace',
                      ),
                    ),
                  ),

                  const SizedBox(height: 24),

                  // IP field + reconnect
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 40),
                    child: Row(
                      children: [
                        Expanded(
                          child: SizedBox(
                            height: 36,
                            child: TextField(
                              controller: _ipCtrl,
                              keyboardType: TextInputType.number,
                              inputFormatters: [
                                FilteringTextInputFormatter.allow(
                                    RegExp(r'[\d.]')),
                              ],
                              onSubmitted: _onIpSubmitted,
                              style: TextStyle(
                                fontFamily: 'monospace',
                                fontSize: 12,
                                color: _ipFieldError
                                    ? const Color(0xFFAA2222)
                                    : const Color(0xFF88BBCC),
                              ),
                              decoration: InputDecoration(
                                isDense: true,
                                contentPadding: const EdgeInsets.symmetric(
                                    horizontal: 10, vertical: 9),
                                hintText: kDefaultHost,
                                hintStyle: const TextStyle(
                                    color: Color(0xFF334455),
                                    fontFamily: 'monospace', fontSize: 12),
                                filled: true,
                                fillColor: const Color(0xFF0D0D1A),
                                enabledBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(3),
                                  borderSide: BorderSide(
                                    color: _ipFieldError
                                        ? const Color(0xFFAA2222)
                                        : const Color(0xFF1A2A3A),
                                  ),
                                ),
                                focusedBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(3),
                                  borderSide: BorderSide(
                                    color: _ipFieldError
                                        ? const Color(0xFFAA2222)
                                        : const Color(0xFF336688),
                                  ),
                                ),
                                suffixIcon: _ipFieldError
                                    ? const Icon(Icons.error_outline,
                                    color: Color(0xFFAA2222), size: 16)
                                    : null,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        SizedBox(
                          height: 36,
                          child: TextButton(
                            onPressed: _busy ? null : _onReconnect,
                            style: TextButton.styleFrom(
                              backgroundColor: const Color(0xFF0D1A0D),
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 12),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(3),
                                side: const BorderSide(
                                    color: Color(0xFF1A3A1A)),
                              ),
                            ),
                            child: const Text('reconnect',
                                style: TextStyle(
                                    color: Color(0xFF336644),
                                    fontFamily: 'monospace', fontSize: 11)),
                          ),
                        ),
                      ],
                    ),
                  ),

                  // mDNS indicator
                  const SizedBox(height: 6),
                  if (_mdnsRunning)
                    const Text('mDNS scanning...',
                        style: TextStyle(
                            color: Color(0xFF445533),
                            fontSize: 9, fontFamily: 'monospace'))
                  else if (_mdnsHost != null)
                    Text('mDNS: $_mdnsHost',
                        style: const TextStyle(
                            color: Color(0xFF336644),
                            fontSize: 9, fontFamily: 'monospace')),
                ],
              ),
            ),
          ),

          // ── Bottom 1/3: log window ───────────────────────────────────────
          Expanded(
            flex: 1,
            child: Container(
              decoration: const BoxDecoration(
                color: Color(0xFF080810),
                border: Border(top: BorderSide(color: Color(0xFF1A1A2E))),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(10, 6, 10, 2),
                    child: Row(children: [
                      const Text('LOG',
                          style: TextStyle(
                              color: Color(0xFF334455), fontSize: 9,
                              fontFamily: 'monospace', letterSpacing: 2)),
                      const Spacer(),
                      GestureDetector(
                        onTap: () => setState(() => _logs.clear()),
                        child: const Text('clear',
                            style: TextStyle(
                                color: Color(0xFF2A3A4A),
                                fontSize: 9, fontFamily: 'monospace')),
                      ),
                    ]),
                  ),
                  Expanded(
                    child: ListView.builder(
                      controller: _scroll,
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      itemCount: _logs.length,
                      itemBuilder: (_, i) {
                        final e = _logs[i];
                        final c = switch (e.level) {
                          _L.ok   => const Color(0xFF00AA55),
                          _L.err  => const Color(0xFFAA2222),
                          _L.info => const Color(0xFF336688),
                        };
                        final t  = e.time;
                        final ts =
                            '${t.hour.toString().padLeft(2, '0')}:'
                            '${t.minute.toString().padLeft(2, '0')}:'
                            '${t.second.toString().padLeft(2, '0')}.'
                            '${(t.millisecond ~/ 10).toString().padLeft(2, '0')}';
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 2),
                          child: RichText(text: TextSpan(children: [
                            TextSpan(text: '$ts  ',
                                style: const TextStyle(
                                    color: Color(0xFF223344),
                                    fontSize: 9, fontFamily: 'monospace')),
                            TextSpan(
                                text: '[${e.level.name.toUpperCase()}]  ',
                                style: TextStyle(
                                    color: c, fontSize: 9,
                                    fontFamily: 'monospace',
                                    fontWeight: FontWeight.bold)),
                            TextSpan(text: e.msg,
                                style: TextStyle(
                                    color: c.withOpacity(0.85),
                                    fontSize: 9, fontFamily: 'monospace')),
                          ])),
                        );
                      },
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