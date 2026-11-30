; ----------------------------------------------------------------
; main.asm
;
; Decodificador UTF-8: lê um arquivo de texto codificado em UTF-8 e
; grava, em outro arquivo, o code point Unicode de cada caractere em
; hexadecimal (um por linha, com prefixo 0x e dígitos maiúsculos).
;
; Fluxo (seção 5 do enunciado):
;   1.  mostra mensagem e lê o nome do arquivo de entrada;
;   2.  mostra mensagem e lê o nome do arquivo de saída;
;   3.  abre o arquivo de entrada para leitura;
;   4.  cria ou sobrescreve o arquivo de saída;
;   5.  lê um byte do arquivo de entrada;
;   6-8. decodifica a sequência UTF-8 e reconstrói o code point;
;   9.  converte o code point para uma string hexadecimal;
;   10. grava a string no arquivo de saída (já com LF);
;   11. repete até o fim do arquivo;
;   12. fecha os arquivos e encerra.
;
; Todas as funções recebem os parâmetros pela pilha (o primeiro
; parâmetro fica no topo) e quem chama limpa a pilha.
; ----------------------------------------------------------------

%include "include/io.inc"
%include "io/stdin.asm"
%include "io/files.asm"
%include "encoding/utf8.asm"
%include "conversion/hexadecimal.asm"

TAM_NOME        equ 256             ; tamanho dos buffers de nome de arquivo

global _start

section .data
msg_entrada:             db "Digite o nome do arquivo de entrada (junto com o caminho relativo. Exemplo: tests/in/[nome do arquivo]): ", 0
msg_saida:               db "Digite o nome do arquivo de saida: ", 0
msg_erro_nome:           db "Erro: nome de arquivo invalido.", 10, 0
msg_erro_abrir_entrada:  db "Erro: nao foi possivel abrir o arquivo de entrada.", 10, 0
msg_erro_abrir_saida:    db "Erro: nao foi possivel abrir o arquivo de saida.", 10, 0
msg_erro_leitura:        db "Erro: falha ao ler o arquivo de entrada.", 10, 0
msg_erro_decodificar:    db "Erro: falha ao ler ou decodificar o arquivo de entrada.", 10, 0
msg_erro_escrita:        db "Erro: falha ao gravar o arquivo de saida.", 10, 0
msg_erro_fechar_entrada: db "Erro: falha ao fechar o arquivo de entrada.", 10, 0
msg_erro_fechar_saida:   db "Erro: falha ao fechar o arquivo de saida.", 10, 0

section .bss
nome_entrada:   resb TAM_NOME       ; nome do arquivo de entrada
nome_saida:     resb TAM_NOME       ; nome do arquivo de saída
fd_entrada:     resq 1              ; descritor do arquivo de entrada (-1 = não aberto)
fd_saida:       resq 1              ; descritor do arquivo de saída (-1 = não aberto)
status_saida:   resq 1              ; 0 = sucesso; 1 = erro
byte_lido:      resq 1              ; último byte lido (cabe 1 byte; o resto é folga)
buffer_hex:     resb 16             ; "0x" + até 6 dígitos + LF + NUL cabem em 10 bytes

section .text

_start:
    ; Descritores negativos indicam que ainda não há arquivo para fechar.
    mov rax, -1
    mov [fd_entrada], rax
    mov [fd_saida], rax
    mov qword [status_saida], 0

    ; 1. Mostra a mensagem e lê o nome do arquivo de entrada
    mov rax, msg_entrada
    push rax
    call escreve_string
    add rsp, 8

    mov rax, TAM_NOME
    push rax                        ; tam_max (2º parâmetro)
    mov rax, nome_entrada
    push rax                        ; buffer (1º parâmetro)
    call le_string
    add rsp, 16
    cmp rax, 0
    jle .erro_nome

    ; 2. Mostra a mensagem e lê o nome do arquivo de saída
    mov rax, msg_saida
    push rax
    call escreve_string
    add rsp, 8

    mov rax, TAM_NOME
    push rax
    mov rax, nome_saida
    push rax
    call le_string
    add rsp, 16
    cmp rax, 0
    jle .erro_nome

    ; 3. Abre o arquivo de entrada para leitura
    mov rax, FILE_READ
    push rax                        ; modo_abertura
    mov rax, nome_entrada
    push rax                        ; nome_arquivo
    call abre_arquivo
    add rsp, 16
    test rax, rax
    js .erro_abrir_entrada
    mov [fd_entrada], rax

    ; 4. Cria ou sobrescreve o arquivo de saída
    mov rax, FILE_WRITE
    push rax
    mov rax, nome_saida
    push rax
    call abre_arquivo
    add rsp, 16
    test rax, rax
    js .erro_abrir_saida
    mov [fd_saida], rax

