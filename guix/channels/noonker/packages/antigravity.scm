;; Packages the locally-downloaded Antigravity.tar.gz (Electron app).
;; The tarball is extracted at build time, every ELF executable gets
;; the Guix interpreter, and Guix libraries are supplied via a launcher
;; script that sets LD_LIBRARY_PATH.

(define-module (noonker packages antigravity)
  #:use-module (gnu packages bash)         ; bash-minimal
  #:use-module (gnu packages compression)  ; zlib
  #:use-module (gnu packages fontutils)    ; fontconfig, freetype
  #:use-module (gnu packages gcc)          ; gcc:lib
  #:use-module (gnu packages gl)           ; mesa, libglvnd
  #:use-module (gnu packages glib)         ; glib, dbus
  #:use-module (gnu packages gtk)          ; gtk+, pango, cairo, gdk-pixbuf, harfbuzz, at-spi2-core
  #:use-module (gnu packages linux)        ; alsa-lib, eudev, pipewire, nss
  #:use-module (gnu packages nss)          ; nss, nspr
  #:use-module (gnu packages cups)         ; cups
  #:use-module (gnu packages xdisorg)      ; libxkbcommon
  #:use-module (gnu packages xml)          ; expat
  #:use-module (gnu packages xorg)
  #:use-module (guix download)
  #:use-module (guix packages)
  #:use-module (guix gexp)
  #:use-module ((nonguix licenses) #:prefix license:)
  #:use-module (nonguix build-system binary)
  #:export (antigravity
            antigravity-cli))

(define %antigravity-tarball
  (string-append (getenv "HOME") "/Documents/Antigravity.tar.gz"))

