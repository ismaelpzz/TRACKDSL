# Memoria del Proyecto: TrackDSL
**Asignatura:** Procesamiento de Lenguajes (UDC)  
**Autor:** Ismael López González  

---

## 1. Descripción general y objetivos del proyecto

**TrackDSL** es un lenguaje específico de dominio (DSL) diseñado para describir configuraciones mecánicas de vehículos y trazados geométricos de circuitos, con el objetivo de simular el comportamiento dinámico de uno o varios coches sobre un mismo recorrido y generar un informe visual de telemetría en formato HTML/SVG.

Los objetivos principales del compilador son:
* **Definición declarativa:** Permitir al usuario modelar vehículos (potencia, masa, tipo de tracción, compuesto de neumáticos, reparto de frenada y modo de conducción) y circuitos compuestos por secuencias ordenadas de rectas y curvas.
* **Validación semántica y física:** Comprobar que no existan entidades duplicadas ni referencias sin declarar, verificar rangos mecánicos coherentes y detectar errores físicos dinámicos durante la simulación (como salidas de pista por distancia de frenada insuficiente antes de una curva).
* **Generación de código visual:** Traducir los resultados de la simulación física en un informe autocontenido (`telemetria.html`) que incluya el plano vectorial 2D del circuito coloreado por exigencia dinámica, una gráfica comparativa de velocidades sector a sector y una tabla resumen de tiempos parciales y totales.

---

## 2. Arquitectura y estructura de ficheros

Para mantener el código modular, legible y fácil de depurar, el proyecto se divide en los siguientes archivos:
* `trackdsl.l`: Especificación del analizador léxico en Flex.
* `trackdsl.y`: Gramática libre de contexto en Bison y gestión de acciones semánticas.
* `trackdsl.h`: Definición de las estructuras de datos en C (`Coche`, `Tramo`, `Circuito`) que actúan como tabla de símbolos.
* `motor.c`: Módulo auxiliar en C encargado de los cálculos físicos (`<math.h>`) y de la generación del fichero de salida `telemetria.html`.
* `Makefile`: Automatización de la compilación con Flex, Bison (`-d -v` para inspeccionar conflictos) y GCC (`-lm` para enlazar la librería matemática).

---

## 3. Diseño del Analizador Léxico (`trackdsl.l`)

El analizador léxico se ha implementado mediante Flex activando la directiva `%option yylineno` para mantener el seguimiento automático del número de línea actual y poder localizar cualquier error léxico, sintáctico o semántico con precisión.

### 3.1. Categorías léxicas y tokens
El lenguaje reconoce cinco grandes grupos de componentes léxicos:
1. **Palabras reservadas de estructura:** `COCHE`, `CIRCUITO`, `RECTA`, `CURVA`, `SIMULAR` y `CON`, que delimitan las declaraciones de entidades y las órdenes de simulación.
2. **Identificadores de atributos:** `potencia`, `peso`, `traccion`, `neumaticos`, `reparto_frenada`, `modo`, `longitud`, `radio`, `angulo` y `direccion`.
3. **Valores enumerados del dominio:** Opciones predefinidas que evitan errores tipográficos en parámetros categóricos (`delantera`, `trasera`, `total`, `eco`, `turismo`, `deportivo`, `semislick`, `normal`, `sport`, `izquierda` y `derecha`).
4. **Literales:**
   * **Numéricos (`NUMERO`):** Mediante alias previos (`ENTERO` y `REAL`), Flex reconoce tanto valores enteros (`196`) como decimales (`0.85`). Ambos patrones se unifican bajo un único token `NUMERO` y se convierten directamente a punto flotante (`double`) mediante `atof(yytext)` almacenándose en `yylval.valReal`. Esta unificación evita duplicar reglas aritméticas y de asignación en la gramática de Bison.
   * **Cadenas de texto (`CADENA`):** Definidas mediante el alias `\"[^"\n]+\"`, permiten asignar nombres propios a vehículos, circuitos y sectores sin colisionar con las palabras reservadas del lenguaje. Antes de pasar el token al analizador sintáctico, Flex recorta las comillas inicial y final mediante `strndup(yytext + 1, yyleng - 2)` para entregar el identificador limpio en `yylval.valString`.
