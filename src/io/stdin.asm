; ----------------------------------------------------------------
; stdin.asm
;
; Faz a entrada e saída de strings pela entrada/saída padrão
;
; Implementa:
; |- le_string
; |- escreve_string
;
; Exporta:
; |- le_string
; |- escreve_string
;
; Convenção de chamada (a mesma do enunciado):
;   - os parâmetros são passados pela pilha, 8 bytes cada, empilhados
;     do último para o primeiro (o primeiro parâmetro fica em [rbp + 16]);
;   - quem chama limpa a pilha (add rsp, 8 * n_parametros);
;   - o retorno, quando existe, fica em RAX.
;
; Depende de:
; |- include/io.inc
; ----------------------------------------------------------------

%ifndef STDIN_ASM
%define STDIN_ASM

section .text

; ----------------------------------------------------------------
; le_string(char* buffer, int tam_max)
;
; Lê uma linha da entrada padrão até ENTER (LF) ou até atingir o
; limite do buffer. Armazena a string terminada em NUL; o LF é
; consumido, mas não é guardado nem contado.
;
; A leitura é feita byte a byte de propósito: se lêssemos um bloco
; grande de uma vez, uma entrada redirecionada (pipe ou arquivo)
; poderia trazer várias linhas juntas e a segunda linha se perderia.
;
; Parâmetros:
;   [rbp + 16] = buffer
;   [rbp + 24] = tam_max (tamanho do buffer, incluindo o NUL;
;                são lidos no máximo tam_max - 1 caracteres)
;
; Retorna:
;   RAX = quantidade de caracteres lidos (sem o LF e sem o NUL)
;   RAX = -1 em caso de erro de leitura ou fim da entrada sem
;         nenhum caractere lido (o buffer fica como string vazia)
;
; Variáveis locais:
;   [rbp - 8]  = quantidade de caracteres já guardados
;   [rbp - 16] = byte lido (apenas o byte menos significativo)
; ----------------------------------------------------------------

global le_string

le_string:
    push rbp
    mov rbp, rsp
    sub rsp, 16                     ; reserva as variáveis locais

    mov qword [rbp - 8], 0          ; ainda não guardamos nenhum caractere

.loop:
    ; Para ao atingir tam_max - 1 caracteres (deixa espaço para o NUL)
    mov rax, [rbp - 8]
    mov rcx, [rbp + 24]
    dec rcx
    cmp rax, rcx
    jge .fim

    ; Lê um byte da entrada padrão
    mov rax, SYS_READ
    mov rdi, STDIN
    lea rsi, [rbp - 16]
    mov rdx, 1
    syscall

    cmp rax, 0
    jl .erro                        ; erro de leitura
    je .eof                         ; fim da entrada

    mov al, [rbp - 16]
    cmp al, 0x0A                    ; ENTER: fim da linha
    je .fim

    ; buffer[contador] = byte lido; contador++
    mov rcx, [rbp + 16]
    mov rdx, [rbp - 8]
    mov [rcx + rdx], al
    inc qword [rbp - 8]
    jmp .loop

.eof:
    ; Fim da entrada: se nada foi lido, é erro; senão, a linha termina aqui
    cmp qword [rbp - 8], 0
    je .erro

.fim:
    mov rax, [rbp - 8]              ; RAX = quantidade de caracteres
    mov rcx, [rbp + 16]
    mov byte [rcx + rax], 0         ; termina a string com NUL
    jmp .epilogo

.erro:
    mov rcx, [rbp + 16]
    mov byte [rcx], 0               ; esvazia o buffer
    mov rax, -1

.epilogo:
    mov rsp, rbp
    pop rbp
    ret

; ----------------------------------------------------------------
; escreve_string(char* buffer)
;
; Escreve na saída padrão uma string terminada em NUL. Usa sys_write.
;
; Parâmetros:
;   [rbp + 16] = buffer (string terminada em NUL)
;
; Retorna:
;   RAX = quantidade de bytes escritos
;   RAX < 0 em caso de erro de escrita
; ----------------------------------------------------------------

global escreve_string

escreve_string:
    push rbp
    mov rbp, rsp

    mov rsi, [rbp + 16]             ; endereço do buffer
    mov rdx, rsi                    ; RDX percorre a string até o NUL

.while:
    cmp byte [rdx], 0               ; chegou ao NUL?
    je .end
    inc rdx
    jmp .while

.end:
    sub rdx, rsi                    ; RDX = tamanho sem o NUL
    mov rax, SYS_WRITE
    mov rdi, STDOUT
    syscall

    mov rsp, rbp
    pop rbp
    ret

%endif
