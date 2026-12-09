let
  metadata = builtins.fromTOML (builtins.readFile ./module.toml);
in
{
  limanix.help.kind = {
    title = "kind";
    summary = metadata.description;
    commands = [ "kind" ];
    tips = [
      {
        label = "Create";
        text = "kind create cluster --name sandbox --config kind.yaml";
      }
      {
        label = "List";
        text = "kind get clusters";
      }
      {
        label = "Delete";
        text = "kind delete cluster --name sandbox";
      }
    ];
    guide = "https://docs.limanix.dev/modules/kind";
  };
}
