(define-module (noonker home borgmatic)
  #:use-module (gnu home services mcron)
  #:use-module (gnu packages)
  #:use-module (gnu services)
  #:use-module (guix gexp)
  #:export (borgmatic-backup-service))

;; Runs borgmatic daily at 02:00. Logs to ~/.local/var/log/borgmatic.log.
;; Prerequisites before first run:
;;   1. Add your SSH public key to BorgBase (borgbase.com → Keys).
;;   2. Create a repository on BorgBase, store the SSH clone URL in pass:
;;        pass insert borgbase/music-repo
;;   3. Store the encryption passphrase:
;;        pass insert borgbase/music-passphrase
;;   4. Initialise the remote repo once:
;;        borgmatic init --encryption repokey-blake2

(define borgmatic-backup-service
  (simple-service 'borgmatic-backup
                  home-mcron-service-type
                  (list
                   #~(job "0 2 * * *"
                          (string-append
                           "BORGBASE_MUSIC_REPO=$(pass show borgbase/music-repo) "
                           #$(file-append (specification->package "borgmatic")
                                          "/bin/borgmatic")
                           " --verbosity 1"
                           " --log-file "
                           (getenv "HOME")
                           "/.local/var/log/borgmatic.log")))))
