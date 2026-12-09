(defsystem "cache-parity"
  :version "0.1.1"
  :description "Interop canary: cache-backend-redis vs dockerized Valkey/Redis"
  :author "Nikolai Matiushev"
  :license "MIT"
  :depends-on ((:version "cache-protocol" "0.2.0")
               (:version "cache-backend-redis" "0.3.0")
               "usocket"
               "uiop")
  :serial t
  :pathname "src"
  :components ((:file "package")
               (:file "probe")
               (:file "valkey")
               (:file "report"))
  :in-order-to ((test-op (test-op "cache-parity/tests"))))

(defsystem "cache-parity/tests"
  :depends-on ("cache-parity" "rove")
  :pathname "tests"
  :serial t
  :components ((:file "package")
               (:file "live"))
  :perform (test-op (o c)
             (unless (symbol-call :rove :run c)
               (error "cache-parity tests failed"))))
