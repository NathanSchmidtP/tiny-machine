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

(define-module (time-tm))

(use-modules (ice-9 match) (parse-tm))

(define (make-opcode-iterator)
  (define opcode-count
    (map (lambda (op) (cons op 0))
	 '(IN OUT ADD SUB MUL DIV HALT LDC LDA LD ST JEQ JNE JLT JLE JGT JGE)))

  (define (opcode-increment opcode)
    (when (tm-opcode? opcode)
      (assq-set! opcode-count opcode (1+ (cdr (assq opcode opcode-count))))))

  (lambda args
    (match
     args
     ('() opcode-count)
     (('steps) (apply + (map cdr opcode-count)))
     (('steps opcode . opcodes)
      (apply + (map (lambda (op) (cdr (assq op opcode-count)))
		    (cons opcode opcodes))))
     (('increment opcode) (opcode-increment opcode))
     (_ #f))))

(export make-opcode-iterator)
