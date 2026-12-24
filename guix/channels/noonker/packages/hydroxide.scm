(define-module (noonker packages hydroxide)
  #:use-module ((guix licenses) #:prefix license:)
  #:use-module (guix packages)
  #:use-module (guix git-download)
  #:use-module (guix build-system go)
  #:use-module (gnu packages golang-crypto)
  #:use-module (gnu packages golang-web)
  #:use-module (gnu packages golang-xyz)
  #:use-module (gnu packages mail))

;; Upstream Guix still points at the archived GitHub mirror (v0.2.32).
;; This overrides it to v0.2.33 from the canonical Codeberg repo, which
;; adds interactive human-verification (CAPTCHA) handling to `hydroxide auth`.
(define-public hydroxide
  (package
    (inherit (@ (gnu packages mail) hydroxide))
    (version "0.2.33")
    (source
     (origin
       (method git-fetch)
       (uri (git-reference
             (url "https://codeberg.org/emersion/hydroxide")
             (commit (string-append "v" version))))
       (file-name (git-file-name "hydroxide" version))
       (sha256
        (base32 "0rrw8n83ql6prdf4zmsnp7x34bx8bzm342khfnjl3wvp1pcwa28z"))))
    (home-page "https://codeberg.org/emersion/hydroxide")))
