{
  lib,
  stdenvNoCC,
  fetchurl,
  autoPatchelfHook,
  makeWrapper,
  coreutils,
  alsa-lib,
  at-spi2-atk,
  at-spi2-core,
  cairo,
  cups,
  dbus,
  expat,
  gcc-unwrapped,
  glib,
  gtk3,
  libgbm,
  libx11,
  libxcb,
  libxcomposite,
  libxdamage,
  libxext,
  libxfixes,
  libxkbcommon,
  libxrandr,
  nspr,
  nss,
  pango,
  systemdLibs,
  libglvnd,
  libnotify,
  libpulseaudio,
  libsecret,
  pipewire,
  wayland,
}:
let
  version = "0.19.0";
  assets = {
    aarch64-linux = {
      platform = "linux-arm64";
      hash = "sha256-N4jRXAyAydsl4KzEUyp/JQsMaSB5qMmqpRfEvy0tZE8=";
    };
    x86_64-linux = {
      platform = "linux-x64";
      hash = "sha256-kkRmG3kFxS3x1Up7HoZHsxasgeMXPIspcbZXl3LR2ns=";
    };
  };
  asset = assets.${stdenvNoCC.hostPlatform.system};
in
stdenvNoCC.mkDerivation {
  pname = "terminal-browser";
  inherit version;

  src = fetchurl {
    url = "https://github.com/zenbu-labs/terminal-browser/releases/download/v${version}/terminal-browser-${asset.platform}.tar.gz";
    inherit (asset) hash;
  };

  nativeBuildInputs = [
    autoPatchelfHook
    makeWrapper
  ];

  buildInputs = [
    alsa-lib
    at-spi2-atk
    at-spi2-core
    cairo
    cups
    dbus
    expat
    gcc-unwrapped.lib
    glib
    gtk3
    libgbm
    libx11
    libxcb
    libxcomposite
    libxdamage
    libxext
    libxfixes
    libxkbcommon
    libxrandr
    nspr
    nss
    pango
    systemdLibs
  ];

  runtimeDependencies = [
    libglvnd
    libnotify
    libpulseaudio
    libsecret
    pipewire
    wayland
  ];

  dontBuild = true;
  dontStrip = true;

  postPatch = ''
    substituteInPlace cli/dist/main.js \
      --replace-fail '  if (command !== "setup") ensureSetup();' "" \
      --replace-fail 'if (command === "upgrade") return upgradeCommand2();' \
        'if (command === "upgrade") { process.stderr.write("Update Terminal Browser through the LimaNix catalog.\n"); return 1; }'
  '';

  installPhase = ''
    runHook preInstall

    dist="$out/lib/terminal-browser"
    mkdir -p "$dist"
    cp -a . "$dist/"
    install -Dm644 ${./LICENSE.upstream} "$out/share/licenses/terminal-browser/LICENSE"
    # Full-frame replacements can flicker through tmux. Upstream probes animation support.
    makeWrapper "$dist/electron/pixel" "$out/bin/terminal-browser" \
      --set TERMINAL_BROWSER_DIST_ROOT "$dist" \
      --set TERMINAL_BROWSER_LAUNCHER "$out/bin/terminal-browser" \
      --set ELECTRON_RUN_AS_NODE 1 \
      --set-default TERMINAL_BROWSER_NO_TELEMETRY 1 \
      --run 'if [[ -n "$TMUX" && ! -v TERMINAL_BROWSER_PRESENT ]]; then export TERMINAL_BROWSER_PRESENT=animation; fi' \
      --prefix PATH : ${lib.makeBinPath [ coreutils ]} \
      --add-flags "$dist/cli/dist/main.js"
    ln -sf "$out/bin/terminal-browser" "$dist/bin/terminal-browser"

    runHook postInstall
  '';

  meta = {
    description = "Chromium browser inside the terminal";
    homepage = "https://terminal-browser.com/";
    changelog = "https://github.com/zenbu-labs/terminal-browser/releases/tag/v${version}";
    license = lib.licenses.mit;
    sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
    mainProgram = "terminal-browser";
    platforms = builtins.attrNames assets;
  };
}