5. **Operadores y delimitadores:** Los operadores aritméticos (`+`, `-`, `*`, `/`) y los símbolos estructurales (`(`, `)`, `{`, `}`, `:`, `;`, `,`) devuelven directamente su valor ASCII (`yytext[0]`), simplificando la definición de tokens en Bison.

### 3.2. Tratamiento de comentarios y errores léxicos
* **Comentarios:** Se soportan comentarios de una sola línea iniciados por `//` (`"//".*`), situados al inicio de la sección de reglas para asegurar que tengan prioridad sobre el operador de división `/`. Tanto los comentarios como los espacios en blanco y tabuladores se descartan sin generar tokens.
* **Detección de errores:** Cualquier carácter no contemplado en las reglas anteriores cae en la regla comodín `.` al final del fichero, que devuelve `yytext[0]` para que el analizador sintáctico informe del carácter inesperado junto con el número de línea almacenado en `yylineno`.

---

## 4. Estructuras de datos y Tabla de Símbolos (`trackdsl.h`)

Para desacoplar el análisis sintáctico del motor de simulación física y generación gráfica, las estructuras de datos se han centralizado en la cabecera `trackdsl.h`:

* **`Coche`:** Almacena el identificador del vehículo, sus parámetros directos (`potencia`, `peso`, `reparto_frenada`) y los coeficientes físicos derivados de las opciones categóricas (`agarre_lateral`, `factor_frenada`, `factor_salida`, `eficiencia_recta` y `factor_modo`).
* **`Tramo`:** Representa cada sector individual dentro de un circuito. Mediante el indicador `es_curva` (`0` para recta, `1` para curva) distingue su geometría, almacenando `longitud` para las rectas y `radio`, `angulo` y `direccion` (`0` izquierda, `1` derecha) para las curvas.
* **`Circuito`:** Agrupa el identificador del trazado, un vector estático `Tramo tramos[MAX_TRAMOS]` con la secuencia ordenada de sectores y un contador `num_tramos`.

### Compartición de memoria mediante `extern`
Las tablas globales (`tabla_coches` y `tabla_circuitos`) junto con sus contadores (`num_coches` y `num_circuitos`) se declaran en `trackdsl.h` con el calificador `extern` y se definen reservando memoria una única vez en `trackdsl.y`. De este modo, tanto el analizador sintáctico (que rellena las estructuras durante el *parsing*) como el módulo `motor.c` (que las consulta para calcular tiempos y generar el SVG) acceden exactamente a la misma zona de memoria sin duplicar símbolos al enlazar con GCC.

---

## 5. Diseño del Analizador Sintáctico (`trackdsl.y`)

### 5.1. Declaraciones, pila semántica y precedencia
En la zona de declaraciones de Bison se han definido los mecanismos de comunicación con Flex y de resolución de ambigüedades:

* **Pila semántica (`%union`):** Define dos campos compartidos en `yylval`: `double valReal` para todos los valores numéricos y resultados de expresiones, y `char* valString` para los nombres extraídos de los literales de cadena.
* **Tokens y contexto léxico:** Los tokens con valor asociado (`NUMERO` y `CADENA`) se tipan con su campo correspondiente de la unión, mientras que las palabras clave actúan como marcadores sin valor. Tokens reutilizados como `ECO` se reconocen una única vez en Flex y Bison determina su significado según el atributo en el que aparezcan (`neumaticos` o `modo`).
* **Precedencia y asociatividad (`%left`):** Para permitir expresiones aritméticas en los atributos numéricos (por ejemplo, `peso: 1370 + 75 * 2;`) sin provocar conflictos desplazamiento/reducción, se declara `%left '+' '-'` seguido de `%left '*' '/'`. Al situarse debajo, multiplicación y división tienen mayor prioridad y todas las operaciones asocian de izquierda a derecha.
* **Tipado de no terminales (`%type`):** Se asigna `<valReal>` al símbolo no terminal `expresion` para propagar el resultado numérico de las subexpresiones hacia los atributos de vehículos y tramos.