(define-public antigravity
  (package
    (name "antigravity")
    (version "44.9.1")
    (source (local-file %antigravity-tarball "Antigravity.tar.gz"))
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
              (invoke "tar" "-xzf" source)
              (chdir "Antigravity-x64")))
          (delete 'patchelf)
          (add-before 'install 'patch-interpreter
            (lambda* (#:key inputs #:allow-other-keys)
              (define ld-so
                (search-input-file inputs "lib/ld-linux-x86-64.so.2"))
              (define (has-interp? file)
                ;; Only ELF executables (ET_EXEC/ET_DYN with PT_INTERP) have
                ;; an interpreter segment.  Shared libraries (.so) are ELF too
                ;; but have no PT_INTERP — patchelf errors on them.
                (let* ((port (open-pipe* OPEN_READ "patchelf"
                                         "--print-interpreter" file))
                       (line (read-line port))
                       (ok   (zero? (status:exit-val (close-pipe port)))))
                  (and ok (string? line) (not (eof-object? line)))))
              (for-each
               (lambda (file)
                 (when (and (elf-file? file)
                            (executable-file? file)
                            (has-interp? file))
                   (invoke "patchelf" "--set-interpreter" ld-so file)))
               (find-files "." (lambda (f stat)
                                 (executable-file? f))))))
          (replace 'install
            (lambda* (#:key inputs outputs #:allow-other-keys)
              (let* ((out   (assoc-ref outputs "out"))
                     (lib   (string-append out "/lib/antigravity"))
                     (bin   (string-append out "/bin")))
                (mkdir-p lib)
                (copy-recursively "." lib)
                (define (input-lib name)
                  (string-append (assoc-ref inputs name) "/lib"))
                (define guix-libs
                  (string-join
                   (cons
                    ;; NSS keeps its libraries in lib/nss, not lib.
                    (string-append (assoc-ref inputs "nss") "/lib/nss")
                    (map input-lib
                         '("libc" "gcc" "zlib" "alsa-lib" "eudev" "pipewire"
                           "mesa" "libglvnd" "libx11" "libxcb" "libxext"
                           "libxfixes" "libxrandr" "libxrender" "libxkbcommon"
                           "libxcomposite" "libxdamage" "libxcursor"
                           "libxtst" "libxi" "libxau" "libxdmcp"
                           "cairo" "pango" "harfbuzz" "gdk-pixbuf"
                           "gtk+" "glib" "at-spi2-core"
                           "expat" "fontconfig-minimal" "freetype"
                           "nspr" "dbus" "cups")))
                   ":"))
                (mkdir-p bin)
                (call-with-output-file (string-append bin "/antigravity")
                  (lambda (p)
                    (format p "#!~a
export FONTCONFIG_PATH=\"${FONTCONFIG_PATH:-$HOME/.guix-home/profile/etc/fonts}\"
export LD_LIBRARY_PATH=\"~a${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}\"
exec ~a/antigravity-app \"$@\"~%"
                            (search-input-file inputs "bin/bash")
                            guix-libs
                            lib)))
                (chmod (string-append bin "/antigravity") #o755)))))))
    (inputs
     (list alsa-lib
           at-spi2-core
           bash-minimal
           cairo
           cups
           dbus
           eudev
           expat
           fontconfig
           freetype
           gdk-pixbuf
           glib
           gtk+
           harfbuzz
           `(,gcc "lib")
           libglvnd
           libx11
           libxau
           libxcb
           libxcomposite
           libxcursor
           libxdamage
           libxdmcp
           libxext
           libxfixes
           libxi
           libxkbcommon
           libxrandr
           libxrender
           libxtst
           mesa
           nspr
           nss
           pango
           pipewire
           zlib))
    (supported-systems '("x86_64-linux"))
    (synopsis "Antigravity desktop application")
    (description "Antigravity is an Electron-based desktop application.
This package wraps the user's locally-downloaded release tarball.")
    (home-page "https://antigravity-hub-auto-updater-974169037036.us-central1.run.app/")
    (license (license:nonfree "file:///lib/antigravity/LICENSE.electron.txt"))))

antigravity

;; The command-line agent, which is also the ACP server for Emacs's
;; agent-shell.  Upstream calls it "antigravity" too; it is installed as
;; "antigravity-cli" so that it doesn't clash with the desktop app above.
;; New versions: the URL and sha256 (hex) come from
;; https://github.com/agentclientprotocol/registry/tree/main/antigravity-acp
(define-public antigravity-cli
  (package
    (name "antigravity-cli")
    (version "1.5.32")
    (source
     (origin
       (method url-fetch)
       (uri (string-append "https://storage.googleapis.com/antigravity-public"
                           "/antigravity-cli/" version "-6473668667244544"
                           "/linux-x64/cli_linux_x64.tar.gz"))
       (file-name (string-append name "-" version ".tar.gz"))
       (sha256
        (base32 "0nssngzlc95d8c1hayg8jb4aqp71fliw02ilszak3pg0958bwzp2"))))
    (build-system binary-build-system)
    (arguments
     (list
      #:strip-binaries? #f
      #:validate-runpath? #f
      #:patchelf-plan #~'()
      #:phases
      #~(modify-phases %standard-phases
          (replace 'unpack
            (lambda* (#:key source #:allow-other-keys)
              (invoke "tar" "-xzf" source)))
          (delete 'patchelf)
          (replace 'install
            (lambda* (#:key inputs #:allow-other-keys)
              (let ((program (string-append #$output "/bin/antigravity-cli")))
                (mkdir-p (dirname program))
                (copy-file "antigravity" program)
                (chmod program #o755)
                ;; It only needs glibc, which this loader finds by itself.
                (invoke "patchelf" "--set-interpreter"
                        (search-input-file inputs "lib/ld-linux-x86-64.so.2")
                        program)))))))
    (supported-systems '("x86_64-linux"))
    (synopsis "Command-line interface and ACP server for Antigravity")
    (description "This is Google's Antigravity coding agent for the terminal.
@command{antigravity-cli acp} serves it to editors over the Agent Client
Protocol.")
    (home-page "https://antigravity.google/")
    (license (license:nonfree "https://antigravity.google/terms"))))
