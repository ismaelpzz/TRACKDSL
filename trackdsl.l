%{
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include "trackdsl.tab.h"
%}

%option yylineno

/* === ZONA DE DEFINICIONES / ALIAS === */

NUMERO      [0-9]    

ENTERO      {NUMERO}+

REAL        {ENTERO}"."{ENTERO}

CADENA_LIT  \"[^"\n]+\"

COMENTARIO  "//".*


%%
{COMENTARIO}      {}      

    /* === 1. Bloques y acciones === */
"COCHE"             { return COCHE; }
"CIRCUITO"          { return CIRCUITO; }
"RECTA"             { return RECTA; }
"CURVA"             { return CURVA; }
"SIMULAR"           { return SIMULAR; }
"CON"               { return CON; }

    /* === 2. Nombres de atributos === */
"potencia"          { return POTENCIA; }
"peso"              { return PESO; }
"traccion"          { return TRACCION; }
"neumaticos"        { return NEUMATICOS; }
"reparto_frenada"   { return REPARTO_FRENADA; }
"modo"              { return MODO; }
"longitud"          { return LONGITUD; }
"radio"             { return RADIO; }
"angulo"            { return ANGULO; }
"direccion"         { return DIRECCION; }

    /* === 3. Valores fijos (opciones) === */
"delantera"         { return DELANTERA; }
"trasera"           { return TRASERA; }
"total"             { return TOTAL; }

"eco"               { return ECO; }     //refiriendose tanto a lo neumaticos como modo de conduccion 
"turismo"           { return TURISMO; }
"deportivo"         { return DEPORTIVO; }
"semislick"         { return SEMISLICK; }

"normal"            { return NORMAL; }
"sport"             { return SPORT; }

"izquierda"         { return IZQUIERDA; }
"derecha"           { return DERECHA; }

    /* === 4. Operadores y símbolos de puntuación === */
"+"|"-"|"*"|"/"     { return yytext[0]; }
"("|")"|"{"|"}"     { return yytext[0]; }
":"|";"|","         { return yytext[0]; }


{REAL}|{ENTERO}     {yylval.valReal = atof(yytext); return NUMERO;}


{CADENA_LIT}        {yylval.valString = strndup(yytext + 1, yyleng -2); return CADENA;}


  /* === 5. Limpieza y finales de línea === */
[ \t\r\n]+      ;             /* Ignoramos los espacios y tabuladores (no hacen nada) */

.           { return yytext[0]; } /* Cualquier carácter raro se lo pasamos a Bison como error */


%%