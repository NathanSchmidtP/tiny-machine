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

(define-module (tiny-machine driver-tm-go)
  #:use-module (ice-9 match)
  #:export (tm-go))

(define (tm-go step-func timer)
  (define stderr (current-error-port))
  (let tm-go-loop ((step-result (step-func)))
    (match
     step-result
     ('HALT (timer 'increment 'HALT)
	    (display "PROGRAM HALTED\n" stderr)
	    (timer 'display-time)
	    timer)
     (('IMEM-ERR . err-list) (display "Exit on IMEM-ERR\n" stderr) timer)
     (('DMEM-ERR . err-list) (display "Exit on DMEM-ERR\n" stderr) timer)
     (('ZERO-DIV . err-list) (display "Exit on ZERO-DIV\n" stderr) timer)
     (_ (timer 'increment step-result) (tm-go-loop (step-func))))))
