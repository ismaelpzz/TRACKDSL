#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <math.h>
#include "trackdsl.h"

#define G 9.81
#define PI 3.14159265358979323846
#define K_ACEL 18.0

typedef struct {
    char nombre[64];
    double tiempo_total;
    double vel_tramo[MAX_TRAMOS];    /* Velocidad maxima/paso en m/s */
    double tiempo_tramo[MAX_TRAMOS]; /* Tiempo en cada tramo en s */
    int salio_pista;                 /* 0 = OK, 1 = salida de pista */
    char tramo_fallo[64];            /* Guardamos el nombre de la curva en la que se ha salido de pista*/
} ResultadoCoche;

/* Simula una vuelta completa de un coche sobre un circuito */
static void simular_coche(Coche *c, Circuito *circ, ResultadoCoche *res) {
    strcpy(res->nombre, c->nombre);
    res->tiempo_total = 0.0;
    res->salio_pista = 0;
    res->tramo_fallo[0] = '\0';

    /* Velocidad punta teorica aproximada (m/s) segun potencia */
    double v_top = (140.0 + c->potencia * 0.45) / 3.6;
    double v0 = 0.0; /* Salida parada */

    for (int i = 0; i < circ->num_tramos; i++) {
        Tramo *t = &circ->tramos[i];

        if (t->es_curva) {
            /* --- CURVA: Equilibrio centrifugo --- */
            double v_curva = sqrt(c->agarre_lateral * G * t->radio);
            if (v_curva > v_top) v_curva = v_top; /*Si la curva es tan abierta que puede ir a fondo, que no supere la vel punta*/

            double angulo_rad = t->angulo * (PI / 180.0); /*Pasamos el angulo a radianes*/
            double L_curva = t->radio * angulo_rad;
            double t_curva = L_curva / v_curva;

            res->vel_tramo[i] = v_curva;
            res->tiempo_tramo[i] = t_curva;
            res->tiempo_total += t_curva;
            v0 = v_curva;
        } else {
            /* --- RECTA: MRUA (aceleracion + frenada anticipada) --- */
            double L = t->longitud;
            double a_acel = ((c->potencia * K_ACEL) / c->peso)
                            * c->factor_salida * c->factor_modo * c->eficiencia_recta;

            /* Velocidad al final de la recta si acelerase todo el tramo */
            double v_punta = sqrt(v0 * v0 + 2.0 * a_acel * L);
            if (v_punta > v_top) v_punta = v_top;

            /* Comprobamos si el siguiente tramo es una curva que obliga a frenar */
            int necesita_frenar = 0;
            double v_objetivo = v_punta;
            if (i + 1 < circ->num_tramos && circ->tramos[i + 1].es_curva) { /*Tambien nos asegurarmos que haya siguiente tramo y que efecitvamente sea curva*/
                double v_sig = sqrt(c->agarre_lateral * G * circ->tramos[i + 1].radio);
                if (v_sig < v_punta) {
                    necesita_frenar = 1;
                    v_objetivo = v_sig;
                }
            }

            if (!necesita_frenar) {
                /* Solo acelera (y mantiene v_top si la alcanza) */
                double t_recta = 0.0;
                double d_hasta_top = (v_top * v_top - v0 * v0) / (2.0 * a_acel);

                if (v_punta >= v_top && d_hasta_top < L) {
                    double t_subida = (v_top - v0) / a_acel;
                    double t_crucero = (L - d_hasta_top) / v_top;
                    t_recta = t_subida + t_crucero;
                } else {
                    t_recta = (v_punta - v0) / a_acel;
                }

                res->vel_tramo[i] = v_punta;
                res->tiempo_tramo[i] = t_recta;
                res->tiempo_total += t_recta;
                v0 = v_punta;
            } else {
                /* Deceleracion segun neumaticos y reparto de frenada (optimo 0.65) */
                double a_fren = G * c->factor_frenada * (1.0 - fabs(0.65 - c->reparto_frenada));

                /* Comprobacion fisica: puede frenar desde v0 antes de la curva?, solo se saldra en circuitos extremos */
                if (v0 > v_objetivo) {
                    double d_fren_min = (v0 * v0 - v_objetivo * v_objetivo) / (2.0 * a_fren);
                    if (d_fren_min > L) {
                        res->salio_pista = 1;
                        strcpy(res->tramo_fallo, circ->tramos[i + 1].nombre);
                        return;
                    }
                }

                /* Punto exacto de transicion entre aceleracion (d1) y frenada (L - d1) */
                double d1 = (v_objetivo * v_objetivo - v0 * v0 + 2.0 * a_fren * L)
                            / (2.0 * (a_acel + a_fren));
                double v_pico = sqrt(v0 * v0 + 2.0 * a_acel * d1);
                if (v_pico > v_top) v_pico = v_top;

                double t_acel = (v_pico - v0) / a_acel;
                double t_fren = (v_pico - v_objetivo) / a_fren;
                double t_recta = t_acel + t_fren;

                res->vel_tramo[i] = v_pico;
                res->tiempo_tramo[i] = t_recta;
                res->tiempo_total += t_recta;
                v0 = v_objetivo;
            }
        }
    }
}

void ejecutar_simulacion(const char *nombre_circuito, char coches_sim[][64], int num_coches_sim) {

    /*Buscamos el circuito por su nombre*/
    int idx_circ = buscar_circuito(nombre_circuito);
    Circuito *circ = &tabla_circuitos[idx_circ];

    ResultadoCoche resultados[MAX_COCHES];

    printf("\n========================================================\n");
    printf(" SIMULACION: %s (%d tramos)\n", circ->nombre, circ->num_tramos);
    printf("========================================================\n");

    for (int i = 0; i < num_coches_sim; i++) {
        /*Buscamos cada coche por su nombre*/
        int idx_coche = buscar_coche(coches_sim[i]);
        Coche *c = &tabla_coches[idx_coche];

        simular_coche(c, circ, &resultados[i]);

        printf("\n[%s] (%.0f CV | %.0f kg)\n", c->nombre, c->potencia, c->peso);
        if (resultados[i].salio_pista) {
            printf("  [!] ERROR FISICO: Salida de pista al llegar a '%s' (distancia de frenada insuficiente)\n",
                   resultados[i].tramo_fallo); /*Damos el nombre de la curva en la que se salio*/
        } else {
            for (int t = 0; t < circ->num_tramos; t++) {
                printf("  - %-15s | Vel: %6.1f km/h | Tiempo: %5.2f s\n",
                       circ->tramos[t].nombre,
                       resultados[i].vel_tramo[t] * 3.6, /*Transformacion a km/h*/
                       resultados[i].tiempo_tramo[t]);
            }
            printf("  >> TIEMPO TOTAL: %.2f s\n", resultados[i].tiempo_total);
        }
    }
    printf("\n");
}