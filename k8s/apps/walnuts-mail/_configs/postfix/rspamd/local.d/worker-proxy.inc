milter = yes;
bind_socket = "0.0.0.0:11332";
timeout = 120s;
upstream "local" {
  default = yes;
  self_scan = yes;
}
