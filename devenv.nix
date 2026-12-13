{
  pkgs,
  lib,
  config,
  ...
}:

let
  # Dynamic libraries required by Tauri, its webview, FFmpeg, and MPV at run-time / link-time
  libraries = with pkgs; [
    at-spi2-atk
    atkmm
    cairo
    gdk-pixbuf
    glib
    gtk3
    harfbuzz
    librsvg
    libsoup_3
    pango
    webkitgtk_4_1
    fontconfig
    libappindicator-gtk3
    openssl
    dbus
    freetype

    # Networking modules for WebKitGTK (TLS/HTTPS in the webview)
    glib-networking

    # FFmpeg 8 for ffmpeg-next v8 and video/audio codec support
    ffmpeg_8-full

    # Tool to get/set ATA/SATA drive parameters under Linux
    hdparm
  ];
in
{
  # Rust toolchain (replaces cargo / rustc / rustup)
  languages.rust = {
    enable = true;
    channel = "stable";
  };

  # Node + pnpm (replaces nodejs_20 / nodePackages.pnpm)
  languages.javascript = {
    enable = true;
    package = pkgs.nodejs_latest;
    pnpm.enable = true;
  };
  dotenv.enable = true;
  # Build tools and utilities
  packages =
    with pkgs;
    [
      # Metadata and thumbnailing tools
      ffmpegthumbnailer

      # Native compiler utilities
      stdenv.cc
      pkg-config
      gnumake
      cmake
      gobject-introspection
      strace
      file
      llvmPackages.libclang
      rustPlatform.bindgenHook
    ]
    ++ libraries;

  env = {
    # Enable TLS/HTTPS support in WebKitGTK webview
    GIO_EXTRA_MODULES = "${pkgs.glib-networking}/lib/gio/modules";

    # Avoid WebKitGTK rendering paths that can be unstable on NixOS/Linux
    WEBKIT_DISABLE_COMPOSITING_MODE = "1";
    WEBKIT_DISABLE_DMABUF_RENDERER = "1";

    # Needed by bindgen (libclang)
    LIBCLANG_PATH = "${pkgs.llvmPackages.libclang.lib}/lib";
  };

  # Dynamic linker path so the compiled binary finds GTK, WebKit, OpenSSL, FFmpeg
  enterShell = ''
    export CC="clang"
    export CXX="clang++"
    export CPATH="${pkgs.stdenv.cc.libc_dev}/include''${CPATH:+:$CPATH}"
    export C_INCLUDE_PATH="${pkgs.stdenv.cc.libc_dev}/include''${C_INCLUDE_PATH:+:$C_INCLUDE_PATH}"
    export CPLUS_INCLUDE_PATH="${pkgs.stdenv.cc.libc_dev}/include''${CPLUS_INCLUDE_PATH:+:$CPLUS_INCLUDE_PATH}"

    glibc_dir=$(dirname "$(cc -print-file-name=Scrt1.o)")
    gcc_dir=$(dirname "$(cc -print-file-name=crtbeginS.o)")
    gcc_lib_dir=$(dirname "$(cc -print-file-name=libgcc_s.so)")
    export CFLAGS="-B$glibc_dir -B$gcc_dir -L$glibc_dir -L$gcc_dir -L$gcc_lib_dir''${CFLAGS:+ $CFLAGS}"
    export CXXFLAGS="$CFLAGS"
    export LDFLAGS="-L$glibc_dir -L$gcc_dir -L$gcc_lib_dir''${LDFLAGS:+ $LDFLAGS}"
    export LIBRARY_PATH="$glibc_dir:$gcc_dir:$gcc_lib_dir''${LIBRARY_PATH:+:$LIBRARY_PATH}"

    export LD_LIBRARY_PATH="${lib.makeLibraryPath libraries}''${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"

    echo "========================================================"
    echo "🎉 Welcome to the LFM Developer Environment (devenv) 🎉"
    echo "========================================================"
    echo "Available tools:"
    echo "  - rustc / cargo (Rust toolchain)"
    echo "  - pnpm / node (Frontend dev server & UI packages)"
    echo "  - libmpv (Media playback backend)"
    echo "  - ffmpeg / ffprobe / ffmpegthumbnailer (Metadata & thumbnails)"
    echo "  - WebkitGTK 4.1 (UI Rendering)"
    echo "========================================================"
  '';
}
