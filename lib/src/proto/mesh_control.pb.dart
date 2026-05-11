syntax = "proto3";

package meshcontrol;

// Main service exposed by the Linux BLE peripheral
service MeshControl {
// Toggle ON/OFF state on the Linux server
rpc SetPower (PowerRequest) returns (PowerResponse);

// Get current server status
rpc GetStatus (StatusRequest) returns (StatusResponse);
}

message PowerRequest {
bool on = 1;          // true = ON, false = OFF
string source = 2;    // who sent it (e.g. "android-flutter")
}

message PowerResponse {
bool success = 1;
bool current_state = 2;   // the new state after applying
string message = 3;
}

message StatusRequest {
string requester = 1;
}

message StatusResponse {
string node_id = 1;
bool power_state = 2;
int32 uptime_seconds = 3;
string version = 4;
}