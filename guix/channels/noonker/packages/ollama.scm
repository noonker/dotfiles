;; Upstream Ollama release tarball, patched for the Guix runtime.
;; The CUDA backends are dropped (no NVIDIA GPU here); the CPU and
;; Vulkan backends are kept.  Vulkan drives the Radeon iGPU, enabled
;; by OLLAMA_VULKAN=1 in (noonker home ollama).

(define-module (noonker packages ollama)
  #:use-module (gnu packages compression)  ; zstd
  #:use-module (gnu packages gcc)          ; gcc:lib
  #:use-module (gnu packages vulkan)       ; vulkan-loader
  #:use-module (guix packages)
  #:use-module (guix download)
  #:use-module (guix gexp)
  #:use-module ((guix licenses) #:prefix license:)
  #:use-module (nonguix build-system binary)
  #:export (ollama-bin))

(define-public ollama-bin
  (package
    (name "ollama-bin")
    (version "0.40.22")
    (source
     (origin
       (method url-fetch)
       (uri (string-append "https://github.com/ollama/ollama/releases/download/v"
                           version "/ollama-linux-amd64.tar.zst"))
       (sha256
        (base32 "1hjbikkifm5ri31fhsyxd3qfd1xb8lgjgv6xyigssf2jzx1zyib1"))))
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
              (mkdir "ollama")
              (chdir "ollama")
              (invoke "tar" "--zstd" "-xf" source
                      "--exclude=lib/ollama/cuda_*")))
          (delete 'patchelf)
          (add-before 'install 'patch-elf
            (lambda* (#:key inputs #:allow-other-keys)
              (let ((ld-so (search-input-file inputs "/lib/ld-linux-x86-64.so.2"))
                    (libs (string-join
                           (map (lambda (in)
                                  (string-append (assoc-ref inputs in) "/lib"))
                                '("libc" "gcc" "vulkan-loader"))
                           ":")))
                (for-each (lambda (exe)
                            (invoke "patchelf" "--set-interpreter" ld-so exe))
                          '("bin/ollama"
                            "lib/ollama/llama-server"
                            "lib/ollama/llama-quantize"))
                (invoke "patchelf" "--set-rpath"
                        (string-append "$ORIGIN/../lib/ollama:" libs)
                        "bin/ollama")
                (for-each
                 (lambda (f)
                   (unless (symbolic-link? f)
                     (invoke "patchelf" "--set-rpath"
                             (string-append
                              "$ORIGIN"
                              (if (string-contains f "/vulkan/") ":$ORIGIN/.." "")
                              ":" libs)
                             f)))
                 (append (find-files "lib/ollama" "\\.so")
                         '("lib/ollama/llama-server"
                           "lib/ollama/llama-quantize"))))))
          (replace 'install
            (lambda _
              (copy-recursively "." #$output))))))
    (inputs (list `(,gcc "lib") vulkan-loader))
    (native-inputs (list zstd))
    (supported-systems '("x86_64-linux"))
    (synopsis "Run large language models locally (upstream binary)")
    (description "Ollama serves large language models over a local HTTP API.
This is the upstream x86_64 release with its CPU and Vulkan backends.")
    (home-page "https://ollama.com/")
    (license license:expat)))

ollama-bin