### 5.2. Estructura general de la gramática: Decisión de diseño
Para organizar el axioma inicial (`programa`) se evaluaron dos alternativas de diseño gramatical:

1. **Alternativa rígida secuencial (descartada):** Definir `programa : circuito lista_coches simular;`, obligando a declarar un único circuito al principio del fichero, seguido de los vehículos y una única orden de simulación al final. Aunque simplifica las reglas iniciales, resulta poco expresiva: impide declarar varios trazados en un mismo archivo, obliga al usuario a respetar un orden fijo de escritura y provoca que cualquier intento de declarar un segundo circuito falle como error sintáctico antes de poder validar su identificador.
2. **Alternativa recursiva flexible (seleccionada):** Definir el programa como una lista recursiva por la izquierda de sentencias heterogéneas (`programa : lista_sentencias;`, donde cada `sentencia` puede ser `coche`, `circuito` o `simular`).

La elección de esta gramática aporta tres ventajas fundamentales al compilador:
* **Libertad declarativa:** El usuario puede intercalar declaraciones de vehículos, circuitos y simulaciones en cualquier orden dentro del fichero fuente `.trk`.
* **Soporte multi-circuito y multi-simulación:** Permite almacenar varios trazados en `tabla_circuitos` y lanzar distintas simulaciones consecutivas en una misma ejecución, manteniendo cada orden `SIMULAR` acotada a un circuito concreto frente a uno o varios vehículos.
* **Separación clara entre análisis sintáctico y semántico:** Al admitir sintácticamente múltiples bloques `COCHE` y `CIRCUITO`, la detección de identificadores duplicados o referencias inexistentes se delega de forma limpia a la tabla de símbolos en fase semántica, generando mensajes de error específicos del dominio en lugar de errores genéricos de sintaxis.

### 5.3. Reglas de producción, acciones intermedias y gestión de memoria
El cuerpo de la gramática implementa las cuatro construcciones principales del lenguaje aprovechando la recursividad por la izquierda y las acciones intermedias de Bison:

* **Evaluación aritmética (`expresion`):** Todos los atributos numéricos del lenguaje aceptan una `expresion` en lugar de un literal `NUMERO` aislado. Esta regla actúa como una calculadora integrada en tiempo de compilación (con `+`, `-`, `*`, `/`, paréntesis y caso base `NUMERO`), manteniendo la ortogonalidad del lenguaje y permitiendo definir parámetros calculados (como `peso: 1370 + 75;` o `reparto_frenada: 65 / 100;`) de forma transparente para `motor.c`.
* **Bloque `COCHE` y acciones intermedias:** Al abrir la llave `{` de un vehículo, una acción intermedia inicializa `tabla_coches[num_coches]` con su nombre y valores por defecto neutros (`1.00`, `reparto_frenada = 0.65`). A continuación, la regla recursiva `lista_atributos_coche` permite declarar sus atributos en cualquier orden; las opciones categóricas (`tipo_neumaticos`, `tipo_traccion`, `tipo_modo`) se resuelven directamente por emparejamiento de tokens sin comparaciones de cadenas (`strcmp`). Al cerrar la llave `}`, se incrementa `num_coches++` para confirmar el registro.
* **Bloque `CIRCUITO` y doble indexación (`RECTA` / `CURVA`):** Al abrir un circuito se inicializa `num_tramos = 0` en `tabla_circuitos[num_circuitos]` y se procesa `lista_tramos` de forma recursiva. Cada `recta` o `curva` utiliza un índice local `t = tabla_circuitos[num_circuitos].num_tramos` para rellenar el sector actual (teniendo en cuenta el desplazamiento de índices `$n` provocado por las acciones intermedias en Bison) e incrementa `num_tramos++` al cerrarse. Al cerrar el circuito completo se ejecuta `num_circuitos++`.
* **Orden `SIMULAR` y búfer temporal de participantes:** Mientras `tabla_coches` actúa como catálogo global de vehículos declarados, la regla `simular` utiliza un búfer auxiliar temporal en `trackdsl.y` (`coches_sim[MAX_COCHES][64]` y `num_coches_sim`). Al leer `SIMULAR CADENA CON`, se reinicia `num_coches_sim = 0` y la regla recursiva `lista_nombres_coches` (separada por comas) recopila los nombres de los participantes de esa simulación concreta antes de invocar al motor físico al llegar al punto y coma `;`.
* **Liberación de memoria dinámica (`free`):** Dado que Flex reserva memoria en el *heap* únicamente para los tokens `CADENA` mediante `strndup()`, todas las reglas que reciben un literal de cadena invocan `free()` inmediatamente tras copiar el identificador con `strcpy()`, evitando fugas de memoria. Los valores numéricos (`double`) y tokens de palabras clave se pasan por valor y no requieren liberación.

