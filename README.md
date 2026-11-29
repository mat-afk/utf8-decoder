# Decodificador UTF-8

Decodificador de arquivos em UTF-8 para Unicode, feito em Assembly NASM x86-64 (Linux), para a disciplina Técnicas de Programação (MAC0216) do IME-USP.

O programa lê um arquivo de texto em UTF-8 e grava, em outro arquivo, o code point Unicode de cada caractere em hexadecimal: um por linha, com prefixo `0x` e dígitos maiúsculos (por exemplo, `ç` vira `0xE7` e 😎 vira `0x1F60E`). O LF (`0x0A`) também é convertido e gera a linha `0xA`.

## Requisitos

`nasm`, `ld` e `make` (Linux x86-64).

## Compilar e executar

```sh
make          # gera build/tarefa3
make run      # executa o programa
```

O programa pergunta o nome do arquivo de entrada e o do arquivo de saída:

```
Digite o nome do arquivo de entrada: tests/in/teste2_multibyte.txt
Digite o nome do arquivo de saida: minha_saida.txt
```

Para comparar com a saída esperada:

```sh
diff tests/expected/teste2_multibyte_saida.txt minha_saida.txt
```

Se o `diff` não imprimir nada, os arquivos são iguais.

## Testes

```sh
make test                          # todos os testes (prefixo "teste")
./scripts/run-test.sh teste1       # apenas os testes cujo nome começa com "teste1"
```

Cada `tests/in/<nome>.txt` é comparado com `tests/expected/<nome>_saida.txt`; a saída gerada fica em `tests/out/`.

| Teste | O que cobre |
|-------|-------------|
| `teste1_ascii` a `teste3_misto` | arquivos fornecidos com a tarefa |
| `teste4_limites` | primeiro e último code point de cada faixa (1 a 4 bytes) |
| `teste5_sem_lf` | arquivo sem quebra de linha no final |
| `teste6_vazio` | arquivo vazio (saída vazia) |
| `teste7_linhas` | linhas em branco e o caractere NUL (`0x0`) |

As saídas esperadas dos testes 4 a 7 foram geradas por um programa Python independente (que usa o decodificador UTF-8 do próprio Python), e não pelo código em Assembly.

## Entrega

```sh
make entrega                    # gera tarefa3-Grupo1.asm (código-fonte único, com todos os módulos)
```

## Estrutura

```
src/main.asm                    fluxo principal (passos 1 a 12 do enunciado)
src/io/stdin.asm                le_string, escreve_string
src/io/files.asm                abre_arquivo, fecha_arquivo, le_byte_arquivo, grava_string_arquivo
src/encoding/utf8.asm           decodifica_utf8 (e incorpora_continuacao, auxiliar)
src/conversion/hexadecimal.asm  gera_string_hexadecimal
src/include/*.inc               constantes (chamadas de sistema, máscaras UTF-8)
```

## Convenção de chamada

Todas as funções seguem o enunciado: parâmetros pela pilha, 8 bytes cada, empilhados do último para o primeiro (o primeiro parâmetro fica em `[rbp + 16]`); quem chama limpa a pilha com `add rsp, 8 * n`; o retorno fica em `RAX`.

Cada módulo tem uma guarda de inclusão (`%ifndef`), então pode ser incluído mais de uma vez sem duplicar rótulos. O Makefile junta todos os módulos em `build/tarefa3.asm` com `nasm -E` antes de montar.
