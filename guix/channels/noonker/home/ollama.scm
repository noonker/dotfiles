(define-module (noonker home ollama)
  #:use-module (gnu home services shepherd)
  #:use-module (gnu services)
  #:use-module (guix gexp)
  #:use-module (noonker packages ollama)
  #:export (ollama-daemon-service))

;; Ollama on the Radeon iGPU via Vulkan.  XDG_DATA_DIRS lets the Vulkan
;; loader find Mesa's RADV ICD; models live in ~/.ollama/models.
(define ollama-shepherd-service
  (shepherd-service
   (provision '(ollama))
   (documentation "Run ollama as a daemon.")
   (start #~(make-forkexec-constructor
             (list #$(file-append ollama-bin "/bin/ollama") "serve")
             #:environment-variables
             (append
              (list "OLLAMA_VULKAN=1"
                    "OLLAMA_IGPU_ENABLE=1"
                    (string-append "XDG_DATA_DIRS="
                                   (getenv "HOME")
                                   "/.guix-home/profile/share"))
              (default-environment-variables))
             #:log-file (string-append
                         (getenv "HOME")
                         "/.local/var/log/ollama.log")))
   (stop #~(make-kill-destructor))
   (respawn? #t)))

(define ollama-daemon-service
  (simple-service 'ollama-daemon
                  home-shepherd-service-type
                  (list ollama-shepherd-service)))
