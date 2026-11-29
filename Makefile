NASM = nasm
LD = ld

SRC = src/main.asm
BUILD = build

NAME = tarefa3

TARGET = $(BUILD)/$(NAME)
OBJECT = $(BUILD)/$(NAME).o
FLAT = $(BUILD)/$(NAME).asm

.PHONY: all clean run test entrega

all: $(TARGET)

$(BUILD):
	mkdir -p $(BUILD)

$(FLAT): $(SRC) $(shell find src -type f \( -name '*.asm' -o -name '*.inc' \)) | $(BUILD)
	$(NASM) -E -Isrc/ $(SRC) -o $(FLAT)

$(OBJECT): $(FLAT)
	$(NASM) -f elf64 $(FLAT) -o $(OBJECT)

$(TARGET): $(OBJECT)
	$(LD) $(OBJECT) -o $(TARGET)

run: $(TARGET)
	./$(TARGET)

clean:
	rm -rf $(BUILD)

# Roda todos os testes de tests/in contra tests/expected
test: $(TARGET)
	./scripts/run-test.sh teste

# Gera o arquivo-fonte unico de entrega: make entrega GRUPO=3  ->  tarefa3-Grupo3.asm
GRUPO ?= X
entrega: $(FLAT)
	cp $(FLAT) tarefa3-Grupo$(GRUPO).asm
