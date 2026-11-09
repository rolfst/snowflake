{
  options,
  config,
  lib,
  pkgs,
  ...
}:
let
  inherit (lib)
    mkIf
    mkEnableOption
    mkMerge
    ;

  cfg = config.modules.desktop.toolset.citrix;
in
{
  options.modules.desktop.toolset.citrix = {
    enable = mkEnableOption "remote desktop for enterprises";
  };
  config = mkMerge [
    (mkIf cfg.enable {
      # ctxwebhelper (receiver:// URL handler) is not exposed in bin/.
      environment.systemPackages = let
        # nixpkgs expects 26.08.0.153, which is not downloadable; use the
        # manually downloaded 26.08.0.225 tarball instead.
        citrix = pkgs.unstable.citrix-workspace.overrideAttrs (old: {
          version = "26.08.0.225";
          # webkit2gtk-4.0 / libsoup2 were removed from nixpkgs; only the
          # selfservice/webview UI extensions need them, wfica does not.
          autoPatchelfIgnoreMissingDeps = (old.autoPatchelfIgnoreMissingDeps or [ ]) ++ [
            "libwebkit2gtk-4.0.so.37"
            "libjavascriptcoregtk-4.0.so.18"
            "libsoup-2.4.so.1"
          ];
          src = pkgs.requireFile {
            name = "linuxx64-26.08.0.225.tar.gz";
            sha256 = "4231d4c2550656f89ca05b53d70543391dbf7a0c18bc44b4f85184758c5cbaa0";
            message = "Download linuxx64-26.08.0.225.tar.gz from citrix.com and run nix-store --add-fixed sha256 <file>";
          };
        });
        citrixWebHelper = pkgs.writeShellScriptBin "ctxwebhelper" ''
          exec ${citrix}/opt/citrix-icaclient/util/ctxwebhelper "$@"
        '';
      in
        [citrix citrixWebHelper];

      # Register handlers for ICA files and Citrix URL schemes
      hm.xdg.mimeApps.defaultApplications = {
        "application/x-ica" = "wfica.desktop";
        "x-scheme-handler/receiver" = "receiver.desktop";
      };
    })
  ];
}
