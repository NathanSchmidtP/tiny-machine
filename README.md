tiny-machine: A Computer for the Tiny Machine Language
================

This program is a virtual machine which executes programs
written in the Tiny Machine language, as defined by
[Kenneth C. Louden](http://www.cs.sjsu.edu/faculty/louden/)
in his book
[Compiler Construction *Principles and Practice*](http://www.cs.sjsu.edu/faculty/louden/cmptext/).


## USAGE

`./tiny-machine.scm [options] [TM_FILE [CLI_ARG ...]]`

## OPTIONS

| Usage and Information  |                          |
|:-----------------------|:-------------------------|
|```-h, --help```        | Show a help message.     |
|```-i, --interactive``` | Run in interactive mode. |

| Memory Constraint Options |                                                           |
|:--------------------------|:----------------------------------------------------------|
| ```--length-imem=<n>```   | Number of words, `n`, allocated for instruction memory.   |
| ```--length-dmem=<n>```   | Number of words, `n`, allocated for data memory.          |
| ```--length-regs=<n>```   | Number of registers, `n`.                                 |
| ```--width-dmem=<b>```    | Number of bits, `b`, for a word in data memory.           |
| ```--width-regs=<b>```    | Number of bits, `b`, for a register.                      |
| ```--pc-index=<i>```      | Defines the register index, `i`, for the program counter. |

## INTERACTIVE MODE

| Interactive Commands             |                                                           |
|:---------------------------------|:----------------------------------------------------------|
| ```<c, continue> [N=0]```        | Continue program execution, skipping N breakpoints.       |
| ```<s, step> [N=1]```            | Execute up to N instructions, stop for breakpoints.       |
| ```<p, print> <b,r>```           | Print breakpoints (b) or values in registers (r).         |
| ```<p, print> <r,d,i> (A) (N)``` | Print values of specified memory type from A to N.        |
| ```<C, clear> <a,r,d,i,b>```     | Clear contents of selected memory/breaks, or all (a).     |
| ```<b, breakpoint> [N]```        | Add breakpoint at N. Show active values if N not given.   |
| ```<k, delete> (N)```            | Delete breakpoint at N, if there is one.                  |
| ```<S, set> <r/d> (A) (V)```     | Set address A of REGS or DMEM to value V.                 |
| ```<S, set> <b> (N)```           | Alternate syntax to add a breakpoint at N.                |
| ```<S, set> <i>```               | Prompt for TM instruction for IMEM (same syntax as file). |
| ```<j, jump> (A)```              | Set the value in the PC register to A.                    |
| ```<l, load>```                  | Prompt for filename to read into IMEM.                    |
| ```<h, help>```                  | Show this help message.                                   |
| ```<q, quit>```                  | Quit out of TM.                                           |


### Example Interactive Session

```
;;; Add breakpoints at instruction addresses 3, 6, and 8:
you@(TM)> b 6
you@(TM)> b 3
you@(TM)> b 8
;;; Display current breakpoints:
you@(TM)> b
Active breakpoints:
3
6
8
;;; Set DMEM address 1 to 4:
you@(TM)> S d 1 4
;;; Continue program execution,
;;; skipping the first encountered breakpoint:
you@(TM)> c 1
Hit breakpoint at address 3
Hit breakpoint at address 6
;;; Show the state of the registers:
you@(TM)> p r
| 0: 0 | 1: 0 | 2: 0 | 3: 0 | 4: 0 | 5: 0 | 6: 1023 | 7: 6 |
;;; Remove the breakpoint at instruction address 8,
;;; then display the existing breakpoints:
you@(TM)> k 8
you@(TM)> b
Active breakpoints:
3
6
;;; Continue program execution, skipping no breakpoints:
you@(TM)> c
24
HALT
;;; Exit the simulation:
you@(TM)> q
Exiting TM
```
