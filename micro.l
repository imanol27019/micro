%{
#include <stdio.h>
#include <string.h>
#include <stdlib.h>

/* Incluir el header generado por Bison para obtener tokens y tipos */
#include "micro.tab.h"

void yyerror(const char *s);
%}

letter  [a-zA-Z_]
digit   [0-9]
id      {letter}({letter}|{digit})*
string  \"([^"\n]|(\\\"))*\"
ws      [ \t\r\n]+

%%

"inicio"                { return INICIO; }
"fin"                   { return FIN; }
"leer"                  { return LEER; }
"escribir"              { return ESCRIBIR; }
"int"                   { return INT; }
"string"                { return STRING; }
"const"                 { return CONST; }

":="                    { return ASIGNACION; }
";"                     { return PUNTOYCOMA; }
","                     { return COMA; }
"("                     { return PARENIZQUIERDO; }
")"                     { return PARENDERECHO; }
"+"                     { return SUMA; }
"-"                     { return RESTA; }

{string}                { yylval.str = strdup(yytext); return STRING_LITERAL; }
{digit}+                { yylval.num = atoi(yytext); return ENTERO; }
{id}                    { yylval.id = strdup(yytext); return ID; }

{ws}                    { /* ignorar */ }

.                       { printf("Caracter no reconocido: %s\n", yytext); }

%%

int yywrap(){ return 1; }