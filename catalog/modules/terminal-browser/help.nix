let
  metadata = builtins.fromTOML (builtins.readFile ./module.toml);
in
{
  limanix.help.terminal-browser = {
    title = "Terminal Browser";
    summary = metadata.description;
    commands = [ "terminal-browser" ];
    tips = [
      {
        label = "Open";
        text = "terminal-browser open http://localhost:8080";
      }
      {
        label = "Address";
        text = "Press Ctrl-L to edit the address.";
      }
      {
        label = "Quit";
        text = "Press Ctrl-Q to quit.";
      }
    ];
    guide = "https://docs.limanix.dev/modules/terminal-browser";
  };
}
