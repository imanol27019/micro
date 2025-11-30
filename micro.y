%{
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

/* Prototipos y variables externas */
extern FILE *yyin;
int yylex();
void yyerror(const char *s);

/* Incluir el header generado por Bison (contendrá la definición de tipo
   cuando se genere). Esto asegura que el prologo pueda usar `tipo_dato`. */
#include "micro.tab.h"

/* Tabla de símbolos */
typedef struct {
    char *nombre;
    tipo_dato tipo;
    int esConst;
    int valor_int;
    char valor_str[256];
} simbolo;

simbolo tabla[1000];
int cantSimbolos = 0;

int buscar(char *id) {
    for(int i=0; i<cantSimbolos; i++)
        if(strcmp(tabla[i].nombre, id) == 0)
            return i;
    return -1;
}

void declarar(char *id, tipo_dato t, int esConst) {
    if(buscar(id) != -1) {
        printf("Error: la variable %s ya está declarada.\n", id);
        exit(1);
    }
    tabla[cantSimbolos].nombre = strdup(id);
    tabla[cantSimbolos].tipo = t;
    tabla[cantSimbolos].esConst = esConst;
    cantSimbolos++;
}

%}

/* Asegurar que el typedef esté también presente en el header que genera Bison */
%code requires {
    typedef enum { TIPO_INT, TIPO_STRING } tipo_dato;
}

/* Tipos de tokens */
%union {
    int num;
    char *str;
    char *id;
    struct {
        tipo_dato tipo;
        int val_int;
        char val_str[256];
    } expr;
}

/* Palabras reservadas */
%token INICIO FIN LEER ESCRIBIR INT STRING CONST

/* Tokens */
%token ID ENTERO STRING_LITERAL
%token ASIGNACION PUNTOYCOMA COMA
%token PARENIZQUIERDO PARENDERECHO
%token SUMA RESTA

%type <expr> expresion primaria
%type <id> ID
%type <num> ENTERO
%type <str> STRING_LITERAL

%%

objetivo:
      programa
;

programa:
      INICIO listaSentencias FIN
;

listaSentencias:
      /* vacío */
    | listaSentencias sentencia
;

sentencia:
      /* Declaración */
      INT ID PUNTOYCOMA
        { declarar($2, TIPO_INT, 0); }

    | STRING ID PUNTOYCOMA
        { declarar($2, TIPO_STRING, 0); }

    | CONST INT ID ASIGNACION expresion PUNTOYCOMA
        {
            if ($5.tipo != TIPO_INT) {
                printf("Error: constante int %s no puede ser string\n", $3);
                exit(1);
            }
            declarar($3, TIPO_INT, 1);
            tabla[buscar($3)].valor_int = $5.val_int;
        }

    | CONST STRING ID ASIGNACION expresion PUNTOYCOMA
        {
            if ($5.tipo != TIPO_STRING) {
                printf("Error: constante string %s no puede ser int\n", $3);
                exit(1);
            }
            declarar($3, TIPO_STRING, 1);
            strcpy(tabla[buscar($3)].valor_str, $5.val_str);
        }

    /* Asignación */
    | ID ASIGNACION expresion PUNTOYCOMA
        {
            int pos = buscar($1);
            if(pos == -1) {
                printf("Error: variable %s no declarada\n", $1);
                exit(1);
            }
            if(tabla[pos].esConst) {
                printf("Error: no se puede asignar a la constante %s\n", $1);
                exit(1);
            }
            if(tabla[pos].tipo != $3.tipo) {
                printf("Error de tipo en asignación a %s\n", $1);
                exit(1);
            }

            if($3.tipo == TIPO_INT)
                tabla[pos].valor_int = $3.val_int;
            else
                strcpy(tabla[pos].valor_str, $3.val_str);
        }

    /* leer */
    | LEER PARENIZQUIERDO listaIdentificadores PARENDERECHO PUNTOYCOMA
    /* implementación simple */
    | ESCRIBIR PARENIZQUIERDO listaExpresiones PARENDERECHO PUNTOYCOMA
;

listaIdentificadores:
      ID
    | listaIdentificadores COMA ID
;

listaExpresiones:
      expresion
    | listaExpresiones COMA expresion
        {
            if ($3.tipo == TIPO_INT)
                printf("%d ", $3.val_int);
            else
                printf("%s ", $3.val_str);
        }
;

expresion:
      primaria
    | expresion SUMA primaria
        {
            if ($1.tipo != TIPO_INT || $3.tipo != TIPO_INT) {
                printf("Error: suma sólo permitida entre enteros\n");
                exit(1);
            }
            $$.tipo = TIPO_INT;
            $$.val_int = $1.val_int + $3.val_int;
        }
    | expresion RESTA primaria
        {
            if ($1.tipo != TIPO_INT || $3.tipo != TIPO_INT) {
                printf("Error: resta sólo permitida entre enteros\n");
                exit(1);
            }
            $$.tipo = TIPO_INT;
            $$.val_int = $1.val_int - $3.val_int;
        }
;

primaria:
      ID
        {
            int pos = buscar($1);
            if(pos == -1) {
                printf("Error: variable %s no declarada.\n", $1);
                exit(1);
            }
            $$.tipo = tabla[pos].tipo;
            if(tabla[pos].tipo == TIPO_INT)
                $$.val_int = tabla[pos].valor_int;
            else
                strcpy($$.val_str, tabla[pos].valor_str);
        }

    | ENTERO
        {
            $$.tipo = TIPO_INT;
            $$.val_int = $1;
        }

    | STRING_LITERAL
        {
            $$.tipo = TIPO_STRING;
            strcpy($$.val_str, $1);
        }

    | PARENIZQUIERDO expresion PARENDERECHO
        { $$ = $2; }
;

%%

void yyerror(const char *s) {
    printf("Error sintáctico: %s\n", s);
}

int main(int argc, char **argv) {

    if (argc == 2) {
        FILE *f = fopen(argv[1], "r");
        if (!f) {
            printf("No se pudo abrir el archivo %s\n", argv[1]);
            return 1;
        }
        yyin = f;
        yyparse();
        fclose(f);
    }
    else {
        printf("Ingrese código MICRO. Ctrl+D para terminar.\n");
        yyin = stdin;
        yyparse();
    }

    return 0;
}
