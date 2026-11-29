(define-module (noonker home norns-lid)
  #:use-module (gnu home services shepherd)
  #:use-module (gnu packages base)          ; coreutils
  #:use-module (gnu packages bash)          ; bash-minimal
  #:use-module (gnu packages linux)         ; procps
  #:use-module (gnu services)
  #:use-module (guix gexp)
  #:export (norns-lid-inhibit-service))

;;; Commentary:
;;;
;;; Keep the laptop awake with the lid shut while norns is running and a
;;; monome grid or arc is plugged in.  Every few seconds the watcher checks
;;; for matron and for a monome USB device; while both are there it holds an
;;; elogind "handle-lid-switch" block lock (elogind always honours that kind
;;; of lock, whatever LidSwitchIgnoreInhibited says), and it lets go of the
;;; lock as soon as either one goes away.
;;;
;;;   elogind-inhibit --list      shows the lock while it is held
;;;
;;; Code:

(define norns-lid-inhibit-script
  (mixed-text-file
   "norns-lid-inhibit"
   "PATH=" coreutils "/bin:" procps "/bin:/run/current-system/profile/bin\n"
   "
# monome grids and arcs show up as USB devices whose manufacturer string is
# \"monome\"; older FTDI-based ones may only have a serial like m1000123.
monome_present() {
    for d in /sys/bus/usb/devices/*; do
        [ -r \"$d/idVendor\" ] || continue
        case \"$(cat \"$d/manufacturer\" 2>/dev/null)\" in
            *monome*) return 0 ;;
        esac
        if [ \"$(cat \"$d/idVendor\")\" = 0403 ]; then
            case \"$(cat \"$d/serial\" 2>/dev/null)\" in
                m[0-9]*) return 0 ;;
            esac
        fi
    done
    return 1
}

norns_running() {
    pgrep -u \"$(id -u)\" -x matron >/dev/null
}

inhibitor=

release() {
    if [ -n \"$inhibitor\" ]; then
        # elogind-inhibit lets go of the lock when its child exits.
        pkill -P \"$inhibitor\" 2>/dev/null
        wait \"$inhibitor\" 2>/dev/null
        inhibitor=
        echo \"$(date '+%F %T') released lid lock\"
    fi
}

trap 'release; exit 0' TERM INT

while :; do
    if norns_running && monome_present; then
        if [ -z \"$inhibitor\" ] || ! kill -0 \"$inhibitor\" 2>/dev/null; then
            elogind-inhibit --what=handle-lid-switch --mode=block \\
                --who=norns --why='monome grid/arc connected' \\
                sleep infinity &
            inhibitor=$!
            echo \"$(date '+%F %T') holding lid lock (pid $inhibitor)\"
        fi
    else
        release
    fi
    sleep 5 &
    wait $!
done
"))

(define norns-lid-inhibit-service
  (simple-service
   'norns-lid-inhibit
   home-shepherd-service-type
   (list (shepherd-service
          (provision '(norns-lid-inhibit))
          (documentation
           "Ignore the lid switch while norns runs with a monome grid or arc plugged in.")
          (start #~(make-forkexec-constructor
                    (list #$(file-append bash-minimal "/bin/sh")
                          #$norns-lid-inhibit-script)
                    #:log-file (string-append
                                (getenv "HOME")
                                "/.local/var/log/norns-lid-inhibit.log")))
          (stop #~(make-kill-destructor))
          (respawn? #t)))))
