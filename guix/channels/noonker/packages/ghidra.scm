;; Ghidra from the NSA's prebuilt release zip.  Building from source
;; needs Gradle plus a pile of fetched dependencies, which Guix can't do
;; offline; the release is mostly platform-independent jars, so we
;; repackage it and patchelf the five native helpers (decompiler, sleigh,
;; demanglers, lzfse) for the Guix loader and libstdc++.

(define-module (noonker packages ghidra)
  #:use-module (gnu packages bash)          ; bash-minimal
  #:use-module (gnu packages compression)   ; unzip
  #:use-module (gnu packages gcc)           ; gcc:lib
  #:use-module (gnu packages java)          ; openjdk (25)
  #:use-module (guix packages)
  #:use-module (guix download)
  #:use-module (guix gexp)
  #:use-module ((guix licenses) #:prefix license:)
  #:use-module (nonguix build-system binary)
  #:export (ghidra))

(define %native-helpers
  '("Ghidra/Features/Decompiler/os/linux_x86_64/decompile"
    "Ghidra/Features/Decompiler/os/linux_x86_64/sleigh"
    "Ghidra/Features/FileFormats/os/linux_x86_64/lzfse"
    "GPL/DemanglerGnu/os/linux_x86_64/demangler_gnu_v2_24"
    "GPL/DemanglerGnu/os/linux_x86_64/demangler_gnu_v2_41"))

(define-public ghidra
  (package
    (name "ghidra")
    (version "12.2")
    (source
     (origin
       (method url-fetch)
       (uri (string-append
             "https://github.com/NationalSecurityAgency/ghidra/releases/download/"
             "Ghidra_" version "_build/ghidra_" version "_PUBLIC_20261016.zip"))
       (sha256
        (base32 "0rxylwlfd2h8bxplm12yvp54jdmcg0ir4654gc4nl7rwvdvdfb1c"))))
    (build-system binary-build-system)
    (arguments
     (list
      #:strip-binaries? #f
      #:patchelf-plan
      #~(map (lambda (f) (list f '("gcc" "libc"))) '#$%native-helpers)
      ;; Ghidra resolves everything relative to its install dir, so keep
      ;; the tree intact and expose it through wrappers in bin/.
      #:install-plan #~'(("." "share/ghidra/"))
      #:phases
      #~(modify-phases %standard-phases
          (add-after 'install 'install-wrappers
            (lambda* (#:key inputs #:allow-other-keys)
              (let* ((root (string-append #$output "/share/ghidra"))
                     (bin  (string-append #$output "/bin"))
                     (jdk  (assoc-ref inputs "openjdk")))
                (mkdir-p bin)
                ;; launch.sh prefers `java' on PATH, then JAVA_HOME; pin
                ;; both to the JDK this release targets (Java 25).
                (for-each
                 (lambda (entry)
                   (let ((wrapper (string-append bin "/" (cdr entry))))
                     (symlink (string-append root "/" (car entry)) wrapper)
                     (wrap-program wrapper
                       `("JAVA_HOME" = (,jdk))
                       ;; Java AWT assumes a reparenting WM; under niri
                       ;; (xwayland-satellite) the window stays blank
                       ;; white without this.
                       `("_JAVA_AWT_WM_NONREPARENTING" = ("1"))
                       `("PATH" ":" prefix (,(string-append jdk "/bin"))))))
                 '(("ghidraRun"               . "ghidra")
                   ("support/analyzeHeadless" . "ghidra-analyze-headless")
                   ("support/pyghidraRun"     . "pyghidra")))
                (let ((icons (string-append #$output
                                            "/share/icons/hicolor/256x256/apps")))
                  (mkdir-p icons)
                  (copy-file (string-append root "/docs/images/GHIDRA_1.png")
                             (string-append icons "/ghidra.png")))
                (let ((desktop (string-append
                                #$output "/share/applications/ghidra.desktop")))
                  (mkdir-p (dirname desktop))
                  (call-with-output-file desktop
                    (lambda (p)
                      (format p "\
[Desktop Entry]
Type=Application
Name=Ghidra
GenericName=Software Reverse Engineering Suite
Exec=~a/ghidra
Icon=ghidra
Terminal=false
StartupWMClass=ghidra-Ghidra
Categories=Development;Debugger;
~%" bin))))))))))
    (inputs
     (list bash-minimal
           `(,gcc "lib")
           `(,openjdk "jdk")))
    (native-inputs (list unzip))
    (supported-systems '("x86_64-linux"))
    (synopsis "Software reverse engineering framework")
    (description "Ghidra is a software reverse engineering suite developed
by the NSA: disassembly, decompilation, scripting, a debugger and headless
batch analysis for many processor architectures.  This package repackages
the official release zip.")
    (home-page "https://ghidra-sre.org/")
    (license license:asl2.0)))

ghidra
