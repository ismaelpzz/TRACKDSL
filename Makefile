FUENTE = trackdsl

all: compile

compile:
	flex $(FUENTE).l
	bison -o $(FUENTE).tab.c $(FUENTE).y -d -v
	gcc -o $(FUENTE) lex.yy.c $(FUENTE).tab.c -lfl -ly -lm

clean:
	rm -f $(FUENTE) lex.yy.c $(FUENTE).tab.c $(FUENTE).tab.h $(FUENTE).output telemetria.html
