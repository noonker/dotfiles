;; Emanuel Berg's el-gpu (3D, SDL3/OpenGL) and pix-el (2D framebuffer), with
;; the C module they share.  https://dataswamp.org/~incal/el-gpu/
;;
;; Upstream publishes one text file, https://dataswamp.org/~incal/el-gpu/src/as-text.txt,
;; regenerated in place, so this builds a snapshot of it kept in ~/Documents.
;; It states no license.
;;
;; Installed as the commands el-gpu and pix-el, each running its own Emacs like
;; upstream's `make gpu' and `make pix': the module can exit the process, and
;; `pix' turns off modes globally.  pix-el draws on canvas images, new in
;; Emacs 32, hence emacs-next.  The demo's meshes and pictures aren't published,
;; so el-gpu shows only the polyhedra and the HUD.

(define-module (noonker packages el-gpu)
  #:use-module (gnu packages bash)         ; bash-minimal
  #:use-module (gnu packages emacs)        ; emacs-next-pgtk
  #:use-module (gnu packages fonts)        ; font-dejavu
  #:use-module (gnu packages gl)           ; glew, mesa
  #:use-module (gnu packages python)       ; python-minimal
  #:use-module (gnu packages sdl)          ; sdl3
  #:use-module (guix build-system gnu)
  #:use-module (guix gexp)
  #:use-module (guix packages)
  #:export (el-gpu))

(define %el-gpu-source
  (string-append (getenv "HOME") "/Documents/el-gpu-5.5.4.txt"))

(define-public el-gpu
  (package
    (name "el-gpu")
    (version "5.5.4")
    (source (local-file %el-gpu-source "el-gpu-source.txt"))
    (build-system gnu-build-system)
    (arguments
     (list
      #:tests? #f
      #:make-flags
      ;; No -march=native, so the build doesn't depend on the machine.
      #~(list "CC=gcc" "CFLAGS_DEPS=-D_REENTRANT" "OPTINFO="
              "SPEED=-O3 -march=x86-64-v3 -fomit-frame-pointer -fno-math-errno -fno-trapping-math -fopenmp -flto=auto -fvisibility=hidden -fno-semantic-interposition"
              "el-gpu.so")
      #:phases
      #~(modify-phases %standard-phases
          (replace 'unpack
            ;; The file is `tail -n +1 FILES...' output: "==> NAME <==" headers,
            ;; with a blank line before every one but the first.
            (lambda* (#:key source #:allow-other-keys)
              (mkdir "src")
              (chdir "src")
              (call-with-output-file "split.py"
                (lambda (port)
                  (display "
import re, sys
text = open(sys.argv[1], encoding='utf-8').read()
parts = re.split(r'(?:\\A|\\n)==> (\\S+) <==\\n', text)[1:]
for name, body in zip(parts[::2], parts[1::2]):
    if '/' not in name and re.search(r'^Makefile$|\\.(c|h|glsl|el)$', name):
        open(name, 'w', encoding='utf-8').write(body)
" port)))
              (invoke "python3" "split.py" source)))
          (delete 'configure)
          (add-after 'unpack 'fix-paths
            (lambda _
              (substitute* "el-font.c"
                (("/usr/share/fonts/truetype/terminus/TerminusTTF-4.46.0.ttf")
                 (string-append #$(this-package-input "font-dejavu")
                                "/share/fonts/truetype/DejaVuSansMono.ttf")))
              (substitute* "el-shader.c"
                (("\"((vert|frag)(-hud|-pst)?\\.glsl)\"" _ file)
                 (string-append "\"" #$output "/share/el-gpu/" file "\"")))
              ;; Mesa won't make a sampler from a uint64_t, only from a uvec2,
              ;; and the module then segfaults.  NVIDIA takes either.
              (substitute* "frag.glsl"
                (("uint64_t img") "uvec2 img")
                (("^#extension GL_ARB_gpu_shader_int64 : require\n") ""))))
          (add-after 'build 'byte-compile
            (lambda _
              (setenv "HOME" (getcwd))
              (apply invoke "emacs" "-Q" "--batch" "-L" "."
                     "-f" "batch-byte-compile"
                     '("el-gpu.el" "pix.el" "pix-snake.el" "pix-tetris.el"))))
          (add-after 'byte-compile 'check-load
            (lambda _
              (invoke "emacs" "-Q" "--batch" "-L" "." "-l" "el-gpu.elc" "-l" "pix.elc"
                      "-l" "pix-snake.elc" "-l" "pix-tetris.elc" "--eval"
                      "(unless (and (fboundp 'emacs_gpu_init) (fboundp 'canvas-refresh) (commandp 'pix) (commandp 'el-gpu-demo)) (kill-emacs 1))")))
          (replace 'install
            (lambda _
              (let ((share (string-append #$output "/share/el-gpu"))
                    (bin (string-append #$output "/bin")))
                (for-each (lambda (file) (install-file file share))
                          (cons "el-gpu.so"
                                (find-files "." "\\.(el|elc|glsl)$")))
                (mkdir-p bin)
                ;; Name the .elc: plain "el-gpu" would find el-gpu.so first.
                (for-each
                 (lambda (command args)
                   (let ((file (string-append bin "/" command)))
                     (call-with-output-file file
                       (lambda (port)
                         (format port "#!~a
# Thread settings from upstream's Makefile.
export OMP_NUM_THREADS=8 OMP_PLACES=cores OMP_PROC_BIND=close GOMP_SPINCOUNT=200000
exec ~a -Q -D -fg cyan -bg black -L ~a ~a
"
                                 #$(file-append bash-minimal "/bin/sh")
                                 #$(file-append emacs-next-pgtk "/bin/emacs")
                                 share args)))
                     (chmod file #o555)))
                 '("el-gpu" "pix-el")
                 '("-l el-gpu.elc -f el-gpu-demo -f kill-emacs"
                   "-fs -l pix.elc -f pix"))))))))
    (native-inputs (list python-minimal))
    (inputs (list emacs-next-pgtk font-dejavu glew mesa
                  sdl3 sdl3-image sdl3-ttf))
    (supported-systems '("x86_64-linux"))
    (home-page "https://dataswamp.org/~incal/el-gpu/")
    (synopsis "2D and 3D graphics from Emacs Lisp")
    (description "El-gpu draws 3D graphics on the GPU from Emacs Lisp through a
C module using SDL3 and OpenGL.  Pix-el is its 2D companion, an interactive
framebuffer in an Emacs buffer, with snake and Tetris.")
    (license #f)))
