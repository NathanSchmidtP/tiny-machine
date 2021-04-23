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
