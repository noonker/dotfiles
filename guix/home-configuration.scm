;; This "home-environment" file can be passed to 'guix home reconfigure'
;; to reproduce the content of your profile.  This is "symbolic": it only
;; specifies package names.  To reproduce the exact same profile, you also
;; need to capture the channels being used, as returned by "guix describe".
;; See the "Replicating Guix" section in the manual.

;; This file is loaded as a *script* by `guix home reconfigure FILE`
;; (see the `home:` target in ./Makefile). It is not a module — no
;; other Scheme code imports it, and it deliberately lives OUTSIDE
;; ./channels/ so `guix shell -L $PWD/channels` (or the equivalent
;; from any consumer project's .envrc) doesn't try to load it as an
;; importable module and evaluate its top-level `home-environment`
;; form out of scope.

(use-modules (gnu home)
             (noonker home antigravity)
             (noonker home emacs)
             (noonker home hydroxide)
             (noonker home ollama)
             (noonker home borgmatic)
             (noonker home theme)
             (noonker home pw-autoconnect)
             ;; (noonker home gnunet)
             (noonker home norns-lid)
             (noonker home git-repos)
             ;; ~/git/norns-guix (on the load path via the Makefile)
             (norns-guix home services norns)
             (noonker packages wine)
             (noonker packages carla)
             (noonker packages serialosc)
             (noonker packages renoise)
             (noonker packages tidalcycles)
             (noonker packages sc3-plugins)
             (noonker packages sclang-lsp-proxy)
             (noonker packages deck-notify)
             (noonker packages baku)
             (noonker packages el-gpu)
             (noonker packages emacs)
             (noonker packages saleae-logic)
             (noonker packages audiothing)
             (noonker packages bitwig)
             (noonker packages antigravity)
             (noonker packages bliss)
             (noonker packages grandorgue)
             (noonker packages ghidra)
             (noonker packages hydroxide)
             (noonker packages ollama)
             (gnu packages)
             (gnu services)
             (gnu home services)
             (gnu home services xdg)
             (gnu home services desktop)
             (gnu home services sound)
             (gnu home services gnupg)
             (gnu home services shells)
             (guix packages)
             (guix build-system font)
             (guix gexp)
             ;; For ~/bin helper
             (ice-9 ftw)
             (ice-9 regex)
             (srfi srfi-1))

(define pipewire-config
  (home-pipewire-configuration
   (enable-pulseaudio? #t)))

;; Font
(define my-comic-code-font
  (package
    (name "font-comic-code")
    (version "1.0")
    (source (local-file "/home/person/.password-store/Comic Code/OTF"
                        #:recursive? #t))
    (build-system font-build-system)
    (synopsis "Comic Code font")
    (description "Comic Code monospace font.")
    (home-page "")
    (license #f)))

(define my-mpi-nouveau-font
  (package
   (name "font-mpi-nouveau")
   (version "1.0")
   (source (local-file "/home/person/.password-store/OTF"
                       #:recursive? #t))
   (build-system font-build-system)
   (synopsis "MPI Nouveau Font")
   (description "MPI Nouveau Font")
   (home-page "")
   (license #f)
   )
  )

(define wine-packages
  (list wine-9.21-staging wine64-9.21-staging))

(define %dotfiles-dir "/home/person/git/dotfiles/")

;; Helper to build paths relative to dotfiles
(define (dotfile path)
  (string-append %dotfiles-dir "/" path))

(define (dotfiles-bin-directory source-dir dest-prefix)
  (let ((files (scandir source-dir
                        (lambda (f) (not (member f '("." "..")))))))
    (map (lambda (f)
           (list (string-append dest-prefix "/" f)
                 (local-file (string-append source-dir "/" f)
                             f
                             #:recursive? #t)))
         (or files '()))))

(home-environment
 ;; Below is the list of packages that will show up in your
 ;; Home profile, under ~/.guix-home/profile.
 (packages
  (append
   (list serialosc renoise tidalcycles sclang-lsp-proxy saleae-logic deck-notify
         ;; AudioThing Plugin Manager AppImage, (noonker packages audiothing).
         audiothing-plugin-manager
         ;; Bitwig Studio .deb from ~/Documents, (noonker packages bitwig).
         bitwig-studio
         ;; Antigravity Electron app, and its CLI for agent-shell,
         ;; (noonker packages antigravity).
         antigravity antigravity-cli
         ;; github.com/noonker/bliss and emacs-bliss, pinned in (noonker packages bliss).
         bliss emacs-bliss
         ;; Carla 2.6 with a 3 min plugin-scan timeout (Omnisphere needs ~30 s).
         carla-patient
         ;; Pipe organ simulator, (noonker packages grandorgue).
         grandorgue
         ;; Prebuilt release zip, (noonker packages ghidra).
         ghidra
         ;; Headless Blender for agents, upstream release, (noonker packages baku).
         baku
         ;; Emacs graphics demos, built from ~/Documents, (noonker packages el-gpu).
         el-gpu
         ;; Upstream release, Vulkan on the iGPU, (noonker packages ollama).
         ollama-bin
         ;; v0.2.33 from Codeberg; adds CAPTCHA/human-verification support.
         hydroxide)
   %my-emacs-packages
   (specifications->packages (list
					;; Niri / Wayland
					"blueman"
					"brightnessctl"
					"cliphist"
					"cool-retro-term"  ;terminal for when Emacs is down
					"darkman"
					"grim"
					"network-manager-applet"
					"niri"
					"pavucontrol"
					"playerctl"
					"pulsemixer"
					"polkit-gnome"
					"rofi"
					"rofi-pass"
					"slurp"
					"swayidle"
					"swaylock"
					"udiskie"
					"waybar"
					"wf-recorder"
					"wl-clipboard"
					"wlsunset"
					"wtype"
					"xwayland-satellite"
					"yad"

					;; CLI
					"7zip"
					"coreutils"
					"curl"
					"daikichi"
					"direnv"
					"file"
					"fortunes-jkirchartz"
					"htop"
					"jq"
					"rsync"
					"s-tui"
					"screen"
					"the-silver-searcher"
					"tmux"
					"unzip"
					"vim"

					;; Build tools
					"autoconf"
					"automake"
					"clang"
					"cmake"
					"gcc-toolchain"
					"libtool"
					"make"
					"pkg-config"
					"patchelf"

					;; Programming
					"git"
					"go"             ;norns-desktop: builds dust2dust
					"node"
					"perl"
					"python"
					"python-pytest"  ;4deck tests
					"python-wrapper"

					;; Clojure
					"babashka"
					"clojure"
					"clojure-tools"
					"openjdk:jdk"

					;; Guile
					"guile"

					;; Emacs.  Ones Guix lacks are in (noonker packages emacs).
					"aspell"
					"aspell-dict-en"
					"espeak-ng"
					"emacs-next-pgtk"
					"tree-sitter-lua"
					"tree-sitter-rust"
					"emacs-ag"
					"emacs-agent-shell"
					"emacs-auctex"
					"emacs-autothemer"
					"emacs-cdlatex"
					"emacs-cider"
					"emacs-clj-refactor"
					"emacs-clojure-mode"
					"emacs-consult"
					"emacs-consult-dir"
					"emacs-consult-org-roam"
					"emacs-corfu"
					"emacs-counsel"
					"emacs-counsel-jq"
					"emacs-cyberpunk-theme"
					"emacs-deferred"
					"emacs-dired-preview"
					"emacs-docker"
					"emacs-doom-modeline"
					"emacs-eldoc-box"
					"emacs-elfeed"
					"emacs-elfeed-tube"
					"emacs-embark"
					"emacs-envrc"
					"emacs-erc"
					"emacs-esh-autosuggest"
					"emacs-eshell-git-prompt"
					"emacs-evil"
					"emacs-evil-collection"
					"emacs-evil-paredit"
					"emacs-evil-surround"
					"emacs-exec-path-from-shell"
					"emacs-expand-region"
					"emacs-flycheck"
					"emacs-geiser"
					"emacs-geiser-guile"
					"emacs-ggtags"
					"emacs-go-mode"
					"emacs-goto-chg"
					"emacs-gptel"
					"emacs-gptel-agent"
					"emacs-gptel-quick"
					"emacs-guix"
					"emacs-haskell-mode"
					"emacs-hl-todo"
					"emacs-inheritenv"
					"emacs-irony-mode"
					"emacs-json-mode"
					"emacs-latex-preview-pane"
					"emacs-llm-tool-collection"
					"emacs-magit"
					"emacs-marginalia"
					"emacs-markdown-mode"
					"emacs-mcp"
					"emacs-ob-gptel"
					"emacs-ob-sclang"
					"emacs-orderless"
					"emacs-org-contrib"
					"emacs-org-download"
					"emacs-org-msg"
					"emacs-org-transclusion"
					"emacs-org-web-tools"
					"emacs-ov"
					"emacs-paredit"
					"emacs-pass"
					"emacs-password-store-otp"
					"emacs-pcre2el"
					"emacs-pdf-tools"
					"emacs-platformio-mode"
					"emacs-posframe"
					"emacs-projectile"
					"emacs-request"
					"emacs-rjsx-mode"
					"emacs-rmsbolt"
					"emacs-tide"
					"emacs-typescript-mode"
					"emacs-ultra-scroll"
					"emacs-vertico"
					"emacs-websocket"
					"emacs-whisper-el"
					"emacs-yaml"
					"emacs-yasnippet"
					"emacs-yasnippet-snippets"

					;; Radio / SDR
					"gnuradio"
					"gr-osmosdr"
					"gqrx"
					;; Needed to build gr-bladeRF
					"boost"
					"glib:bin"
					"gmp"
					"pybind11"
					"spdlog"
					"volk"

					;; Audio
					"alsa-utils"
					"liblo"          ;oscsend, oscdump
					"pd"             ;Pure Data
					"orca-music"     ;ORCΛ livecoding sequencer (orca-c)
					"qpwgraph"
					"zenity"         ;VCV Rack dialogs (osdialog); crashes without it
					"sox"            ;4deck tests
					"aubio"          ;aubioonset, for 4deck's BPM analysis
					"supercollider"
					"winetricks"
					"wine64"
					"yabridge"
					"yabridgectl"

					;; Runtime libs for foreign VST/LV2/CLAP
					;; binaries (rpath'd in by ~/bin/patch-vsts)
					"alsa-lib"
					;;"cairo"
					"dbus"
					"fontconfig"
					"freetype"
					"gdk-pixbuf"
					;;"glib"
					"gtk+"
					;; No "libglvnd": Guix mesa is built without libGLX_mesa, so glvnd's
					;; libGL.so.1 has no vendor and GLX fails ("No GLXFBConfigs").
					;; Let mesa's own libGL.so.1 win in profile/lib (VCV Rack etc.).
					"libice"          ;Vital
					"libsm"           ;Vital
					"libx11"
					"libxcb"
					"libxcursor"
					"libxext"
					"libxinerama"
					"libxkbcommon"
					"libxrandr"
					"mesa"
					"pango"
					"zlib"

					;; Media
					"ffmpeg"
					"imagemagick"
					"mpv"
					"normalize"
					"obs"
					"vlc"
					"yt-dlp"

					;; Creative
					"blender"
					"inkscape"
					"kicad"
					"lilypond"
					"texlive-scheme-full"

					;; Backups
					"borg"
					"borgmatic"

					;; Networking
					"bind:utils"
					"bluez"
					"openssh"
					"wireguard-tools"

					;; Containers
					"distrobox"
					"passt"
					"podman"
					"podman-compose"
					"slirp4netns"

					;; Security / Passwords
					"pass-otp"
					"password-store"
					"pinentry"
					"pwgen"
					"radare2"
					"iaito"          ;radare2 GUI
					"imhex"
					"gdb"
					"ltrace"
					"valgrind"

					;; Fonts
					"font-awesome"
					"font-google-roboto"      ;iZotope plugins (Wine) draw their UI in Roboto
					"font-google-roboto-mono"
					"font-iosevka"
					"font-jetbrains-mono"
					"font-liberation"
					"font-new-heterodox-mono"

					;; Appearance
					"adwaita-icon-theme"
					"gnome-themes-extra"
					"gnome-tweaks"

					;; Flatpak / XDG
					"flatpak"
					"poppler"
					"shared-mime-info"
					"xdg-dbus-proxy"
					"xdg-desktop-portal"
					"xdg-desktop-portal-gnome"
					"xdg-desktop-portal-gtk"
					"xdg-utils"

					;; Browser
					"firefox"
					"icecat"

					;; Communication
					"signal-desktop"

					;; File sharing / P2P
					;; "gnunet"
					"nicotine+"
					"qbittorrent"

					;; Games
					"steam"

					;; Phones
					"adb"

					;; VPN
					"proton-vpn-cli"

					;; Local AI
					"whisper-cpp"    ;backend for emacs-whisper-el
					"llama-cpp"

					;; Virtualization
					"kubectl"
					"qemu"
					"remmina"
					))))


 ;; Below is the list of Home services.  To search for available
 ;; services, run 'guix home search KEYWORD' in a terminal.
 (services
  (append
   desktop-theme-service
   (list
   (service home-pipewire-service-type pipewire-config)
   (service home-dbus-service-type)
   emacs-daemon-service
   ;; gnunet-daemon-service
   hydroxide-daemon-service
   ollama-daemon-service
   pw-autoconnect-daemon-service
   pw-autoconnect-renoise-daemon-service
   pw-autoconnect-m8-daemon-service
   pw-autoconnect-crone-default-daemon-service
   ;; norns without Docker: herd start norns / herd stop norns.
   (service home-norns-service-type
            (home-norns-configuration
             (sc-extensions (list sc3-plugins))))
   norns-lid-inhibit-service
   (simple-service 'my-font-packages
                   home-profile-service-type
                   (list my-comic-code-font
			 my-mpi-nouveau-font))
   (simple-service 'my-bins
                   home-files-service-type
                   (dotfiles-bin-directory
                    "/home/person/git/dotfiles/bin"
                    "bin"))
   (simple-service 'my-desktop-overrides
                   home-files-service-type
                   (dotfiles-bin-directory
                    "/home/person/git/dotfiles/guix/configs/applications"
                    ".local/share/applications"))
   (simple-service 'my-dotfiles
                   home-files-service-type
                   (list
                    `(".tmux.conf"  ,(local-file (dotfile "guix/configs/tmux.conf")))
                    `(".npmrc"      ,(local-file (dotfile "guix/configs/npmrc")))
                    `(".emacs.d/early-init.el" ,(local-file (dotfile "guix/configs/early-init.el")))
                    `(".emacs"      ,(emacs-init-file
                                      (local-file (dotfile "configs/noonker_emacs.org"))))
                    ))
   ;; One link per skill: Claude Code only finds ~/.claude/skills/NAME/SKILL.md,
   ;; not skills nested any deeper.
   (simple-service 'my-claude-skills
                   home-files-service-type
                   (let ((root "/home/person/git/llm/skills"))
                     (map (lambda (name)
                            (list (string-append ".claude/skills/" name)
                                  (local-file (string-append root "/" name)
                                              (string-append "claude-skill-" name)
                                              #:recursive? #t)))
                          (scandir root
                                   (lambda (name)
                                     (file-exists? (string-append root "/" name
                                                                  "/SKILL.md")))))))
   ;; The same skills, for Antigravity.
   (simple-service 'my-antigravity-skills
                   home-files-service-type
                   `((".gemini/config/skills.json"
                      ,(antigravity-skills-file "/home/person/git/llm/skills"))))
   (service home-git-repos-service-type
         (home-git-repos-configuration
          (directory "~/git")
          (repos '(("dotfiles"  . "git@github.com:noonker/dotfiles.git")
                   ("hunting-mode"   . "git@github.com:noonker/hunting-mode.git")
                   ))))
   (service home-xdg-mime-applications-service-type
            (home-xdg-mime-applications-configuration
             (default '((x-scheme-handler/http . firefox.desktop)
                        (x-scheme-handler/https . firefox.desktop)
                        (x-scheme-handler/about . firefox.desktop)
                        (x-scheme-handler/unknown . firefox.desktop)
                        (text/html . firefox.desktop)
                        (application/xhtml+xml . firefox.desktop)))))
   (service home-xdg-configuration-files-service-type
            `(
	      ("niri/config.kdl" ,(local-file (dotfile "guix/configs/niri.kdl")))
	      ("rofi/config.rasi" ,(local-file (dotfile "guix/configs/config.rasi")))
	      ("rofi-pass/config" ,(local-file (dotfile "guix/configs/rofi-pass.conf")))
	      ("waybar/config" ,(local-file (dotfile "guix/configs/waybar.conf")))
	      ("waybar/style.css" ,(local-file (dotfile "guix/configs/waybar_style.css")))
	      ("waybar/disk-io.sh" ,(local-file (dotfile "guix/configs/waybar-disk-io.sh")))
	      ("waybar/idle-lock.sh" ,(local-file (dotfile "guix/configs/waybar-idle-lock.sh")))
	      ("containers/registries.conf" ,(local-file (dotfile "guix/configs/podman_registries.conf")))
	      ("containers/policy.json" ,(local-file (dotfile "guix/configs/podman_policy.json")))
	      ("guix/channels.scm" ,(local-file (dotfile "guix/configs/guix_channels")))
	      ("xdg-desktop-portal/portals.conf" ,(local-file (dotfile "guix/configs/portals.conf")))
	      ("SuperCollider/startup.scd" ,(local-file (dotfile "guix/configs/supercollider-startup.scd")))
	      ;; ("gnunet.conf"              ,(local-file (dotfile "guix/configs/gnunet.conf")))
	      ("borgmatic/config.yaml"    ,(local-file (dotfile "guix/configs/borgmatic.yaml")))
	      ))
   ;; Expose sc3-plugins to scsynth/sclang by symlinking the package's
   ;; SC3plugins tree into the user's SuperCollider Extensions directory,
   ;; which both processes scan unconditionally.
   (simple-service 'my-sc-extensions
                   home-files-service-type
                   (list
                    `(".local/share/SuperCollider/Extensions/SC3plugins"
                      ,(file-append sc3-plugins
                                    "/share/SuperCollider/Extensions/SC3plugins"))))
   ;; Expose Carla's prebuilt VST2 plugin bundles (CarlaPatchbay/Rack/FX)
   ;; into ~/.vst/ so Renoise picks them up. Renoise can't host Carla via
   ;; LV2 and Guix's Carla doesn't ship a VST3 export; VST2 is the only
   ;; in-process path. The whole bundle must be symlinked together —
   ;; CarlaPatchbay.so resolves carla-bridge-native and resources via
   ;; relative paths inside the .vst directory.
   (simple-service 'my-carla-vst2
                   home-files-service-type
                   (list
                    `(".vst/carla.vst"
                      ,(file-append carla-patient
                                    "/lib/vst/carla.vst"))))
   (service home-gpg-agent-service-type
            (home-gpg-agent-configuration
             (pinentry-program
              ;; Wayland-native; pinentry-gtk-2 never shows up under
              ;; xwayland-satellite on niri and hangs gpg-agent.
              (file-append (specification->package "pinentry-rofi")
                           "/bin/pinentry-rofi"))
             (default-cache-ttl 14400)
             (max-cache-ttl 14400)
             ;; No pinentry-timeout: pinentry-rofi 3.0.0 answers SETTIMEOUT
             ;; with ERR 275 and then never sends OK again, deadlocking
             ;; gpg-agent.
             ))
   ;; Written to ~/.profile so they're picked up by the graphical
   ;; session (Niri via the DM) and non-login shells, not just
   ;; bash login shells.
   (simple-service 'my-env-vars
                   home-environment-variables-service-type
                   '(("EDITOR" . "emacsclient -c")
                     ("VISUAL" . "emacsclient -c")
                     ("ALTERNATE_EDITOR" . "vim")
                     ("XCURSOR_SIZE" . "24")
                     ("XDG_CURRENT_DESKTOP" . "niri")
                     ("XDG_SESSION_TYPE" . "wayland")
		     ("MOZ_ENABLE_WAYLAND" . "1")
                     ;; Qt on Guix ships no wayland plugin, so Qt apps
                     ;; (sclang, qpwgraph, carla) route through XWayland.
                     ;; DISPLAY must be exported globally — niri's
                     ;; `environment { DISPLAY ":0" }` only reaches
                     ;; niri's own children, not shepherd-launched
                     ;; daemons like the emacs server that later fork
                     ;; sclang.
                     ;; ("DISPLAY" . ":0")
                     ("QT_QPA_PLATFORM" . "xcb")
                     ("ROFI_MEDIA_PLAYER" . "mpv")
                     ;; JUCE plugins/apps (AudioThing, …) only look for
                     ;; fonts.conf at FHS paths, so on Guix they find no
                     ;; fonts and draw blank text.  This ";"-separated
                     ;; list overrides that lookup.
                     ("JUCE_FONT_PATH" . "$HOME/.guix-home/profile/share/fonts;$HOME/.guix-profile/share/fonts;/run/current-system/profile/share/fonts")
                     ("XDG_DATA_DIRS" . "$HOME/.local/share/flatpak/exports/share:/var/lib/flatpak/exports/share:$XDG_DATA_DIRS")
                     ;; Make pipewire's libjack shim win over the real libjack
                     ;; so SuperCollider (and other JACK clients) route through
                     ;; pipewire without needing the `pw-jack` wrapper.
                     ("LD_LIBRARY_PATH" . "$HOME/.guix-home/profile/lib/pipewire-0.3/jack${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}")
                     ("PATH" . "$HOME/bin:$HOME/.npm-global/bin:$PATH")))
   borgmatic-backup-service
   (service home-bash-service-type
            (home-bash-configuration
             (aliases '(("grep" . "grep --color=auto") ("ll" . "ls -l")
                        ("ls" . "ls -p --color=auto")))
             (bashrc (list (local-file
                            "/home/person/git/dotfiles/guix/channels/noonker/home/.bashrc"
                            "bashrc")))
             (bash-profile (list (local-file
                                  "/home/person/git/dotfiles/guix/channels/noonker/home/.bash_profile"
                                  "bash_profile")))))
   ))))
