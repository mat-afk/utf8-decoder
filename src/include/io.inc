%ifndef IO_INC
%define IO_INC

SYS_READ        equ 0
SYS_WRITE       equ 1
SYS_OPEN        equ 2
SYS_CLOSE       equ 3
SYS_EXIT        equ 60

FILE_READ           equ 0
FILE_WRITE          equ 577
FILE_PERMISSIONS    equ 438

STDIN           equ 0
STDOUT          equ 1
STDERR          equ 2

%endif
