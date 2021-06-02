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

(define-module (driver-tm-go))

(use-modules (ice-9 match) (time-tm))

(define (tm-go step-func)
  (define count-ops (make-opcode-iterator))
  (let tm-go-loop ((step-result (step-func)))
    (match
     step-result
     ('HALT (count-ops 'increment 'HALT)
	    (display "PROGRAM HALTED\n" (current-error-port))
	    (count-ops 'display-time)
	    (count-ops))
     (('IMEM-ERR . err-list) (display "Exit due to IMEM-ERR\n") (count-ops))
     (('DMEM-ERR . err-list) (display "Exit due to DMEM-ERR\n") (count-ops))
     (('ZERO-DIV . err-list) (display "Exit due to ZERO-DIV\n") (count-ops))
     (_ (count-ops 'increment step-result) (tm-go-loop (step-func))))))

(export tm-go)
