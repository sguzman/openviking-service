{writeShellApplication, openviking}:
writeShellApplication {
  name = "openviking-service-launcher";
  text = ''
    if (( $# > 0 )); then
      exec ${openviking}/bin/openviking-server "$@"
    fi
    exec ${openviking}/bin/openviking-server \
      --config "$HOME/.openviking/ov.conf" --host 127.0.0.1 --port 1933
  '';
}
