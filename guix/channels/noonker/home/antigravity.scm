(define-module (noonker home antigravity)
  #:use-module (guix gexp)
  #:export (antigravity-skills-file))

;; Antigravity reads global customizations from ~/.gemini/config.

;; skills.json, which makes Antigravity scan DIRECTORY for skills.  It reads
;; them in place, so edits there don't need a reconfigure.
(define (antigravity-skills-file directory)
  (plain-file "antigravity-skills.json"
              (string-append "{ \"entries\": [ { \"path\": \"" directory
                             "\" } ] }\n")))
