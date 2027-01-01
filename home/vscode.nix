{ pkgs, nix-vscode-extensions, ... }:

{
  programs.vscode = {
    enable = true;

    profiles.default = {
      enableExtensionUpdateCheck = false;
      enableUpdateCheck = false;

      extensions = (with pkgs.vscode-extensions; [
        bbenoist.nix
        jnoortheen.nix-ide

        ms-python.python

        github.vscode-pull-request-github
        ms-vscode-remote.remote-ssh
      ]) ++ (with nix-vscode-extensions.extensions.x86_64-linux.vscode-marketplace; [
        # For packages not available in https://search.nixos.org/packages?type=packages&query=vscode-extensions
      ]);

      userSettings = {
        "git.enableSmartCommit" = true;
        "git.confirmSync" = false;
        "git.autofetch" = true;
        "editor.fontFamily" = "'Droid Sans Mono', 'monospace', monospace, 'Noto Color Emoji'";
        "terminal.integrated.gpuAcceleration" = "off";
      };
    };
  };
}