### 5.4. Validación semántica y control de errores
Para evitar que un fichero sintácticamente correcto pero físicamente incoherente llegue a la fase de simulación, se ha implementado una capa de validación semántica en `trackdsl.y` articulada en torno a un contador global (`errores_semanticos`) y cuatro funciones auxiliares:

* **Detección de duplicados y referencias inexistentes (`buscar_coche` y `buscar_circuito`):** Ambas funciones recorren la tabla de símbolos correspondiente (`tabla_coches` o `tabla_circuitos`) devolviendo el índice de la entidad si existe o `-1` en caso contrario. Se reutilizan con lógica inversa según el contexto:
  * En las declaraciones (`COCHE` y `CIRCUITO`), un retorno distinto de `-1` dispara un error semántico por identificador duplicado.
  * En la orden `SIMULAR`, un retorno igual a `-1` (ya sea para el circuito o para alguno de los vehículos recogidos en `coches_sim`) notifica una referencia sin declarar.
* **Validación modular de rangos (`validar_positivo` y `validar_rango`):** Con el fin de no sobrecargar las reglas de producción de Bison con bloques condicionales repetitivos, la comprobación de dominios numéricos se encapsula en dos funciones reutilizables que imprimen el mensaje con `yylineno`, incrementan `errores_semanticos` y devuelven el valor recibido:
  * `validar_positivo`: exige valores estrictamente mayores que `0` en `potencia`, `peso`, `longitud` y `radio` (evitando divisiones por cero o magnitudes nulas en `motor.c`).
  * `validar_rango`: restringe `reparto_frenada` al intervalo `[0.0, 1.0]` y `angulo` a `[0.1, 360.0]`.
* **Recuperación y bloqueo de ejecución:** En lugar de abortar el compilador en el primer fallo, el analizador acumula todos los errores semánticos durante el recorrido completo del fichero `.trk` para reportarlos de una sola vez. Si al finalizar `errores_semanticos > 0`, el bloque `SIMULAR` impide la invocación del motor físico y `main()` finaliza devolviendo código de salida `1` con el recuento total de errores.

---

## 6. Modelo Físico y Geométrico (`motor.c`)

El módulo `motor.c` enlaza con la librería matemática estándar (`<math.h>` mediante `-lm`) para evaluar el comportamiento dinámico de cada vehículo sobre los sectores del circuito y construir la representación vectorial 2D en `telemetria.html`.

### 6.1. Dinámica de paso por curva
Para cada sector marcado como curva (`es_curva == 1`), la velocidad máxima admisible sin pérdida de adherencia se obtiene mediante equilibrio centrífugo:

    v_curva = √(agarre_lateral · g · R)

