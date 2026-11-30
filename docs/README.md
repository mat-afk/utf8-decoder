# Decodificador UTF-8 em Assembly

Decodificador de arquivos UTF-8 desenvolvido em Assembly NASM x86-64 para Linux, no contexto da disciplina Técnicas de Programação (MAC0216) do IME-USP.

O programa lê um arquivo de texto e grava o code point Unicode de cada caractere em hexadecimal: um por linha, com prefixo `0x`, dígitos maiúsculos e sem zeros desnecessários à esquerda. O byte LF (`0x0A`) também é convertido e gera uma linha `0xA`.

A implementação utiliza chamadas de sistema diretamente e não depende de bibliotecas externas para decodificar UTF-8.

## Exemplo

Para um arquivo contendo `ABç` seguido de uma quebra de linha, a saída é:

```text
0x41
0x42
0xE7
0xA
```

Caracteres de quatro bytes também são processados. Por exemplo, `😎`, representado em UTF-8 pelos bytes `F0 9F 98 8E`, gera:

```text
0x1F60E
```

## Requisitos

- Linux x86-64;
- NASM;
- GNU ld;
- Make;
- Bash e `diff` para executar os testes.

## Compilar e executar

```sh
make          # gera o executável build/tarefa3
make run      # compila, se necessário, e executa
make clean    # remove os artefatos de compilação
```

O programa solicita interativamente o caminho do arquivo de entrada e, em seguida, o caminho do arquivo de saída. A saída é criada ou sobrescrita.

Também é possível fornecer os dois caminhos por entrada redirecionada:

```sh
printf '%s\n%s\n' \
  tests/in/teste2_multibyte.txt \
  minha_saida.txt | ./build/tarefa3

diff tests/expected/teste2_multibyte_saida.txt minha_saida.txt
```

Se o `diff` não imprimir nada, os arquivos são iguais.

## Como funciona

Para cada caractere, o programa:

1. lê o primeiro byte do arquivo;
2. examina seus bits iniciais para identificar uma sequência de 1, 2, 3 ou 4 bytes;
3. lê os bytes de continuação necessários;
4. remove os bits de controle por meio de máscaras;
5. desloca o code point parcial e incorpora os seis bits úteis de cada continuação;
6. converte o code point para hexadecimal maiúsculo com prefixo `0x`;
7. grava a string seguida de LF no arquivo de saída.

O processo termina quando a leitura do próximo primeiro byte retorna zero, indicando fim do arquivo.

## Testes funcionais

```sh
make test                          # todos os testes com prefixo "teste"
./scripts/run-test.sh teste1       # somente os nomes que começam com "teste1"
```

Cada `tests/in/<nome>.txt` é comparado com `tests/expected/<nome>_saida.txt`. Os arquivos produzidos ficam em `tests/out/`.

| Teste                           | O que cobre                                               |
| ------------------------------- | --------------------------------------------------------- |
| `teste1_ascii` a `teste3_misto` | arquivos fornecidos com a tarefa                          |
| `teste4_limites`                | primeiro e último code point de cada faixa de 1 a 4 bytes |
| `teste5_sem_lf`                 | arquivo sem quebra de linha no final                      |
| `teste6_vazio`                  | arquivo vazio e saída vazia                               |
| `teste7_linhas`                 | linhas em branco e caractere NUL (`0x0`)                  |

As saídas esperadas dos testes 4 a 7 foram geradas por um programa Python independente, que utiliza o decodificador UTF-8 do próprio Python, e não pelo código em Assembly.

Esses testes automatizados comparam os arquivos produzidos com as referências. Os testes de erro abaixo são manuais e também verificam o código de saída.

## Códigos de saída e tratamento de erros

| Código | Significado                                                                       |
| ------ | --------------------------------------------------------------------------------- |
| `0`    | Processamento e fechamento dos arquivos concluídos com sucesso                    |
| `1`    | Nome inválido ou falha de abertura, leitura, decodificação, escrita ou fechamento |

Somente uma leitura que retorna zero bytes é tratada como fim normal do arquivo. Erros de leitura e sequências incompletas não são confundidos com EOF.

Em caso de falha, o programa apresenta uma mensagem específica e fecha os arquivos que chegaram a ser abertos. Erros de fechamento também alteram o código de saída para `1`. A gravação repete `sys_write` quando necessário para concluir escritas parciais.

