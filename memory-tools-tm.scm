;; Copyright (C) 2021 Nathan Paul Schmidt
;;
;; This program is free software: you can redistribute it and/or modify
;; it under the terms of the GNU General Public License as published by
;; the Free Software Foundation; either version 3 of the License, or
;; (at your option) any later version.
;;
;; This program is distributed in the hope that it will be useful, but
;; WITHOUT ANY WARRANTY; without even the implied warranty of
;; MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE. See the
;; GNU General Public License for more details.
;;
;; You should have received a copy of the GNU General Public License
;; along with this program. If not, see https://www.gnu.org/licenses/.

(define-module (memory-tools-tm))

(use-modules (ice-9 match))

(define (artificial-overflow x N)
  (- (bit-extract x 0 N)
     (if (logbit? (1- N) (bit-extract x 0 N))
	 (expt 2 N)
	 0)))

(define (make-memory memory-length initial-value write-func error-type)
  (define memory-vec
    (make-vector memory-length initial-value))
  (define (bound-error? address) (or (> 0 address) (<= memory-length address)))
  (define (read-memory address)
    (when (bound-error? address) (throw 'tm-error error-type address))
    (vector-ref memory-vec address))
  (define (write-memory address value)
    (when (bound-error? address) (throw 'tm-error error-type address))
    (vector-set! memory-vec address (write-func value)))
  (lambda memory-operation
    (match
     memory-operation
     (('read address) (read-memory address))
     (('write address value) (write-memory address value))
     (('length) memory-length)
     (('bound-error? address) (bound-error? address)))))
    
(define (make-instruction-memory memory-length)
  (make-memory memory-length
	       '((instruction-type register-only)
		 (opcode HALT)
		 (r1 0)
		 (r2 0)
		 (r3 0))
	       values
	       'IMEM-ERR))

(define (make-data-memory memory-length memory-width)
  (make-memory memory-length
	       0
	       (lambda (v) (artificial-overflow v memory-width))
	       'DMEM-ERR))

(define (tm-memory-error-handler error-key error-info)
  (display (car error-info) (current-error-port))
  (display " at address " (current-error-port))
  (display (cadr error-info) (current-error-port))
  (newline (current-error-port)))

(export artificial-overflow
	make-instruction-memory
	make-data-memory
	tm-memory-error-handler)
