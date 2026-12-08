(in-package #:cache-parity/tests)

(defparameter +expected+
  '(:get "v1" :cas "v2" :after "v2" :incr-1 1 :incr-3 3
    :utf8 "значение ☃ é 𝄞"
    :cas-create "new" :cas-create-after "new" :cas-mismatch :mismatch
    :incr-not-integer :cache-error :missing nil))

(defun %check (r)
  (loop for (key want) on +expected+ by #'cddr
        do (ok (equal want (getf r key)) (format nil "~(~a~)" key))))

(deftest probe-returns-boolean
  (ok (member (tcp-reachable-p *cache-host* *cache-port*) '(t nil))))

(deftest in-memory-scenario
  (%check (memory-scenario)))

(deftest valkey-matches-in-memory
  (cond
    ((not (live-requested-p "CACHE_PARITY"))
     (skip "PARITY=0 or CACHE_PARITY=0 — live Valkey canary skipped"))
    ((not (tcp-reachable-p *cache-host* *cache-port*))
     (skip (format nil "Valkey/Redis unreachable at ~a:~a — live canary skipped"
                   *cache-host* *cache-port*)))
    (t
     (let ((r (cache-get-put-incr-cas)))
       (%check r)
       (ok (equal (memory-scenario) r) "same answers as the in-memory cache")))))
