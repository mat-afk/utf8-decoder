; ----------------------------------------------------------------
; files.asm
;
; Gerencia a entrada e saida de arquivos
;
; Implementa:
; |- abre_arquivo
; |- fecha_arquivo
; |- le_byte_arquivo
; |- grava_string_arquivo
;
; Exporta:
; |- abre_arquivo
; |- fecha_arquivo
; |- le_byte_arquivo
; |- grava_string_arquivo
;
; Convencao de chamada (a mesma do enunciado):
;   - os parametros sao passados pela pilha, 8 bytes cada, empilhados
;     do ultimo para o primeiro (o primeiro parametro fica em [rbp + 16]);
;   - quem chama limpa a pilha (add rsp, 8 * n_parametros);
;   - o retorno, quando existe, fica em RAX.
;
; Depende de:
; |- include/io.inc
; ----------------------------------------------------------------

%ifndef FILES_ASM
%define FILES_ASM

section .text

; ----------------------------------------------------------------
; abre_arquivo(char* nome_arquivo, int modo_abertura)
;
; Abre um arquivo com sys_open.
;
; Parametros:
;   [rbp + 16] = nome_arquivo (string terminada em NUL)
;   [rbp + 24] = modo_abertura (0 = leitura;
;                577 = escrita, criacao e truncamento)
;
; Retorna:
;   RAX = descritor do arquivo aberto
;   RAX < 0 em caso de erro
; ----------------------------------------------------------------

global abre_arquivo

abre_arquivo:
    push rbp
    mov rbp, rsp

    mov rax, SYS_OPEN
    mov rdi, [rbp + 16]             ; nome do arquivo
    mov rsi, [rbp + 24]             ; modo de abertura
    mov rdx, FILE_PERMISSIONS       ; 438 (0666 em octal)
    syscall

    mov rsp, rbp
    pop rbp
    ret

; ----------------------------------------------------------------
; fecha_arquivo(int descritor_arquivo)
;
; Fecha um arquivo previamente aberto. Usa sys_close.
;
; Parametros:
;   [rbp + 16] = descritor_arquivo
;
; Retorna:
;   RAX = 0 em caso de sucesso, valor negativo em caso de erro
; ----------------------------------------------------------------

global fecha_arquivo

fecha_arquivo:
    push rbp
    mov rbp, rsp

    mov rax, SYS_CLOSE
    mov rdi, [rbp + 16]             ; descritor
    syscall

    mov rsp, rbp
    pop rbp
    ret

; ----------------------------------------------------------------
; le_byte_arquivo(int descritor_arquivo, char* byte_arq)
;
; Le um byte do arquivo com sys_read.
;
; Parametros:
;   [rbp + 16] = descritor_arquivo
;   [rbp + 24] = endereco onde o byte lido sera guardado
;
; Retorna:
;   RAX = quantidade de bytes lidos (0 indica fim do arquivo)
;   RAX < 0 em caso de erro de leitura
; ----------------------------------------------------------------

global le_byte_arquivo

le_byte_arquivo:
    push rbp
    mov rbp, rsp

    mov rax, SYS_READ
    mov rdi, [rbp + 16]             ; descritor
    mov rsi, [rbp + 24]             ; endereco do byte
    mov rdx, 1                      ; le exatamente 1 byte
    syscall

    mov rsp, rbp
    pop rbp
    ret

; ----------------------------------------------------------------
; grava_string_arquivo(int descritor_arquivo, char* buffer)
;
; Grava no arquivo a string que contem LF e termina em NUL.
; O LF e gravado; o NUL nao.
;
; Parametros:
;   [rbp + 16] = descritor_arquivo
;   [rbp + 24] = buffer (string terminada em NUL)
;
; Retorna:
;   RAX = quantidade total de bytes gravados
;   RAX = -1 em caso de erro de escrita
;
; Variaveis locais:
;   [rbp - 8]  = tamanho da string sem o NUL
;   [rbp - 16] = quantidade de bytes ja gravados
;
; O sys_write e repetido quando grava apenas parte da string. Um retorno
; zero antes do termino tambem e tratado como erro, evitando um loop sem
; progresso. Se ocorrer erro depois de uma escrita parcial, retorna -1.
; ----------------------------------------------------------------

global grava_string_arquivo

grava_string_arquivo:
    push rbp
    mov rbp, rsp
    sub rsp, 16                     ; reserva as variaveis locais

    mov rsi, [rbp + 24]             ; buffer
    mov rdx, rsi                    ; RDX percorre a string ate o NUL

.procura_nul:
    cmp byte [rdx], 0
    je .achou_nul
    inc rdx
    jmp .procura_nul

.achou_nul:
    sub rdx, rsi                    ; RDX = tamanho sem o NUL
    mov [rbp - 8], rdx
    mov qword [rbp - 16], 0         ; ainda nao gravamos nenhum byte

.loop_escrita:
    mov rcx, [rbp - 16]
    cmp rcx, [rbp - 8]
    je .sucesso                     ; todos os bytes foram gravados

    mov rax, SYS_WRITE
    mov rdi, [rbp + 16]             ; descritor
    mov rsi, [rbp + 24]
    add rsi, rcx                    ; primeiro byte ainda nao gravado
    mov rdx, [rbp - 8]
    sub rdx, rcx                    ; quantidade de bytes restante
    syscall

    test rax, rax
    jle .erro                       ; erro ou nenhum progresso

    add [rbp - 16], rax
    jmp .loop_escrita

.sucesso:
    mov rax, [rbp - 8]              ; devolve o tamanho total da string
    jmp .epilogo

.erro:
    mov rax, -1

.epilogo:
    mov rsp, rbp
    pop rbp
    ret

%endif
