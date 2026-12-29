{
  config,
  lib,
  pkgs,
  hostname,
  ...
}:
with pkgs;
let
  base = [
    just
    inetutils
    nmap
    htop
    btop
    tealdeer
    clac
    libqalculate
    zip
    unzip
    file
    wget
    fd
    jq
    fq
    ripgrep-all
    eza
    gh
    glab
    entr
    live-server
    lshw
    dig
    socat
    tree

    lolcat
    cowsay
    sl
    pipes-rs
    cmatrix
    fastfetch
    scc

    autoconf
    automake
    bison
    cmake
    flex
    gcc
    gnumake
    ninja

    terraform
    google-cloud-sdk
  ];
  util = [
    imagemagick
    llm-agents.opencode
    pandoc
    ffmpeg
    keymapp
    libinput.bin
    poppler-utils
    qmk
  ];
  graphical = [
    brave
    bruno
    firefox
    unstable.darktable
    unstable.ferdium
    unstable.godot
    google-chrome
    unstable.stremio-linux-shell
    obsidian
    ripdrag
    satty # screenshot editor
    spotifywm
    vlc
    vscodium-fhs
    wl-clipboard-rs
    wev
    zathura
  ];
  lsp = [
    bash-language-server
    clang-tools
    cmake-language-server
    crystalline
    csharp-ls
    elixir-ls
    emmet-ls
    gdtoolkit_4
    glsl_analyzer
    gopls
    haskell-language-server
    lua-language-server
    nixd
    nil
    nixfmt
    marksman
    rubyPackages.solargraph
    svelte-language-server
    tailwindcss-language-server
    taplo # toml
    texlab
    tinymist
    typescript-language-server
    typstyle
    vscode-langservers-extracted
    yaml-language-server
  ];
  languages = [
    lua
    unstable.python314
    unstable.uv
    unstable.ruff
    nodejs
    deno
    yarn
    pnpm
    ruby
    ghc
  ];
  per-host = {
    zephyr = [
      unstable.vault
      remmina
    ];
  };
  cfg = config.my.packages;
in
{
  options.my.packages = with lib; {
    base = mkEnableOption "base";
    graphical = mkEnableOption "graphical";
    lsp = mkEnableOption "lsp";
    languages = mkEnableOption "languages";
    util = mkEnableOption "util";
  };

  config = {
    home.packages = lib.lists.concatLists [
      (if cfg.base then base else [ ])
      (if cfg.graphical then graphical else [ ])
      (if cfg.lsp then lsp else [ ])
      (if cfg.languages then languages else [ ])
      (if cfg.util then util else [ ])
      (lib.attrsets.attrByPath [ hostname ] [ ] per-host)
    ];
  };
}
