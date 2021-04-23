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

(define-module (parse-tm))

(use-modules (ice-9 peg) (ice-9 textual-ports) (ice-9 match))

(define-peg-string-patterns
"program <- line * 
line <- WS ( instruction / erroneous / comment / empty ) 
instruction <-- address WS colon WS ( register-only / register-memory )
address <-- [0-9]+
colon < ':'
register-only <-- r-opcode WS r1 WS comma WS r2 WS comma WS r3 WS EOL-comment NL
r-opcode <-- 'IN' / 'OUT' / 'ADD' / 'SUB' / 'MUL' / 'DIV' / 'HALT'
register-memory <-- m-opcode WS r1 WS comma WS offset WS lparen WS r2 WS rparen WS EOL-comment NL
m-opcode <-- 'LDC' / 'LDA' / 'LD' / 'ST' / 'JEQ' / 'JNE' / 'JLT' / 'JLE' / 'JGT' / 'JGE'
lparen < '('
rparen < ')'
offset <-- '-' ? [0-9]+
r1 <-- [0-9]+
r2 <-- [0-9]+
r3 <-- [0-9]+
comma < ','
WS < [ \t] *
NL < [\n]
comment < '*' EOL-comment NL
EOL-comment < (! NL .) *
empty < NL *
erroneous <-- (! NL .) * NL
")

(define (program->assoc p)
  (define (convert-instruction i)
    (match
     i
     (('instruction address (instruction-type . type-attributes))
      (append (list 'instruction
		    (convert-instruction address)
		    (cons 'type instruction-type))
	      (map convert-instruction type-attributes)))
     (((or 'address 'offset 'r1 'r2 'r3) address)
      (cons (car i) (string->number address)))
     (((or 'r-opcode 'm-opcode) opcode)
      (cons 'opcode (string->symbol opcode)))
     (_ i))) ; Allows non-instruction lines to pass through unchanged.
  (map convert-instruction p))

(define (tm-string->tm-assoc tm-string)
  (let ((matched-pattern (match-pattern program tm-string)))
    (if matched-pattern
	(program->assoc (peg:tree matched-pattern))
	#f)))

(define (read-tm-file file-name)
  (if (file-exists? file-name)
      (tm-string->tm-assoc (call-with-input-file file-name get-string-all))
      #f))

(define (instruction->address-value-pair i)
  (cons (cdr (assq 'address (cdr i))) (cdr i)))

(define (tm-program->address-value-pairs p)
  (map instruction->address-value-pair
       (filter (lambda (line) (eq? 'instruction (car line))) p)))

(define (read-tm-line tm-string)
  (let ((matched-line (match-pattern line (string-append tm-string "\n"))))
    (if matched-line
	(tm-program->address-value-pairs
	 (program->assoc (list (peg:tree matched-line))))
	#f)))

(define (tm-opcode? opcode)
  (memq opcode
	'(IN OUT ADD SUB MUL DIV HALT LDC LDA LD ST JEQ JNE JLT JLE JGT JGE)))

(export read-tm-file
	read-tm-line
	tm-opcode?
	instruction->address-value-pair
	tm-program->address-value-pairs)
