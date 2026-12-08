let
  metadata = builtins.fromTOML (builtins.readFile ./module.toml);
in
{
  limanix.help.k9s = {
    title = "K9s";
    summary = metadata.description;
    commands = [ "k9s" ];
    tips = [
      {
        label = "Context";
        text = "k9s --context CONTEXT";
      }
      {
        label = "Namespace";
        text = "k9s --namespace NAMESPACE";
      }
      {
        label = "Paths";
        text = "k9s info";
      }
    ];
    guide = "https://docs.limanix.dev/modules/k9s";
  };
}
