(in-package #:cache-parity)

;;; The live canary talks to Valkey through cache-backend-redis itself: it
;;; connects (:host / :port), sends HELLO 3 and owns the binary UTF-8 RESP3
;;; codec. The same scenario runs against the in-memory cache, and the two
;;; must give the same answers.

(defun call-with-redis-cache (fn &key (host *cache-host*) (port *cache-port*))
  (cache-backend-redis:with-redis-cache (cache :host host :port port
                                               :connect-timeout 2)
    (funcall fn cache)))

(defun %key (run suffix)
  (format nil "parity:~a:~a" run suffix))

(defun cache-scenario (cache)
  "Run the parity steps on CACHE (any cache-protocol backend). → plist of
   what each step returned or signalled."
  (let* ((run (format nil "~d-~d" (get-universal-time) (random 1000000)))
         (k (%key run "k"))
         (n (%key run "n"))
         (utf8 (%key run "ключ-é-☃"))
         (fresh (%key run "fresh"))
         (bad (%key run "bad")))
    (unwind-protect
         (list
          :get (progn (cache-protocol:cache-put cache k "v1")
                      (cache-protocol:cache-get cache k))
          :cas (cache-protocol:cache-cas cache k "v1" "v2")
          :after (cache-protocol:cache-get cache k)
          :incr-1 (cache-protocol:cache-incr cache n)
          :incr-3 (cache-protocol:cache-incr cache n :delta 2)
          :utf8 (progn (cache-protocol:cache-put cache utf8 "значение ☃ é 𝄞")
                       (cache-protocol:cache-get cache utf8))
          :cas-create (cache-protocol:cache-cas cache fresh nil "new" :ttl 60)
          :cas-create-after (cache-protocol:cache-get cache fresh)
          :cas-mismatch (handler-case
                            (progn (cache-protocol:cache-cas cache fresh "nope" "x")
                                   :no-error)
                          (cache-protocol:cache-cas-mismatch () :mismatch))
          :incr-not-integer (progn
                              (cache-protocol:cache-put cache bad "abc")
                              (handler-case
                                  (progn (cache-protocol:cache-incr cache bad)
                                         :no-error)
                                (cache-protocol:cache-error () :cache-error)))
          :missing (cache-protocol:cache-get cache (%key run "missing")))
      (dolist (key (list k n utf8 fresh bad))
        (ignore-errors (cache-protocol:cache-delete cache key))))))

(defun cache-get-put-incr-cas ()
  "The parity scenario against live Valkey."
  (call-with-redis-cache #'cache-scenario))

(defun memory-scenario ()
  "The parity scenario against cache-protocol's in-memory cache."
  (cache-scenario (cache-protocol:make-in-memory-ttl-cache)))
