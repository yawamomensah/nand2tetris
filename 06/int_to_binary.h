#ifndef INT_TO_BINARY
#define INT_TO_BINARY

#include "lookup_table.h"
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

void int_to_binary(char *line, int value, FILE *output_file);
void instruction_to_bits(char *dest, char *comp, char *jump, FILE *output_file);

#endif
