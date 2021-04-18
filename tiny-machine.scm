#!/usr/bin/guile -s
!#

;; tiny-machine: a computer for the Tiny Machine language
;; as defined by Kenneth C. Louden
;;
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

(add-to-load-path (dirname (current-filename)))

(use-modules
 (parse-tm)
 (memory-tools-tm)
 (fetch-execute-tm)
 (ice-9 match)
 (ice-9 getopt-long))

(define (tiny-machine)
  (define (display-help)
    (display "\
The Tiny Machine Emulator

USAGE

  ./tiny-machine.scm [options] [TM_FILE [CLI_ARG ...]]

OPTIONS

  Program usage and information: 
  -h, --help        Show this help message.

  Modifying the default memory constraints:
  --length-imem     Number of words allocated for instruction memory.
  --length-dmem     Number of words allocated for data memory.
  --length-regs     Number of registers.

  --width-dmem      Number of bits for a word in data memory.
  --width-regs      Number of bits for a register.

  --pc-index        Defines the register which acts as the program counter.
"))
  (define (str->num? s) (string-every char-set:digit s))
  (let* ((option-spec
	  `((help   (value #f) (single-char #\h))
	    (length-imem (value #t) (predicate ,str->num?))
	    (length-dmem (value #t) (predicate ,str->num?))
	    (length-regs (value #t) (predicate ,str->num?))
	    (width-dmem  (value #t) (predicate ,str->num?))
	    (width-regs  (value #t) (predicate ,str->num?))
	    (pc-index    (value #t) (predicate ,str->num?))))
	 (options (getopt-long (command-line) option-spec))
	 (help-flag   (option-ref options 'help #f))
	 (imem-length (string->number (option-ref options 'length-imem "1024")))
	 (dmem-length (string->number (option-ref options 'length-dmem "1024")))
	 (regs-length (string->number (option-ref options 'length-regs    "8")))
	 (dmem-width  (string->number (option-ref options  'width-dmem   "64")))
	 (regs-width  (string->number (option-ref options  'width-regs   "64")))
	 (index-pc    (string->number (option-ref options    'pc-index    "7")))
	 (IMEM (make-instruction-memory imem-length))
	 (DMEM (make-data-memory dmem-length dmem-width))
	 (REGS (make-data-memory regs-length regs-width))
	 (non-option-args (option-ref options '() #f))
	 (input-tm-file (and (not (null? non-option-args))
			     (read-tm-file (car non-option-args))))
	 (HALT     #f)
	 (IMEM-ERR #f)
	 (DMEM-ERR #f)
	 (ZERO-DIV #f))
    (DMEM 'write 0 (1- (DMEM 'length)))
    (unless (null? non-option-args)
      (let write-args-to-DMEM
	  ((argc 1)
	   (argv (cdr non-option-args)))
	(unless (or (null? argv) (> argc (1- (DMEM 'length))))
	  (let ((number-in (false-if-exception (string->number (car argv)))))
	    (if (and number-in (exact-integer? number-in))
		(begin (DMEM 'write argc number-in)
		       (write-args-to-DMEM (1+ argc) (cdr argv)))
		(write-args-to-DMEM argc (cdr argv)))))))
    (when input-tm-file
      (for-each (lambda (i) (IMEM 'write (car i) (cdr i)))
		(tm-program->address-value-pairs input-tm-file)))

    (when help-flag (display-help))

    (when input-tm-file
      (catch
       'tm-error
       (lambda ()
	 (while
	  (not (or HALT IMEM-ERR DMEM-ERR ZERO-DIV))
	  (match
	   (fetch-execute-cycle IMEM DMEM REGS index-pc)
	   ('HALT (set! HALT #t) (display "PROGRAM HALTED\n"))
	   (_ #t))))
       (lambda (key . args)
	 (match
	  (car args)
	  ('IMEM-ERR (set! IMEM-ERR #t) (tm-memory-error-handler key args))
	  ('DMEM-ERR (set! DMEM-ERR #t) (tm-memory-error-handler key args))
	  ('ZERO-DIV (set! ZERO-DIV #t) (tm-zero-div-error-handler key args))))))))

(tiny-machine)