donde `g = 9.81 m/s²` y `R` es el `radio` de giro. El tiempo empleado en completar el sector se calcula convirtiendo el `angulo` a radianes (`θ_rad = angulo · (π / 180)`) y dividiendo la longitud de arco (`L_curva = R · θ_rad`) entre dicha velocidad límite:

    t_curva = L_curva / v_curva

### 6.2. Aceleración en recta (MRUA)
En los tramos rectos (`es_curva == 0`) de longitud `L`, el vehículo parte de una velocidad inicial `v0` (`0 m/s` en la salida o la velocidad de paso de la curva precedente). La aceleración longitudinal depende de la relación potencia/peso modulada por el tipo de tracción y el modo de conducción:

    a_acel = ((potencia · k) / peso) · factor_salida · factor_modo · eficiencia_recta

A partir de esta aceleración se determina la velocidad punta alcanzable al final de la recta, acotada por la velocidad máxima teórica del vehículo:

    v_punta = √(v0² + 2 · a_acel · L)

### 6.3. Frenada anticipada y detección de errores físicos
Cuando una recta precede a una curva cuya velocidad límite `v_curva` es inferior a la velocidad que lleva el vehículo, se evalúa la capacidad de deceleración según el compuesto de neumáticos y la desviación respecto al reparto de frenada óptimo (`0.65`):

    a_fren = g · factor_frenada · (1.0 - |0.65 - reparto_frenada|)

La distancia mínima necesaria para reducir la velocidad antes del vértice viene dada por:

    d_fren = (v_punta² - v_curva²) / (2 · a_fren)

Si `d_fren > L`, la recta carece de longitud suficiente para frenar a tiempo y el compilador emite un error físico indicando el vehículo y el sector donde se produce la salida de pista. En caso contrario, se calcula el instante exacto de transición entre aceleración y frenada para sumar ambos tiempos parciales (`t = |vf - v0| / a`).

### 6.4. Proyección trigonométrica 2D para SVG
Para generar el plano vectorial del circuito en `telemetria.html` sin requerir coordenadas explícitas en el código fuente, se mantiene un cursor de posición `(x, y)` y rumbo angular `α`:
* **Rectas:** Proyectan su punto final mediante `x_fin = x + L · cos(α)` e `y_fin = y + L · sin(α)`.
* **Curvas:** Subdividen el arco angular modificando `α` en sentido positivo o negativo según `direccion` (`IZQUIERDA` o `DERECHA`) para encadenar de forma continua la orientación del siguiente sector.

### 6.5. Justificación y procedencia del modelo matemático
El modelo físico implementado en `motor.c` sigue el enfoque estándar de **simulación de tiempos por vuelta de punto-masa en estado cuasi-estacionario (*Quasi-Steady-State Point-Mass Lap Time Simulation*)**, combinando leyes de la mecánica clásica con simplificaciones paramétricas adaptadas al dominio del DSL:

* **Equilibrio lateral y cinemática MRUA:** Las ecuaciones de velocidad máxima en curva (`v = √(μ · g · R)`), longitud de arco circular (`L = R · θ`) y distancias de aceleración/frenada (`vf² = v0² + 2 · a · d`, ecuación de Torricelli) proceden de la mecánica newtoniana clásica y de la literatura de referencia en dinámica vehicular (*Fundamentals of Vehicle Dynamics*, T. D. Gillespie, SAE International; *Race Car Vehicle Dynamics*, W. F. Milliken & D. L. Milliken).
* **Simplificaciones paramétricas propias del DSL:** Con el fin de mantener el lenguaje declarativo y accesible sin exigir al usuario curvas de par motor, relaciones de transmisión ni coeficientes aerodinámicos, la fuerza tractora en recta se aproxima mediante una aceleración equivalente proporcional a la relación potencia/peso ajustada por coeficientes adimensionales (`factor_salida`, `factor_modo`, `eficiencia_recta`). Asimismo, la eficiencia de deceleración incorpora una penalización lineal respecto a un reparto de frenada delantero de referencia (`0.65`) para modelar la pérdida de adherencia por transferencia longitudinal de pesos.
* **Trazado vectorial incremental:** La generación de coordenadas `(x, y)` del circuito aplica trigonometría plana elemental bajo el modelo de avance incremental con rumbo angular (*Turtle Graphics*, S. Papert), permitiendo encadenar rectas y arcos de circunferencia sin requerir coordenadas absolutas en el código fuente.