.proximo_caractere:
    ; 5. Lê o primeiro byte do próximo caractere
    mov qword [byte_lido], 0
    mov rax, byte_lido
    push rax                        ; byte_arq
    push qword [fd_entrada]         ; descritor_arquivo
    call le_byte_arquivo
    add rsp, 16
    test rax, rax
    js .erro_leitura                ; RAX < 0: sys_read falhou
    jz .fim_arquivo                 ; RAX = 0: único encerramento normal
    cmp rax, 1
    jne .erro_leitura               ; a função solicitou exatamente um byte

    ; 6-8. Identifica o tamanho da sequência e reconstrói o code point
    push qword [fd_entrada]         ; descritor_arquivo (2º parâmetro)
    push qword [byte_lido]          ; primeiro_byte (1º parâmetro)
    call decodifica_utf8
    add rsp, 16
    test rax, rax
    js .erro_decodificacao          ; erro de leitura ou sequência incompleta

    ; 9. Converte o code point para hexadecimal (com 0x, LF e NUL)
    mov rcx, buffer_hex
    push rcx                        ; buffer (2º parâmetro)
    push rax                        ; valor (1º parâmetro)
    call gera_string_hexadecimal
    add rsp, 16

    ; 10. Grava a string no arquivo de saída
    mov rax, buffer_hex
    push rax                        ; buffer (2º parâmetro)
    push qword [fd_saida]           ; descritor_arquivo (1º parâmetro)
    call grava_string_arquivo
    add rsp, 16
    test rax, rax
    js .erro_escrita                ; inclusive escrita parcial seguida de erro

    ; 11. Repete até o fim do arquivo
    jmp .proximo_caractere

.fim_arquivo:
    ; Somente EOF chega aqui sem ter configurado um erro anteriormente.
    mov qword [status_saida], 0
    jmp .fechar_saida

.erro_nome:
    mov rax, msg_erro_nome
    jmp .reportar_erro

.erro_abrir_entrada:
    mov rax, msg_erro_abrir_entrada
    jmp .reportar_erro

.erro_abrir_saida:
    mov rax, msg_erro_abrir_saida
    jmp .reportar_erro

.erro_leitura:
    mov rax, msg_erro_leitura
    jmp .reportar_erro

.erro_decodificacao:
    mov rax, msg_erro_decodificar
    jmp .reportar_erro

.erro_escrita:
    mov rax, msg_erro_escrita

.reportar_erro:
    ; RAX aponta para a mensagem específica da falha.
    push rax
    call escreve_string
    add rsp, 8
    mov qword [status_saida], 1

.fechar_saida:
    ; 12. Fecha somente os descritores que chegaram a ser abertos.
    cmp qword [fd_saida], 0
    jl .fechar_entrada

    push qword [fd_saida]
    call fecha_arquivo
    add rsp, 8
    test rax, rax
    jns .fechar_entrada

    ; Uma falha ao fechar a saída também pode indicar perda de dados.
    mov qword [status_saida], 1
    mov rax, msg_erro_fechar_saida
    push rax
    call escreve_string
    add rsp, 8

.fechar_entrada:
    cmp qword [fd_entrada], 0
    jl .sair

    push qword [fd_entrada]
    call fecha_arquivo
    add rsp, 8
    test rax, rax
    jns .sair

    mov qword [status_saida], 1
    mov rax, msg_erro_fechar_entrada
    push rax
    call escreve_string
    add rsp, 8

.sair:
    mov rdi, [status_saida]         ; 0 somente se todo o fluxo foi concluído
    mov rax, SYS_EXIT
    syscall
