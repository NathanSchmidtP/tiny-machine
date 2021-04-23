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

(define-module (driver-tm-interactive))

(use-modules
 (ice-9 peg)
 (ice-9 match)
 (ice-9 readline)
 (time-tm)
 (driver-tm-go))

;;; NOTE: file-name does not encompass all legal POSIX filenames.
(define-peg-string-patterns
  "line <- ( WS command WS ) / invalid
command <- continue / step / print / clear / breakpoint / delete-breakpoint / watch / set / jump / load / help / quit
continue <-- continue-str WS N?
continue-str < 'continue' / 'c'
step <-- step-str WS N?
step-str < 'step' / 's'
print <-- print-str WS ((( 'r' / 'd' / 'i' ) delim-ws A delim-ws N ) / 'b' )
print-str < 'print' / 'p'
clear <-- clear-str
clear-str < 'clear' / 'C'
breakpoint <-- breakpoint-str WS N?
breakpoint-str < 'breakpoint' / 'b'
delete-breakpoint <-- delete-str WS N
delete-str < 'delete' / 'k'
watch <-- watch-str WS N
watch-str < 'watch' / 'w'
set <-- set-str WS ( 'r' / 'd' / 'i' ) [ \t]+ A [ \t]+ V
set-str < 'set'
jump <-- jump-str WS A
jump-str < 'jump' / 'j'
load <-- load-str WS file-name
load-str < 'load' / 'l'
file-name <- ( [a-z] / [A-Z] / [0-9] / '.' ) +
help <-- help-str
help-str < 'help' / 'h'
quit <-- quit-str
quit-str < 'quit' / 'q'
WS < [ \t] *
delim-ws < [ \t]+
N <-- [0-9]+
A <-- [0-9]+
V <-- ('-' [1-9] [0-9]*) / [0-9]+
invalid <-- anything
anything < . *
")

(define (make-breakpoints)
  (define breakpoints (list))
  (define (dedupe-breakpoints!)
    (let dedupe-loop ((checked-bps (list)) (rest-bps breakpoints))
      (cond ((null? rest-bps) (set! breakpoints (sort checked-bps <)))
	    ((memv (car rest-bps) (cdr rest-bps))
	     (dedupe-loop checked-bps (cdr rest-bps)))
	    (else (dedupe-loop (cons (car rest-bps) checked-bps) (cdr rest-bps))))))
  (define (add-breakpoints! bps)
    (set! breakpoints (merge breakpoints (sort bps <) <))
    (dedupe-breakpoints!))
  (define (delete-breakpoints! bps)
    (set! breakpoints (filter (lambda (bp) (not (memv bp bps))) breakpoints)))
  (define (breakpoint? bp) (memv bp breakpoints))
  (lambda args
    (match
     args
     (('is-bp? bp) (breakpoint? bp))
     (('add bps ...) (add-breakpoints! bps))
     (('delete bps ...) (delete-breakpoints! bps))
     (('return) breakpoints))))

(define (tm-interactive step-func IMEM DMEM REGS index-pc)
  (define count-ops (make-opcode-iterator))
  (define bps (make-breakpoints))
  (define prompt-str
    (if (getlogin) (string-append (getlogin) "@(TM)> ") "@(TM)> "))
  (let tm-interactive-loop
      ((line-in (match-pattern line (readline prompt-str)))
       (exec-result #f))
    (define (exec-loop r)
      (tm-interactive-loop (match-pattern line (readline prompt-str)) r))
    (if line-in
	(match
	 (peg:tree line-in)
	 ('continue     (exec-loop (tm-go step-func)))
	 (('continue ('N N)) (exec-loop (tm-go step-func)))
	 ('step
	  (let ((ret (step-func)))
	    (display ret) (newline)
	    (exec-loop ret)))
	 (('step ('N N))
	  (let step-loop ((i (string->number N)) (ret #f))
	    (when (and (bps 'is-bp? (REGS 'read index-pc))
		       (not (= i (string->number N))))
	      (display "Hit breakpoint at address ")
	      (display (REGS 'read index-pc)) (newline))
	    (if (and (> i 0)
		     (or (= i (string->number N))
			 (not (bps 'is-bp? (REGS 'read index-pc)))))
		(match
		 ret
		 ((or 'IMEM-ERR 'DMEM-ERR 'ZERO-DIV)
		  (display ret) (newline)
		  (exec-loop ret))
		 ('HALT (count-ops 'increment 'HALT)
			(display ret) (newline)
			(exec-loop ret))
		 (#f (step-loop (1- i) (step-func)))
		 (_ (count-ops 'increment ret)
		    (display ret) (newline)
		    (step-loop (1- i) (step-func))))
		(exec-loop ret))))
	 ((or ('print "b") 'breakpoint)
	  (if (null? (bps 'return))
	      (display "No active breakpoints.\n")
	      (display "Active breakpoints:\n"))
	  (for-each (lambda (b) (display b) (newline)) (bps 'return))
	  (exec-loop exec-result))
	 (('print s ('A a) ('N n))
	  (let ((A (string->number a))
		(N (string->number n))
		(MEM (match s ("i" IMEM) ("d" DMEM) ("r" REGS))))
	    (when (<= A N)
	      (let print-loop ((i A))
		(unless (MEM 'bound-error? i)
		  (display i)
		  (display ": ")
		  (display (MEM 'read i))
		  (newline))
		(when (< i N) (print-loop (1+ i))))))
	  (exec-loop exec-result))
	 (('breakpoint ('N n))
	  (bps 'add (string->number n))
	  (exec-loop exec-result))
	 (('delete-breakpoint ('N n))
	  (bps 'delete (string->number n))
	  (exec-loop exec-result))
	 ('quit (display "Exiting TM\n") exec-result)
	 (_ (write (peg:tree line-in)) (newline) (exec-loop exec-result)))
	(exec-loop exec-result))))

(export tm-interactive)