Casos manuais recomendados:

| Caso                                        | Resultado esperado                 |
| ------------------------------------------- | ---------------------------------- |
| Arquivo de entrada inexistente              | Mensagem de abertura e status `1`  |
| Caminho de saída inválido                   | Entrada fechada e status `1`       |
| Diretório informado como arquivo de entrada | Erro de leitura e status `1`       |
| Sequência UTF-8 incompleta                  | Erro de decodificação e status `1` |
| `/dev/full` informado como saída            | Erro de escrita e status `1`       |

Exemplo de teste de escrita:

```sh
printf '%s\n%s\n' \
  tests/in/teste1_ascii.txt \
  /dev/full | ./build/tarefa3

echo "$?"   # resultado esperado: 1
```

## Pressupostos e limites

- Os arquivos fornecidos devem conter UTF-8 válido, conforme o enunciado.
- Sequências incompletas são detectadas como erro, mas não há validação completa de Unicode ou de todas as formas inválidas de UTF-8.
- O arquivo de saída é criado ou truncado no momento da abertura.
- Os caminhos dos arquivos são armazenados em buffers de 256 bytes.
- Uma falha durante o processamento pode deixar um arquivo de saída parcial.

## Funções e convenção de chamada

| Função                       | Retorno em `RAX`                                       |
| ---------------------------- | ------------------------------------------------------ |
| `le_string`                  | Quantidade de caracteres lidos ou `-1`                 |
| `escreve_string`             | Quantidade de bytes escritos ou valor negativo em erro |
| `abre_arquivo`               | Descritor ou valor negativo em erro                    |
| `fecha_arquivo`              | `0` em caso de sucesso ou valor negativo em erro       |
| `le_byte_arquivo`            | `1`, `0` para EOF ou valor negativo em erro            |
| `grava_string_arquivo`       | Total de bytes gravados ou `-1`                        |
| `gera_string_hexadecimal`    | Não possui retorno definido                            |
| `decodifica_utf8` (auxiliar) | Code point ou `-1`                                     |

Todos os parâmetros são passados pela pilha e ocupam 8 bytes. Eles são empilhados do último para o primeiro, fazendo com que o primeiro parâmetro fique em `[rbp + 16]`. Quem chama limpa a pilha com `add rsp, 8 * n`, e os retornos utilizam `RAX`, conforme o enunciado.

Cada módulo possui uma guarda de inclusão (`%ifndef`), evitando duplicação de rótulos quando incluído mais de uma vez. O Makefile usa `nasm -E` para reunir os módulos em `build/tarefa3.asm` antes da montagem.

## Estrutura do projeto

```text
.
├── Makefile
├── LICENSE
├── docs/                         # README.md e relatório final em PDF
│   ├── README.md
│   └── relatorio.pdf
├── scripts/
│   └── run-test.sh               # testes funcionais
├── src/
│   ├── main.asm                  # fluxo principal e tratamento de erros
│   ├── io/
│   │   ├── stdin.asm             # le_string e escreve_string
│   │   └── files.asm             # abertura, leitura, escrita e fechamento
│   ├── encoding/
│   │   └── utf8.asm              # decodificação UTF-8
│   ├── conversion/
│   │   └── hexadecimal.asm       # conversão para hexadecimal
│   └── include/                  # constantes de sistema e máscaras UTF-8
└── tests/
    ├── in/                       # arquivos de entrada
    ├── expected/                 # saídas de referência
    └── out/                      # saídas geradas pelos testes
```

Os diretórios `build/` e `tests/out/` contêm arquivos gerados e estão no `.gitignore`.

## Entrega

O projeto está configurado como **Grupo 1**. Para gerar o arquivo-fonte único com todos os módulos:

```sh
make entrega    # gera tarefa3-Grupo1.asm
```

O arquivo gerado já está pré-processado e pode ser montado sem os demais fontes:

```sh
nasm -f elf64 tarefa3-Grupo1.asm -o tarefa3-Grupo1.o
ld tarefa3-Grupo1.o -o tarefa3-Grupo1
./tarefa3-Grupo1
```

O relatório final, com a identificação dos integrantes, os testes realizados, as dificuldades e a contribuição de cada participante, pode ser acessado [aqui](relatorio.pdf).
