(define-module (noonker packages grandorgue)
  #:use-module ((guix licenses) #:prefix license:)
  #:use-module (guix packages)
  #:use-module (guix gexp)
  #:use-module (guix git-download)
  #:use-module (guix build-system cmake)
  #:use-module (gnu packages)
  #:use-module (gnu packages algebra)        ;fftwf
  #:use-module (gnu packages audio)          ;wavpack, jack
  #:use-module (gnu packages compression)    ;zlib, zstd, zip
  #:use-module (gnu packages curl)
  #:use-module (gnu packages docbook)
  #:use-module (gnu packages gettext)
  #:use-module (gnu packages imagemagick)
  #:use-module (gnu packages linux)          ;alsa-lib, eudev
  #:use-module (gnu packages pkg-config)
  #:use-module (gnu packages serialization)  ;yaml-cpp
  #:use-module (gnu packages wxwidgets)
  #:use-module (gnu packages xml)            ;libxslt
  #:export (grandorgue))

;; GrandOrgue: sample-based pipe organ simulator.
;; Uses its vendored submodules (patched RtAudio fork, ZitaConvolver fork,
;; cpptrace + libdwarf-lite, PortAudio), as upstream's own builds do.
(define grandorgue
  (package
    (name "grandorgue")
    (version "3.17.3-1")
    (source
     (origin
       (method git-fetch)
       (uri (git-reference
             (url "https://github.com/GrandOrgue/grandorgue")
             (commit version)
             (recursive? #t)))
       (file-name (git-file-name name version))
       (sha256
        (base32 "0w326qwv5bgs67p112g9ckhym02h75s7l7gv17qw3clfdasg8sj4"))))
    (build-system cmake-build-system)
    (arguments
     (list
      #:configure-flags
      #~(list "-DCMAKE_BUILD_TYPE=Release"
              "-DGO_SPLIT_DEBUG_SYMBOLS=OFF"
              "-DGO_BUILD_TESTING=OFF"
              "-DINSTALL_DEPEND=OFF"
              (string-append "-DDOCBOOK_DIR="
                             #$(this-package-native-input "docbook-xsl")
                             "/xml/xsl/docbook-xsl-"
                             #$(package-version
                                (this-package-native-input "docbook-xsl"))))
      #:tests? #f))
    (native-inputs
     (list docbook-xml
           docbook-xsl
           gettext-minimal
           imagemagick
           libxslt
           pkg-config
           po4a
           zip))
    (inputs
     (list alsa-lib
           curl
           eudev
           fftwf
           jack-2
           wavpack
           wxwidgets
           yaml-cpp
           zlib
           `(,zstd "lib")))
    (home-page "https://github.com/GrandOrgue/grandorgue")
    (synopsis "Virtual pipe organ software")
    (description
     "GrandOrgue is a sample-based pipe organ simulator.  It loads organ
sample sets (Hauptwerk-style ODF definitions), plays them from MIDI keyboards
and pedalboards, and outputs through JACK or ALSA.")
    (license license:gpl2+)))

grandorgue
