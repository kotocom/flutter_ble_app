#!/usr/bin/env python3
"""
gRPC Switch Server — Bluetooth PAN
Advertises via mDNS so Android discovers IP automatically.
Run: python3 server.py
Requires: pip install grpcio grpcio-tools zeroconf
"""

import os, sys, subprocess, time, socket
from datetime import datetime

_here = os.path.dirname(os.path.abspath(__file__))

if not os.path.exists(os.path.join(_here, 'switch_pb2.py')):
    print("Generating stubs...")
    _proto_path = os.path.join(_here, 'switch.proto')
    with open(_proto_path, 'w') as _f:
        _f.write(
            'syntax = "proto3";\n'
            'package switch_service;\n'
            'service Switch { rpc SetState (SetStateRequest) returns (SetStateResponse); }\n'
            'message SetStateRequest  { bool on            = 1; }\n'
            'message SetStateResponse { bool current_state = 1; }\n'
        )
    subprocess.check_call([
        sys.executable, '-m', 'grpc_tools.protoc',
        f'-I{_here}',
        f'--python_out={_here}',
        f'--grpc_python_out={_here}',
        _proto_path,
    ])
    os.remove(_proto_path)
    print("Done.")

import grpc
from grpc import ServicerContext
from concurrent import futures
from zeroconf import Zeroconf, ServiceInfo
import switch_pb2
import switch_pb2_grpc

# ── ANSI ──────────────────────────────────────────────────────────────────────
R='\033[0m'; G='\033[92m'; RED='\033[91m'; D='\033[2m'; Y='\033[93m'; C='\033[96m'; B='\033[94m'

def ts():
    return datetime.now().strftime('%H:%M:%S.%f')[:-3]

def log(tag, color, msg):
    print(f"{D}{ts()}{R}  {color}[{tag:6}]{R}  {msg}", flush=True)

def log_conn(msg): log('CONN',  C,   msg)
def log_rpc (msg): log('RPC',   B,   msg)
def log_ok  (msg): log('OK',    G,   msg)
def log_err (msg): log('ERR',   RED, msg)
def log_mdns(msg): log('mDNS',  Y,   msg)

# ── IP detection ──────────────────────────────────────────────────────────────

def get_local_ips():
    """Return all non-loopback IPv4 addresses on this machine."""
    ips = []
    try:
        import psutil
        for addrs in psutil.net_if_addrs().values():
            for a in addrs:
                if a.family == socket.AF_INET and not a.address.startswith('127.'):
                    ips.append(a.address)
    except ImportError:
        # Fallback: UDP connect trick to get the routable IP
        try:
            s = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
            s.connect(('8.8.8.8', 80))
            ips.append(s.getsockname()[0])
            s.close()
        except Exception:
            pass
    return ips

def pick_best_ip(ips):
    """Prefer pan0 range (10.10.0.x), then any non-loopback."""
    for ip in ips:
        if ip.startswith('10.10.0.'):
            return ip
    return ips[0] if ips else '0.0.0.0'

# ── mDNS ──────────────────────────────────────────────────────────────────────

PORT         = 50051
SERVICE_TYPE = '_grpc._tcp.local.'
SERVICE_NAME = 'bt-switch._grpc._tcp.local.'

def start_mdns(ips: list) -> Zeroconf:
    # Bind on all non-loopback interfaces so multicast goes out on every one.
    # This covers both pan0 and any WiFi/eth the server may have.
    zc = Zeroconf(interfaces=ips)
    info = ServiceInfo(
        SERVICE_TYPE,
        SERVICE_NAME,
        addresses=[socket.inet_aton(ip) for ip in ips],
        port=PORT,
        properties={'version': '1'},
        server='bt-switch.local.',
    )
    zc.register_service(info)
    for ip in ips:
        log_mdns(f"advertising {SERVICE_NAME} @ {ip}:{PORT}")
    return zc

# ── gRPC interceptor ──────────────────────────────────────────────────────────

class _LogInterceptor(grpc.ServerInterceptor):
    def intercept_service(self, continuation, handler_call_details):
        original = continuation(handler_call_details)
        if original is None:
            return None
        method = handler_call_details.method

        def wrapper(request, context: ServicerContext):
            peer  = context.peer()
            start = time.monotonic()
            log_conn(f"call  method={method}  peer={peer}")
            try:
                result  = original.unary_unary(request, context)
                elapsed = (time.monotonic() - start) * 1000
                log_rpc(f"done  {elapsed:.1f}ms  peer={peer}")
                return result
            except Exception as e:
                log_err(f"{method}: {e}")
                raise

        return grpc.unary_unary_rpc_method_handler(
            wrapper,
            request_deserializer=original.request_deserializer,
            response_serializer=original.response_serializer,
        )

# ── Servicer ──────────────────────────────────────────────────────────────────

def _render(state: bool):
    if state:
        print(f"\n  {G}{'█'*36}\n  {'█'} {'◉  ON ':^32} {'█'}\n  {'█'*36}{R}\n", flush=True)
    else:
        print(f"\n  {RED}{'█'*36}\n  {'█'} {'◯  OFF':^32} {'█'}\n  {'█'*36}{R}\n", flush=True)

class SwitchServicer(switch_pb2_grpc.SwitchServicer):
    def __init__(self):
        self._state = False

    def SetState(self, request, context: ServicerContext):
        log_rpc(f"SetState on={request.on}  from={context.peer()}")
        self._state = request.on
        _render(self._state)
        log_ok(f"state → {'ON' if self._state else 'OFF'}")
        return switch_pb2.SetStateResponse(current_state=self._state)

# ── Main ──────────────────────────────────────────────────────────────────────

def serve():
    ips = get_local_ips()
    if not ips:
        log_err("no non-loopback IPs found — is pan0 up?")
        sys.exit(1)

    log_ok(f"local IPs: {ips}")
    zc = start_mdns(ips)

    server = grpc.server(
        futures.ThreadPoolExecutor(max_workers=4),
        interceptors=[_LogInterceptor()],
    )
    switch_pb2_grpc.add_SwitchServicer_to_server(SwitchServicer(), server)
    server.add_insecure_port(f'0.0.0.0:{PORT}')
    server.start()
    log_ok(f"gRPC listening on 0.0.0.0:{PORT}")
    log_mdns("mDNS active — Android will auto-discover")
    print(flush=True)

    try:
        server.wait_for_termination()
    except KeyboardInterrupt:
        log_mdns("unregistering mDNS...")
        zc.unregister_all_services()
        zc.close()
        server.stop(grace=2)

if __name__ == '__main__':
    serve()
