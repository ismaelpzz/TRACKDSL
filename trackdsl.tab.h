/* A Bison parser, made by GNU Bison 3.8.2.  */

/* Bison interface for Yacc-like parsers in C

   Copyright (C) 1984, 1989-1990, 2000-2015, 2018-2021 Free Software Foundation,
   Inc.

   This program is free software: you can redistribute it and/or modify
   it under the terms of the GNU General Public License as published by
   the Free Software Foundation, either version 3 of the License, or
   (at your option) any later version.

   This program is distributed in the hope that it will be useful,
   but WITHOUT ANY WARRANTY; without even the implied warranty of
   MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
   GNU General Public License for more details.

   You should have received a copy of the GNU General Public License
   along with this program.  If not, see <https://www.gnu.org/licenses/>.  */

/* As a special exception, you may create a larger work that contains
   part or all of the Bison parser skeleton and distribute that work
   under terms of your choice, so long as that work isn't itself a
   parser generator using the skeleton or a modified version thereof
   as a parser skeleton.  Alternatively, if you modify or redistribute
   the parser skeleton itself, you may (at your option) remove this
   special exception, which will cause the skeleton and the resulting
   Bison output files to be licensed under the GNU General Public
   License without this special exception.

   This special exception was added by the Free Software Foundation in
   version 2.2 of Bison.  */

/* DO NOT RELY ON FEATURES THAT ARE NOT DOCUMENTED in the manual,
   especially those whose name start with YY_ or yy_.  They are
   private implementation details that can be changed or removed.  */

#ifndef YY_YY_TRACKDSL_TAB_H_INCLUDED
# define YY_YY_TRACKDSL_TAB_H_INCLUDED
/* Debug traces.  */
#ifndef YYDEBUG
# define YYDEBUG 0
#endif
#if YYDEBUG
extern int yydebug;
#endif

/* Token kinds.  */
#ifndef YYTOKENTYPE
# define YYTOKENTYPE
  enum yytokentype
  {
    YYEMPTY = -2,
    YYEOF = 0,                     /* "end of file"  */
    YYerror = 256,                 /* error  */
    YYUNDEF = 257,                 /* "invalid token"  */
    NUMERO = 258,                  /* NUMERO  */
    CADENA = 259,                  /* CADENA  */
    COCHE = 260,                   /* COCHE  */
    CIRCUITO = 261,                /* CIRCUITO  */
    RECTA = 262,                   /* RECTA  */
    CURVA = 263,                   /* CURVA  */
    SIMULAR = 264,                 /* SIMULAR  */
    CON = 265,                     /* CON  */
    POTENCIA = 266,                /* POTENCIA  */
    PESO = 267,                    /* PESO  */
    TRACCION = 268,                /* TRACCION  */
    NEUMATICOS = 269,              /* NEUMATICOS  */
    REPARTO_FRENADA = 270,         /* REPARTO_FRENADA  */
    MODO = 271,                    /* MODO  */
    LONGITUD = 272,                /* LONGITUD  */
    RADIO = 273,                   /* RADIO  */
    ANGULO = 274,                  /* ANGULO  */
    DIRECCION = 275,               /* DIRECCION  */
    IZQUIERDA = 276,               /* IZQUIERDA  */
    DERECHA = 277,                 /* DERECHA  */
    DELANTERA = 278,               /* DELANTERA  */
    TRASERA = 279,                 /* TRASERA  */
    TOTAL = 280,                   /* TOTAL  */
    ECO = 281,                     /* ECO  */
    TURISMO = 282,                 /* TURISMO  */
    DEPORTIVO = 283,               /* DEPORTIVO  */
    SEMISLICK = 284,               /* SEMISLICK  */
    NORMAL = 285,                  /* NORMAL  */
    SPORT = 286                    /* SPORT  */
  };
  typedef enum yytokentype yytoken_kind_t;
#endif

/* Value type.  */
#if ! defined YYSTYPE && ! defined YYSTYPE_IS_DECLARED
union YYSTYPE
{
#line 35 "trackdsl.y"

    double valReal;
    char* valString;

#line 100 "trackdsl.tab.h"

};
typedef union YYSTYPE YYSTYPE;
# define YYSTYPE_IS_TRIVIAL 1
# define YYSTYPE_IS_DECLARED 1
#endif


extern YYSTYPE yylval;


int yyparse (void);


#endif /* !YY_YY_TRACKDSL_TAB_H_INCLUDED  */
