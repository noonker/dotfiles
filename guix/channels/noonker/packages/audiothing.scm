;; Packages the locally-downloaded AudioThing Plugin Manager AppImage.
;; It is a small JUCE 7 app (one ELF binary) that downloads and installs
;; AudioThing plugins into ~/.vst3 and ~/.clap.  The AppImage is unpacked
;; at build time with `unsquashfs' and the binary is patchelf'd so it
;; finds Guix libraries, including the X11 libraries JUCE dlopens.

(define-module (noonker packages audiothing)
  #:use-module (gnu packages bash)         ; bash-minimal
  #:use-module (gnu packages compression)  ; squashfs-tools
  #:use-module (gnu packages curl)
  #:use-module (gnu packages fontutils)    ; freetype
  #:use-module (gnu packages fonts)        ; font-dejavu
  #:use-module (gnu packages gcc)          ; gcc:lib
  #:use-module (gnu packages xorg)
  #:use-module (guix packages)
  #:use-module (guix gexp)
  #:use-module ((nonguix licenses) #:prefix license:)
  #:use-module (nonguix build-system binary)
  #:export (audiothing-plugin-manager))

(define %audiothing-appimage
  (string-append (getenv "HOME")
                 "/Documents/audiothing.AppImage"))

(define-public audiothing-plugin-manager
  (package
    (name "audiothing-plugin-manager")
    (version "1.3.1")
    (source (local-file %audiothing-appimage))
    (build-system binary-build-system)
    (arguments
     (list
      #:strip-binaries? #f
      #:patchelf-plan
      ;; The X11 libraries are dlopen'd by soname, so they have to be on
      ;; the RUNPATH even though they aren't DT_NEEDED.
      #~'(("audiothing-plugin-manager"
           ("libc" "gcc" "curl" "freetype" "libx11" "libxcursor"
            "libxext" "libxinerama" "libxrandr" "libxscrnsaver")))
      #:install-plan
      #~'(("audiothing-plugin-manager" "libexec/")
          ("AudioThingPluginManager.png"
           "share/icons/hicolor/1024x1024/apps/"))
      #:phases
      #~(modify-phases %standard-phases
          (replace 'unpack
            (lambda* (#:key source #:allow-other-keys)
              (use-modules (rnrs bytevectors)
                           (rnrs io ports))
              ;; AppImage Type-2: ELF runtime followed by a squashfs
              ;; image that starts at the end of the section-header table.
              (define (appimage-squashfs-offset file)
                (let* ((port (open-file file "rb"))
                       (hdr  (get-bytevector-n port 64)))
                  (close-port port)
                  (+ (bytevector-u64-ref hdr #x28 'little)
                     (* (bytevector-u16-ref hdr #x3a 'little)
                        (bytevector-u16-ref hdr #x3c 'little)))))
              (invoke "unsquashfs"
                      "-o" (number->string (appimage-squashfs-offset source))
                      "-d" "squashfs-root"
                      "-f"
                      source)
              (chdir "squashfs-root")
              ;; Drop the spaces from the binary's name.
              (rename-file "usr/bin/AudioThing Plugin Manager"
                           "audiothing-plugin-manager")
              (chmod "audiothing-plugin-manager" #o755)))
          (add-after 'install 'wrap-and-desktop
            (lambda* (#:key inputs outputs #:allow-other-keys)
              (let* ((out  (assoc-ref outputs "out"))
                     (bin  (string-append out "/bin"))
                     (real (string-append out "/libexec/audiothing-plugin-manager"))
                     (wrapper (string-append bin "/audiothing-plugin-manager")))
                (mkdir-p bin)
                ;; JUCE looks for fonts.conf only at fixed FHS paths, none
                ;; of which exist on Guix, so it would find no fonts and
                ;; draw blank text.  JUCE_FONT_PATH (";"-separated) bypasses
                ;; that; DejaVu is the guaranteed fallback.
                (call-with-output-file wrapper
                  (lambda (p)
                    (format p "#!~a
export JUCE_FONT_PATH=\"$HOME/.guix-home/profile/share/fonts;\
$HOME/.guix-profile/share/fonts;~a/share/fonts\"
exec ~a \"$@\"~%"
                            (search-input-file inputs "/bin/sh")
                            (assoc-ref inputs "font-dejavu")
                            real)))
                (chmod wrapper #o755)
                (let ((desktop (string-append
                                out "/share/applications/"
                                "audiothing-plugin-manager.desktop")))
                  (mkdir-p (dirname desktop))
                  (call-with-output-file desktop
                    (lambda (p)
                      (format p "\
[Desktop Entry]
Name=AudioThing Plugin Manager
GenericName=Plugin Manager
Comment=Install and update AudioThing plugins
Exec=~a
Icon=AudioThingPluginManager
Terminal=false
Type=Application
Categories=Utility;AudioVideo;
" wrapper))))))))))
    (inputs
     (list `(,gcc "lib")
           bash-minimal
           curl
           font-dejavu
           freetype
           libx11
           libxcursor
           libxext
           libxinerama
           libxrandr
           libxscrnsaver))
    (native-inputs (list squashfs-tools))
    (supported-systems '("x86_64-linux"))
    (synopsis "AudioThing Plugin Manager")
    (description "Vendor tool that downloads, installs and updates AudioThing
audio plugins (VST3/CLAP) in the user's home directory.  This package unpacks
the vendor-supplied AppImage and patches it for the Guix runtime.")
    (home-page "https://www.audiothing.net/")
    (license (license:nonfree "https://www.audiothing.net/eula/"))))

audiothing-plugin-manager
