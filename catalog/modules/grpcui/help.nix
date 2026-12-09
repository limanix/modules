let
  metadata = builtins.fromTOML (builtins.readFile ./module.toml);
in
{
  limanix.help.grpcui = {
    title = "gRPC UI";
    summary = metadata.description;
    commands = [ "grpcui" ];
    tips = [
      {
        label = "Local";
        text = "grpcui -open-browser=false -plaintext -port 8080 127.0.0.1:50051";
      }
      {
        label = "Schema";
        text = "For a server without reflection, pass -proto FILE or -protoset FILE.";
      }
      {
        label = "Browser";
        text = "Open the URL printed by grpcui in your browser.";
      }
    ];
    guide = "https://docs.limanix.dev/modules/grpcui";
  };
}