### 6.6. Parametrización y coeficientes adimensionales de vehículo
Para traducir las opciones categóricas del lenguaje (`neumaticos`, `traccion` y `modo`) a parámetros cuantitativos dentro de `struct Coche`, el analizador sintáctico asigna coeficientes adimensionales normalizados en torno a una configuración estándar de referencia (`1.00` para neumáticos `turismo` y modo `normal`). Asimismo, antes de procesar los atributos de cada bloque `COCHE`, la estructura se inicializa con estos valores por defecto para evitar indeterminaciones si el usuario omite algún parámetro opcional.

| Atributo en `.trk` | Opción | Coeficientes asignados | Justificación física |
| :--- | :--- | :--- | :--- |
| `neumaticos` | `eco`<ec>`turismo`<tr>`deportivo`<de>`semislick`<sm> 
<ec>`agarre_lateral = 0.85`, `factor_frenada = 0.85`
<tr>`agarre_lateral = 1.00`, `factor_frenada = 1.00`
<de>`agarre_lateral = 1.15`, `factor_frenada = 1.12`
<sm>`agarre_lateral = 1.30`, `factor_frenada = 1.25` 
| Compuestos duros (`< 1.0`) reducen el rozamiento pero limitan el paso por curva y alargan la frenada; compuestos blandos (`> 1.0`) permiten aceleraciones laterales y de deceleración superiores a `1g`. |
| `traccion` | `delantera`<de>`trasera`<tr>`total`<to> 
<de>`factor_salida = 0.95`, `eficiencia_recta = 1.05`
<tr>`factor_salida = 1.05`, `eficiencia_recta = 1.00`
<to>`factor_salida = 1.20`, `eficiencia_recta = 0.92` 
| Modela el compromiso mecánico entre motricidad y pérdidas de transmisión: la tracción total maximiza la salida de curva (`> 1.0`) pero penaliza en recta larga por arrastre interno (`< 1.0`), mientras la delantera pierde algo de tracción inicial por transferencia de masas (`< 1.0`) pero aprovecha mejor la potencia en alta velocidad (`> 1.0`). |
| `modo` | `eco`<ec>`normal`<no>`sport`<sp> 
<ec>`factor_modo = 0.80`
<no>`factor_modo = 1.00`
<sp>`factor_modo = 1.15` 
| Regula la entrega efectiva de par motor: suaviza la aceleración para ahorro energético (`< 1.0`) o aplica un mapa de respuesta más agresivo (`> 1.0`). |

Este diseño desacopla el modelo físico de valores fijos y permite recalibrar fácilmente la sensibilidad entre configuraciones durante la fase de pruebas sin modificar las ecuaciones de `motor.c`.

---

## Estado actual del desarrollo

* [x] `Makefile` configurado (`-d -v` en Bison y `-lm` en GCC).
* [x] `trackdsl.l` implementado y revisado.
* [x] `trackdsl.h` implementado con `Coche`, `Tramo`, `Circuito` y declaraciones `extern`.
* [x] `trackdsl.y` completo (declaraciones, `expresion`, `coche`, `circuito`, `recta`, `curva` y `simular`).
* [x] Diseño matemático y parametrización de `motor.c` documentados.
* [x] Compilación de prueba de `trackdsl.l` + `trackdsl.y` y validación semántica (duplicados, rangos y referencias).
* [ ] Implementación de `motor.c` (física de vuelta + generación de `telemetria.html` con SVG).
