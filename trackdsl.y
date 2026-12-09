%{
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include "trackdsl.h"

extern int yylineno;
extern FILE *yyin;      /*Puntero: donde va a leer Flex, al declararlo con extern lo podemos redirigir en main*/

int yylex(void);
void yyerror(const char *s);

/*Funciones auxiliares para la detecciones de incoherencias semanticas(coches o circuitos repetidos)*/
int errores_semanticos = 0;
/*Se podrian quitar de aqui las declaraciones ya que estan en trackdsl.h*/
int buscar_coche(const char *nombre);
int buscar_circuito(const char *nombre);

/*Funciones auxiliares para detectar valores ilogicos en las declaraciones*/
double validar_rango(double val, double min, double max, const char *campo);
double validar_positivo(double val, const char *campo);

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
/* Declaramos Bloques, para que la semantica permita un poco de flexibilidad en los ficheros .trk*/
bloque: 
      coche
    | circuito
    | simular
    ;

simular:
    SIMULAR CADENA CON {
        num_coches_sim = 0;
    } lista_nombres_coches ';' {
       if (buscar_circuito($2) == -1) {
            printf("Error semantico en linea %d: el circuito '%s' no esta declarado.\n", yylineno, $2);
            errores_semanticos++;
        }
        for (int i = 0; i < num_coches_sim; i++) {
            if (buscar_coche(coches_sim[i]) == -1) {
                printf("Error semantico en linea %d: el coche '%s' no esta declarado.\n", yylineno, coches_sim[i]);
                errores_semanticos++;
            }
        }
        if (errores_semanticos == 0) {
            ejecutar_simulacion($2, coches_sim, num_coches_sim);
        }
        free($2); 
    }
    ;
/* Listar todos los coches declarados para la simulacion */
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
        /* Check de que el coche no exista ya, guardamos el nombre y ponemos valores por defecto */
        if (buscar_coche($2) != -1) {
            printf("Error semantico en linea %d: el coche '%s' ya existe.\n", yylineno, $2);
            errores_semanticos++;
        }
        strcpy(tabla_coches[num_coches].nombre, $2);
        free($2);
        tabla_coches[num_coches].reparto_frenada = 0.65;
        tabla_coches[num_coches].agarre_lateral = 1.0;
        tabla_coches[num_coches].factor_frenada = 1.0;
        tabla_coches[num_coches].factor_salida = 1.0;
        tabla_coches[num_coches].eficiencia_recta = 1.0;
        tabla_coches[num_coches].factor_modo = 1.0;
      } lista_atributos_coche '}' {
        /* Al cerrar la llave confirmamos el coche sumando 1 al contador */
        num_coches++;
      }
    ;

lista_atributos_coche: 
      lista_atributos_coche atributo_coche
    | atributo_coche
    ;

atributo_coche: 
      POTENCIA ':' expresion ';'        { tabla_coches[num_coches].potencia = validar_positivo($3, "potencia"); } /* Validamos que los valores sean logicos en linea */
    | PESO ':' expresion ';'            { tabla_coches[num_coches].peso = validar_positivo($3, "peso"); }
    | REPARTO_FRENADA ':' expresion ';' { tabla_coches[num_coches].reparto_frenada = validar_rango($3, 0.0, 1.0, "reparto_frenada"); }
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

/* Pequeña calculadora integrada, para añadir ciertos datos con operaciones en las declaraciones */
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
        if (buscar_circuito($2) != -1) {
            printf("Error semantico en linea %d: el circuito '%s' ya existe.\n", yylineno, $2);
            errores_semanticos++;
        }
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
        tabla_circuitos[num_circuitos].tramos[t].longitud = validar_positivo($7, "longitud");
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
        /* Rigidez semantica, a la hora de dar los atributos de la curva en el .trk, tiene que seguir este orden declarativo */
        tabla_circuitos[num_circuitos].tramos[t].radio = validar_positivo($7, "radio");
        tabla_circuitos[num_circuitos].tramos[t].angulo = validar_rango($11, 0.1, 360.0, "angulo");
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
    /* Comprobacion de errores sematicos para avisar si se corta el programa */
    if (yyparse() == 0) {
        if (errores_semanticos == 0) {
            printf("Analisis completado sin errores. Coches: %d | Circuitos: %d\n", num_coches, num_circuitos);
        } else {
            printf("Compilacion abortada: se encontraron %d error(es) semantico(s).\n", errores_semanticos);
            return 1;
        }
    }

    return 0;
}

/* Comprobacion de la existencia previa de un coche */
int buscar_coche(const char *nombre) {
    for (int i = 0; i < num_coches; i++) {
        if (strcmp(tabla_coches[i].nombre, nombre) == 0) {
            return i; /* Devuelve la posición donde está */
        }
    }
    return -1; /* No existe */
}

/* Comprobacion de la existencia previa de un coche */
int buscar_circuito(const char *nombre) {
    for (int i = 0; i < num_circuitos; i++) {
        if (strcmp(tabla_circuitos[i].nombre, nombre) == 0) {
            return i;
        }
    }
    return -1;
}

/* Comprobacion de la logica de un dato proporcionado */
double validar_positivo(double val, const char *campo) {
    if (val <= 0) {
        printf("Error semantico en linea %d: '%s' debe ser mayor que 0.\n", yylineno, campo);
        errores_semanticos++;
    }
    return val;
}

/* Comprobacion de la logica de un dato proporcionado */
double validar_rango(double val, double min, double max, const char *campo) {
    if (val < min || val > max) {
        printf("Error semantico en linea %d: '%s' debe estar entre %.1f y %.1f.\n", yylineno, campo, min, max);
        errores_semanticos++;
    }
    return val;
}

void yyerror(const char *s) {
    printf("Error sintactico en linea %d: %s\n", yylineno, s);
}



