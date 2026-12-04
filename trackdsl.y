%{
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include "trackdsl.h"

extern int yylineno;
extern FILE *yyin;      /*Puntero: donde va a leer Flex, al declararlo con extern lo podemos redirigir en main*/

int yylex(void);
void yyerror(const char *s);

Coche tabla_coches[MAX_COCHES];
int num_coches = 0;     /*Indice de numero de coches guardados*/

Circuito tabla_circuitos[MAX_CIRCUITOS];
int num_circuitos = 0;  /*Indice de numero de circuitos guardados*/

char coches_sim[MAX_COCHES][64];
int num_coches_sim = 0;
%}

%define parse.error verbose

%union{
    double valReal;
    char* valString;
}

%token <valReal> NUMERO 
%token <valString> CADENA

%token COCHE CIRCUITO RECTA CURVA SIMULAR CON
%token POTENCIA PESO TRACCION NEUMATICOS REPARTO_FRENADA MODO
%token LONGITUD RADIO ANGULO DIRECCION
%token IZQUIERDA DERECHA
%token DELANTERA TRASERA TOTAL
%token ECO TURISMO DEPORTIVO SEMISLICK
%token NORMAL SPORT

/*Orden de operadores (de menor a mayor prioridad) */
%left '+' '-'
%left '*' '/'

%type <valReal> expresion   /*Para la reglas intermedias de bison*/

%start programa
%%

programa: lista_bloques ;

lista_bloques: 
      lista_bloques bloque
    | bloque
    ;

bloque: 
      coche
    | circuito
    | simular
    ;

simular:
    SIMULAR CADENA CON {
        num_coches_sim = 0;
    } lista_nombres_coches ';' {
       /* Luego llamaremos a la función de motor.c pasando  (circuito) y coches_sim */
        printf("Simulacion lista: circuito '%s' con %d coche(s)\n", $2, num_coches_sim);
        free($2); 
    }
    ;

lista_nombres_coches:
      lista_nombres_coches ',' CADENA {
        strcpy(coches_sim[num_coches_sim], $3);
        free($3);
        num_coches_sim++;
      }
    | CADENA {
        strcpy(coches_sim[num_coches_sim], $1);
        free($1);
        num_coches_sim++;
      }
    ;

coche: 
    COCHE CADENA '{' {
        /* 1. Al abrir la llave, guardamos el nombre y ponemos valores por defecto */
        strcpy(tabla_coches[num_coches].nombre, $2);
        free($2);
        tabla_coches[num_coches].reparto_frenada = 0.65;
        tabla_coches[num_coches].agarre_lateral = 1.0;
        tabla_coches[num_coches].factor_frenada = 1.0;
        tabla_coches[num_coches].factor_salida = 1.0;
        tabla_coches[num_coches].eficiencia_recta = 1.0;
        tabla_coches[num_coches].factor_modo = 1.0;
      } lista_atributos_coche '}' {
        /* 2. Al cerrar la llave, confirmamos el coche sumando 1 al contador */
        num_coches++;
      }
    ;

lista_atributos_coche: 
      lista_atributos_coche atributo_coche
    | atributo_coche
    ;

atributo_coche: 
      POTENCIA ':' expresion ';'        { tabla_coches[num_coches].potencia = $3; }
    | PESO ':' expresion ';'            { tabla_coches[num_coches].peso = $3; }
    | REPARTO_FRENADA ':' expresion ';' { tabla_coches[num_coches].reparto_frenada = $3; }
    | NEUMATICOS ':' tipo_neumaticos ';'
    | TRACCION ':' tipo_traccion ';'
    | MODO ':' tipo_modo ';'
    ;

tipo_neumaticos:
      ECO       {tabla_coches[num_coches].agarre_lateral = 0.85; tabla_coches[num_coches].factor_frenada = 0.85;}
    | TURISMO   {tabla_coches[num_coches].agarre_lateral = 1.00; tabla_coches[num_coches].factor_frenada = 1.00;}
    | DEPORTIVO {tabla_coches[num_coches].agarre_lateral = 1.15; tabla_coches[num_coches].factor_frenada = 1.12;}
    | SEMISLICK {tabla_coches[num_coches].agarre_lateral = 1.30; tabla_coches[num_coches].factor_frenada = 1.25;}

    ;

