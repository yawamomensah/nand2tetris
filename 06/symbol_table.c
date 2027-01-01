#include "symbol_table.h"
#include <stdio.h>
#include <stdlib.h>
#include <string.h>


// The 23 predefined symbols of the Hack ISA
const Symbol PredefinedSymbols[] = {
    {"R0", 0, NULL},         {"R1", 1, NULL},      {"R2", 2, NULL},
    {"R3", 3, NULL},         {"R4", 4, NULL},      {"R5", 5, NULL},
    {"R6", 6, NULL},         {"R7", 7, NULL},      {"R8", 8, NULL},
    {"R9", 9, NULL},         {"R10", 10, NULL},    {"R11", 11, NULL},
    {"R12", 12, NULL},       {"R13", 13, NULL},    {"R14", 14, NULL},
    {"R15", 15, NULL},       {"SP", 0, NULL},      {"LCL", 1, NULL},
    {"ARG", 2, NULL},        {"THIS", 3, NULL},    {"THAT", 4, NULL},
    {"SCREEN", 16384, NULL}, {"KBD", 24576, NULL},
};

int predef_table_size =
    sizeof(PredefinedSymbols) / sizeof(PredefinedSymbols[0]);

// Symbol Table Implementation - Hash Table
Symbol *SymbolTable[TABLE_SIZE] = {NULL};

// hash function
unsigned long hash_function(char *str) {
  unsigned long hash = 5381;
  int c;

  while ((c = *str++)) {
    hash = ((hash << 5) + hash) + c;
  }
  return hash % TABLE_SIZE;
}

// initial setup for symbol table
void add_predefined_symbols() {
  int i;

  for (i = 0; i < predef_table_size; i++)
    addEntry(PredefinedSymbols[i].name, PredefinedSymbols[i].address);
}

// symbol table constructor
void create_symbol_table() { add_predefined_symbols(); }

// function to check if proposed entry exists
int in_table(char *entry) {
  unsigned long key = hash_function(entry);

  Symbol *ptr = SymbolTable[key];
  while (ptr) {
    if (strcmp(ptr->name, entry) == 0)
      return 1;
    ptr = ptr->next;
  }
  return 0;
}

int get_address(char *entry) {
  unsigned long key = hash_function(entry);

  Symbol *ptr = SymbolTable[key];
  while (ptr) {
    if (strcmp(ptr->name, entry) == 0)
      return ptr->address;
    ptr = ptr->next;
  }
  return -1;
}

void addEntry(char *name, int address) {
  unsigned long key = hash_function(name);

  if (in_table(name) == 0) {
    Symbol *new_node = malloc(sizeof(Symbol));

    if (!new_node) {
      fprintf(stderr, "Malloc allocation error\n");
      exit(1);
    }

    new_node->name = strdup(name);
    if (!new_node->name) {
      free(new_node);
      fprintf(stderr, "Symbol name allocation error\n");
      exit(1);
    }
    new_node->address = address;
    new_node->next = SymbolTable[key];
    SymbolTable[key] = new_node;
  }
}

void free_symbol_table() {
  int i;
  Symbol *current, *temp;

  for (i = 0; i < TABLE_SIZE; i++) {
    current = SymbolTable[i];

    while (current != NULL) {
      temp = current;
      current = current->next;

      free(temp->name);
      free(temp);
    }

    SymbolTable[i] = NULL;
  }
}
