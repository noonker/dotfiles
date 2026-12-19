;; Upstream baku release tarball, patched for the Guix runtime.  Building it
;; from source means building its patched Blender.
;;
;; `ba update' installs to ~/.local/share/baku, outside Guix and unpatched, so
;; upgrade by changing the version and hash here instead.
;; Then copy opt/baku/skills/baku over ~/git/llm/skills/baku.

(define-module (noonker packages baku)
  #:use-module (gnu packages compression)  ; zstd
  #:use-module (gnu packages gcc)          ; gcc:lib
  #:use-module (gnu packages gl)           ; libglvnd
  #:use-module (gnu packages xorg)         ; libx11, libxt, libsm, libice
  #:use-module (guix packages)
  #:use-module (guix download)
  #:use-module (guix gexp)
  #:use-module ((guix licenses) #:prefix license:)
  #:use-module (nonguix build-system binary)
  #:export (baku))

(define-public baku
  (package
    (name "baku")
    (version "0.7.5")
    (source
     (origin
       (method url-fetch)
       (uri (string-append "https://github.com/anomalyco/baku/releases/download/v"
                           version "/baku-" version "-linux-x64.tar.zst"))
       (sha256
        (base32 "1i9alccmmg1mryc4qvknhbgfg9x7jg76hgm68m34bhi7vvmpgckg"))))
    (build-system binary-build-system)
    (arguments
     (list
      #:strip-binaries? #f
      ;; The bundled oneAPI libraries want CUDA, HIP and Level Zero, which are
      ;; only opened on machines that have them.
      #:validate-runpath? #f
      #:patchelf-plan #~'()
      #:phases
      #~(modify-phases %standard-phases
          (replace 'unpack
            (lambda* (#:key source #:allow-other-keys)
              (mkdir "baku")
              (chdir "baku")
              (invoke "tar" "--zstd" "--strip-components=1" "-xf" source)))
          (delete 'patchelf)
          (add-before 'install 'patch-elf
            (lambda* (#:key inputs #:allow-other-keys)
              (let ((ld-so (search-input-file inputs "/lib/ld-linux-x86-64.so.2"))
                    (libs (string-join
                           (map (lambda (in)
                                  (string-append (assoc-ref inputs in) "/lib"))
                                '("libc" "gcc" "libglvnd" "libice" "libsm"
                                  "libx11" "libxt"))
                           ":")))
                (for-each (lambda (exe)
                            (invoke "patchelf" "--set-interpreter" ld-so exe))
                          '("bin/ba" "bin/ba-daemon"))
                ;; Keep the $ORIGIN entries by which the libraries find each other.
                (for-each (lambda (file)
                            (invoke "patchelf" "--add-rpath" libs file))
                          (append '("bin/ba" "bin/ba-daemon")
                                  (filter (lambda (file)
                                            (and (not (symbolic-link? file))
                                                 (elf-file? file)))
                                          (find-files "lib" "\\.so")))))))
          (replace 'install
            (lambda _
              ;; ba looks for ba-daemon beside itself and for ../lib, so the
              ;; tree stays whole, out of the profile's own lib.
              (let ((opt (string-append #$output "/opt/baku")))
                (copy-recursively "." opt)
                (mkdir-p (string-append #$output "/bin"))
                (symlink (string-append opt "/bin/ba")
                         (string-append #$output "/bin/ba"))))))))
    (inputs (list `(,gcc "lib") libglvnd libice libsm libx11 libxt))
    (native-inputs (list zstd))
    (supported-systems '("x86_64-linux"))
    (home-page "https://github.com/anomalyco/baku")
    (synopsis "Headless Blender for agents (upstream binary)")
    (description "Baku keeps a headless Blender warm in a daemon and drives it
from the @command{ba} command line or over MCP, with scripts written in
Psychoscript, a JavaScript version of the bpy API.")
    (license license:gpl3+)))
