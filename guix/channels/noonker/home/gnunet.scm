(define-module (noonker home gnunet)
  #:use-module (gnu home services shepherd)
  #:use-module (gnu services)
  #:use-module (gnu packages gnunet)
  #:use-module (guix gexp)
  #:export (gnunet-daemon-service))

;; Runs gnunet-service-arm in the foreground so Shepherd can track/stop it.
;; ARM in turn starts GNS + gns-proxy (SOCKS5 on localhost:7777).
(define gnunet-shepherd-service
  (shepherd-service
   (provision '(gnunet))
   (documentation "GNUnet ARM service manager (GNS + gns-proxy).")
   (start #~(make-forkexec-constructor
             (list #$(file-append gnunet
                                  "/lib/gnunet/libexec/gnunet-service-arm"))
             #:log-file (string-append (getenv "HOME")
                                       "/.local/var/log/gnunet.log")))
   (stop #~(make-kill-destructor))
   (respawn? #f)))

(define gnunet-daemon-service
  (simple-service 'gnunet-daemon
                  home-shepherd-service-type
                  (list gnunet-shepherd-service)))
