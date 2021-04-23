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
 (parse-tm)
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
  (define (at-bp?) (bps 'is-bp? (REGS 'read index-pc)))
  (define prompt-str
    (if (getlogin) (string-append (getlogin) "@(TM)> ") "@(TM)> "))
  (let tm-interactive-loop
      ((line-in (match-pattern line (readline prompt-str))))
    (define (exec-loop)
      (tm-interactive-loop (match-pattern line (readline prompt-str))))
    (define (step N)
      (let step-loop ((n N))
	(if (> n 0)
	    (let ((step-ret (step-func)))
	      (count-ops 'increment step-ret)
	      (match
	       step-ret
	       ((or 'HALT 'IMEM-ERR 'DMEM-ERR 'ZERO-DIV)
		(display step-ret) (newline)
		step-ret)
	       (_ (cond ((at-bp?) (display "Hit breakpoint\n") step-ret)
			(else (step-loop (1- n)))))))
	    #f)))
    (define (continue-exec N)
      (let continue-loop ((n N))
	(if (>= n 0)
	    (let ((step-ret (step-func)))
	      (count-ops 'increment step-ret)
	      (match
	       step-ret
	       ((or 'HALT 'IMEM-ERR 'DMEM-ERR 'ZERO-DIV)
		(display step-ret) (newline)
		step-ret)
	       (_ (cond ((at-bp?)
			 (display "Hit breakpoint\n")
			 (continue-loop (1- n)))
			(else (continue-loop n))))))
	    #f)))
    (if line-in
	(match
	 (peg:tree line-in)
	 ('continue (continue-exec 0) (exec-loop))
	 (('continue ('N N)) (continue-exec (string->number N)) (exec-loop))
	 ('step (step 1) (exec-loop))
	 (('step ('N N)) (step (string->number N)) (exec-loop))
	 ((or ('print "b") 'breakpoint)
	  (if (null? (bps 'return))
	      (display "No active breakpoints.\n")
	      (display "Active breakpoints:\n"))
	  (for-each (lambda (b) (display b) (newline)) (bps 'return))
	  (exec-loop))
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
	  (exec-loop))
	 (('breakpoint ('N n))
	  (bps 'add (string->number n))
	  (exec-loop))
	 (('delete-breakpoint ('N n))
	  (bps 'delete (string->number n))
	  (exec-loop))
	 ('quit (display "Exiting TM\n") (count-ops))
	 (_ (write (peg:tree line-in)) (newline) (exec-loop)))
	(exec-loop))))

(export tm-interactive)
