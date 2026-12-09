#ifndef TRACKDSL_H
#define TRACKDSL_H

#define MAX_COCHES 20
#define MAX_CIRCUITOS 10
#define MAX_TRAMOS 50

typedef struct {
    char nombre[64];
    double potencia;
    double peso;
    double reparto_frenada;
    double agarre_lateral;   /* Según eco/turismo/deportivo/semislick */
    double factor_frenada;   /* Según eco/turismo/deportivo/semislick */
    double factor_salida;    /* Según delantera/trasera/total */
    double eficiencia_recta; /* Según delantera/trasera/total */
    double factor_modo;      /* Según eco/normal/sport */
} Coche;

typedef struct {
    char nombre[64];
    int es_curva;            /* 0 = RECTA, 1 = CURVA */
    double longitud;
    double radio;
    double angulo;
    int direccion;           /* 0 = IZQUIERDA, 1 = DERECHA*/
} Tramo;

typedef struct {
    char nombre[64];
    Tramo tramos[MAX_TRAMOS];
    int num_tramos;
} Circuito;

/* Tablas de símbolos globales que compartiremos entre Bison y motor.c */
extern Coche tabla_coches[MAX_COCHES];
extern int num_coches;

extern Circuito tabla_circuitos[MAX_CIRCUITOS];
extern int num_circuitos;

/* Funciones de búsqueda definidas en trackdsl.y */
int buscar_coche(const char *nombre);
int buscar_circuito(const char *nombre);
/* Función principal del motor físico definida en motor.c */
void ejecutar_simulacion(const char *nombre_circuito, char coches_sim[][64], int num_coches_sim);

#endif