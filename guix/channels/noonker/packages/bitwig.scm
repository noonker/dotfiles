;; Packages the locally-downloaded Bitwig Studio .deb.
;; The deb is unpacked at build time, every 64-bit ELF executable gets
;; the Guix ELF interpreter, and Guix libraries are supplied through
;; LD_LIBRARY_PATH in a launcher script (the bundled JRE, ffmpeg and
;; onnxruntime keep their own $ORIGIN RPATHs untouched).

(define-module (noonker packages bitwig)
  #:use-module (gnu packages bash)         ; bash-minimal
  #:use-module (gnu packages compression)  ; zlib, zstd
  #:use-module (gnu packages fontutils)    ; fontconfig, freetype
  #:use-module (gnu packages gcc)          ; gcc:lib
  #:use-module (gnu packages gl)           ; mesa, libglvnd
  #:use-module (gnu packages glib)         ; glib
  #:use-module (gnu packages gtk)          ; gtk+, pango, cairo, gdk-pixbuf, harfbuzz, at-spi2-core
  #:use-module (gnu packages linux)        ; alsa-lib, eudev, pipewire
  #:use-module (gnu packages vulkan)       ; vulkan-loader
  #:use-module (gnu packages xdisorg)      ; libxkbcommon, pixman
  #:use-module (gnu packages xml)          ; expat
  #:use-module (gnu packages xorg)
  #:use-module (guix packages)
  #:use-module (guix gexp)
  #:use-module ((nonguix licenses) #:prefix license:)
  #:use-module (nonguix build-system binary)
  #:export (bitwig-studio))

(define %bitwig-deb
  (string-append (getenv "HOME") "/Documents/bitwig.deb"))

(define-public bitwig-studio
  (package
    (name "bitwig-studio")
    (version "6.1.10")
    (source (local-file %bitwig-deb "bitwig-studio.deb"))
    (build-system binary-build-system)
    (arguments
     (list
      #:strip-binaries? #f
      #:validate-runpath? #f
      #:patchelf-plan #~'()
      #:modules '((nonguix build binary-build-system)
                  (guix build utils)
                  (ice-9 popen)
                  (ice-9 rdelim))
      #:phases
      #~(modify-phases %standard-phases
          (replace 'unpack
            (lambda* (#:key source #:allow-other-keys)
              (mkdir "deb")
              (with-directory-excursion "deb"
                (invoke "ar" "x" source)
                (mkdir "root")
                (invoke "tar" "--zstd" "-xf" "data.tar.zst" "-C" "root"))
              (chdir "deb/root")))
          (delete 'patchelf)
          (add-before 'install 'patchelf-interpreter
            ;; Only 64-bit executables get the Guix loader.  The 32-bit
            ;; plugin host (BitwigPluginHost-X86) is left alone: there
            ;; are no i686 libraries here, so 32-bit plugins won't load.
            (lambda* (#:key inputs #:allow-other-keys)
              (define ld-so
                (search-input-file inputs "lib/ld-linux-x86-64.so.2"))
              (define (interpreter file)
                (let* ((port (open-pipe* OPEN_READ "patchelf"
                                         "--print-interpreter" file))
                       (line (read-line port)))
                  (close-pipe port)
                  line))
              (for-each
               (lambda (file)
                 (when (and (elf-file? file)
                            (equal? (interpreter file)
                                    "/lib64/ld-linux-x86-64.so.2"))
                   (invoke "patchelf" "--set-interpreter" ld-so file)))
               (filter executable-file?
                       (find-files "opt/bitwig-studio")))))
          (replace 'install
            (lambda* (#:key inputs outputs #:allow-other-keys)
              (let* ((out   (assoc-ref outputs "out"))
                     (app   (string-append out "/opt/bitwig-studio"))
                     (bin   (string-append out "/bin"))
                     (share (string-append out "/share")))
                (mkdir-p app)
                (copy-recursively "opt/bitwig-studio" app)
                (copy-recursively "usr/share" share)
                (define (input-lib name)
                  (string-append (assoc-ref inputs name) "/lib"))
                (define guix-libs
                  (string-join
                   (map input-lib
                        '("libc" "gcc" "zlib" "alsa-lib" "eudev" "pipewire"
                          "mesa" "libglvnd" "vulkan-loader" "libx11" "libxcb"
                          "xcb-util" "xcb-util-wm" "libxcursor" "libxext"
                          "libxi" "libxrender" "libxtst" "libxfixes"
                          "libxau" "libxdmcp" "libxkbcommon" "pixman"
                          "cairo" "freetype" "fontconfig-minimal" "expat"
                          "glib" "gtk+" "gdk-pixbuf" "pango" "harfbuzz"
                          "at-spi2-core"))
                   ":"))
                ;; The launcher drops LD_LIBRARY_PATH when it spawns
                ;; its GTK helpers (splash screen, file dialog), so
                ;; those two get the Guix libs baked into their RPATH.
                (for-each (lambda (helper)
                            (invoke "patchelf" "--set-rpath" guix-libs
                                    (string-append app "/bin/" helper)))
                          '("show-splash-gtk" "show-file-dialog-gtk3"))
                (mkdir-p bin)
                ;; A launcher script rather than wrap-program, so
                ;; opt/bitwig-studio/bitwig-studio keeps its own name
                ;; and location (it finds its resources next to itself).
                ;;
                ;; As for renoise: the home profile's pipewire-jack shim
                ;; must come before the real libjack, and its lib dir
                ;; comes before the build-time libs so VST3s rpath'd by
                ;; ~/bin/patch-vsts see the same libstdc++.
                (call-with-output-file (string-append bin "/bitwig-studio")
                  (lambda (p)
                    (format p "#!~a
export FONTCONFIG_PATH=\"${FONTCONFIG_PATH:-$HOME/.guix-home/profile/etc/fonts}\"
export LD_LIBRARY_PATH=\"$HOME/.guix-home/profile/lib/pipewire-0.3/jack:$HOME/.guix-home/profile/lib:~a/lib/bitwig-studio:~a${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}\"
exec ~a/bitwig-studio \"$@\"~%"
                            (search-input-file inputs "bin/bash")
                            app guix-libs app)))
                (chmod (string-append bin "/bitwig-studio") #o755)
                (substitute* (string-append
                              share "/applications/com.bitwig.BitwigStudio.desktop")
                  (("^Exec=bitwig-studio")
                   (string-append "Exec=" bin "/bitwig-studio")))))))))
    (inputs
     (list `(,gcc "lib")
           alsa-lib
           at-spi2-core
           bash-minimal
           cairo
           eudev
           expat
           fontconfig
           freetype
           gdk-pixbuf
           glib
           gtk+
           harfbuzz
           libglvnd
           libx11
           libxau
           libxcb
           libxcursor
           libxdmcp
           libxext
           libxfixes
           libxi
           libxkbcommon
           libxrender
           libxtst
           mesa
           pango
           pipewire
           pixman
           vulkan-loader
           xcb-util
           xcb-util-wm
           zlib))
    (native-inputs (list zstd))
    (supported-systems '("x86_64-linux"))
    (synopsis "Bitwig Studio digital audio workstation")
    (description "Bitwig Studio is a music production and performance
system.  This package wraps the user's locally-downloaded vendor .deb.")
    (home-page "https://www.bitwig.com/")
    (license (license:nonfree "file:///opt/bitwig-studio/EULA.txt"))))

bitwig-studio