tipo_traccion:
      DELANTERA { tabla_coches[num_coches].factor_salida = 0.95; tabla_coches[num_coches].eficiencia_recta = 1.05; }
    | TRASERA   { tabla_coches[num_coches].factor_salida = 1.05; tabla_coches[num_coches].eficiencia_recta = 1.00; }
    | TOTAL     { tabla_coches[num_coches].factor_salida = 1.20; tabla_coches[num_coches].eficiencia_recta = 0.92; }

    ;

tipo_modo:
      ECO       { tabla_coches[num_coches].factor_modo = 0.80; }
    | NORMAL    { tabla_coches[num_coches].factor_modo = 1.00; }
    | SPORT     { tabla_coches[num_coches].factor_modo = 1.15; }

    ;

expresion:
      expresion '+' expresion   { $$ = $1 + $3; }
    | expresion '-' expresion   { $$ = $1 - $3; }
    | expresion '*' expresion   { $$ = $1 * $3; }
    | expresion '/' expresion   { $$ = $1 / $3; }
    | '(' expresion ')'         { $$ = $2; }
    | NUMERO                    { $$ = $1; }
    ;

circuito:
    CIRCUITO CADENA '{' {
        strcpy(tabla_circuitos[num_circuitos].nombre, $2);
        free($2);
        tabla_circuitos[num_circuitos].num_tramos = 0;
    } lista_tramos '}' {
        num_circuitos++;
    }
    ;

lista_tramos:
      lista_tramos tramo
    | tramo
    ;

tramo:
      recta 
    | curva 
    ;

recta:
    RECTA CADENA '{' {
        int t = tabla_circuitos[num_circuitos].num_tramos;
        strcpy(tabla_circuitos[num_circuitos].tramos[t].nombre, $2);
        free($2);
        tabla_circuitos[num_circuitos].tramos[t].es_curva = 0;
    } LONGITUD ':' expresion ';' '}' {
        int t = tabla_circuitos[num_circuitos].num_tramos;
        tabla_circuitos[num_circuitos].tramos[t].longitud = $7;
        tabla_circuitos[num_circuitos].num_tramos++;
    }
    ;

curva:
    CURVA CADENA '{' {
        int t = tabla_circuitos[num_circuitos].num_tramos;
        strcpy(tabla_circuitos[num_circuitos].tramos[t].nombre, $2);
        free($2);
        tabla_circuitos[num_circuitos].tramos[t].es_curva = 1;
    } RADIO ':' expresion ';' ANGULO ':' expresion ';' DIRECCION ':' tipo_direccion ';' '}' {
        int t = tabla_circuitos[num_circuitos].num_tramos;
        tabla_circuitos[num_circuitos].tramos[t].radio = $7;
        tabla_circuitos[num_circuitos].tramos[t].angulo = $11;
        tabla_circuitos[num_circuitos].num_tramos++;
    }
    ;

tipo_direccion:
      IZQUIERDA {
        int t = tabla_circuitos[num_circuitos].num_tramos;
        tabla_circuitos[num_circuitos].tramos[t].direccion = 0;
      }
    | DERECHA {
        int t = tabla_circuitos[num_circuitos].num_tramos;
        tabla_circuitos[num_circuitos].tramos[t].direccion = 1;
      }
    ;
    

%%

int main(int argc, char *argv[]) {
    if (argc == 2) {
        yyin = fopen(argv[1], "r");
        if (!yyin) {
            perror("Error al abrir el fichero");
            return 1;
        }
    }
    if (yyparse() == 0) {
        printf("Analisis completado. Coches: %d | Circuitos: %d\n", num_coches, num_circuitos);
    }
    return 0;
}

void yyerror(const char *s) {
    printf("Error sintactico en linea %d: %s\n", yylineno, s);
}



