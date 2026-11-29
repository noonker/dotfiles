(define-module (noonker packages carla)
  #:use-module (guix packages)
  #:use-module (guix gexp)
  #:use-module (guix utils)
  #:use-module (gnu packages audio)
  #:export (carla-patient))

;; Carla's plugin scanner (PluginDiscovery.cpp) skips a plugin binary when
;; carla-discovery sends nothing for 30 s, and caches it as "no plugins", so
;; later scans never retry it.  Omnisphere under yabridge/Wine takes ~30 s
;; to instantiate (it parses its whole library index through tiny ReadFile
;; calls), so it never shows up.  Raise the limit to 3 minutes.
(define carla-patient
  (package
    (inherit carla-2.6)
    (arguments
     (substitute-keyword-arguments (package-arguments carla-2.6)
       ((#:phases phases #~%standard-phases)
        #~(modify-phases #$phases
            (add-after 'unpack 'raise-plugin-discovery-timeout
              (lambda _
                (substitute* "source/backend/utils/PluginDiscovery.cpp"
                  (("timeNow - fLastMessageTime < 30000")
                   "timeNow - fLastMessageTime < 180000"))))))))))
