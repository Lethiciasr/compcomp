%{
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include "tabela.h"

extern int yylex();
void yyerror(const char *s) { printf("Erro: %s\n", s); }

char buf[200];
%}

%union {
    char* valor_str;
    struct {
        char* temp;
        int tipo_val;
    } info; 
}

%token <valor_str> ID NUM_INT NUM_FLOAT CHAR_LIT BOOL_LIT
%token TOKEN_INT TOKEN_FLOAT TOKEN_CHAR TOKEN_BOOL ASSIGN PLUS
%token AND OR EQ NE LE GE NOT

%left OR
%left AND
%left EQ NE '<' '>' LE GE
%left PLUS '-'
%left '*' '/'
%right NOT
%right CAST
%right UMINUS

%type <info> expressao

%%

programa : comandos ;

comandos : comando comandos | ;

comando : declaracao ';' 
        | atribuicao ';' 
        | expressao ';' ;

declaracao : TOKEN_INT ID    { inserir($2, T_INT); }
           | TOKEN_FLOAT ID  { inserir($2, T_FLOAT); }
           | TOKEN_CHAR ID   { inserir($2, T_CHAR); }
           | TOKEN_BOOL ID   { inserir($2, T_BOOL); };

atribuicao : ID ASSIGN expressao {
    Simbolo *s = buscar($1); 
    if (!s) {
        char erro_msg[100];
        sprintf(erro_msg, "Erro: Variável '%s' não declarada.", $1);
        yyerror(erro_msg);
    } else {
        char* valor_final = $3.temp;
        int sem_erro = 1;
        
        // Conversão Implícita na Atribuição (Coerção)
        if (s->tipo == T_FLOAT && $3.tipo_val == T_INT) {
            valor_final = gerar_cast($3.temp, T_FLOAT); 
        } else if (s->tipo == T_INT && $3.tipo_val == T_FLOAT) {
            valor_final = gerar_cast($3.temp, T_INT);
        } else if (s->tipo != $3.tipo_val) {
            yyerror("Erro Semantico: Atribuicao com tipos incompativeis.");
            sem_erro = 0;
        }
        
        if (sem_erro) {
            sprintf(buf, "%s = %s;\n", s->temp, valor_final);
            strcat(instrucoes, buf); 
        }
    }
};

expressao : NUM_INT { 
                $$.tipo_val = T_INT; 
                $$.temp = novo_temp(T_INT); 
                sprintf(buf, "%s = %s;\n", $$.temp, $1); 
                strcat(instrucoes, buf); 
            }
          | NUM_FLOAT { 
                $$.tipo_val = T_FLOAT; 
                $$.temp = novo_temp(T_FLOAT); 
                sprintf(buf, "%s = %s;\n", $$.temp, $1); 
                strcat(instrucoes, buf); 
            }
          | CHAR_LIT { 
                $$.tipo_val = T_CHAR; 
                $$.temp = novo_temp(T_CHAR); 
                sprintf(buf, "%s = %s;\n", $$.temp, $1); 
                strcat(instrucoes, buf);
            }
          | BOOL_LIT { 
                $$.tipo_val = T_BOOL; 
                $$.temp = novo_temp(T_BOOL); 
                sprintf(buf, "%s = %s;\n", $$.temp, $1); 
                strcat(instrucoes, buf);
            }
          | ID { 
                Simbolo *s = buscar($1); 
                if(s) { 
                    $$.tipo_val = s->tipo; 
                    $$.temp = s->temp; 
                } else { 
                    yyerror("Var nao declarada");
                    $$.temp = "ERRO"; 
                    $$.tipo_val = T_INT;
                } 
            }
          
          /* Aritmética com Coerção Automática e Validação Semântica */
          | expressao PLUS expressao { 
                if (($1.tipo_val != T_INT && $1.tipo_val != T_FLOAT) || ($3.tipo_val != T_INT && $3.tipo_val != T_FLOAT)) {
                    yyerror("Erro Semantico: Operacao de soma com tipos invalidos.");
                } else {
                    if ($1.tipo_val != $3.tipo_val) {
                        if ($1.tipo_val == T_INT) { $1.temp = gerar_cast($1.temp, T_FLOAT); $1.tipo_val = T_FLOAT; }
                        else { $3.temp = gerar_cast($3.temp, T_FLOAT); $3.tipo_val = T_FLOAT; }
                    }
                    $$.tipo_val = ($1.tipo_val == T_FLOAT || $3.tipo_val == T_FLOAT) ? T_FLOAT : T_INT;
                    $$.temp = novo_temp($$.tipo_val); 
                    sprintf(buf, "%s = %s + %s;\n", $$.temp, $1.temp, $3.temp); 
                    strcat(instrucoes, buf);
                }
            }
          | expressao '-' expressao { 
                if (($1.tipo_val != T_INT && $1.tipo_val != T_FLOAT) || ($3.tipo_val != T_INT && $3.tipo_val != T_FLOAT)) {
                    yyerror("Erro Semantico: Operacao de subtracao com tipos invalidos.");
                } else {
                    if ($1.tipo_val != $3.tipo_val) {
                        if ($1.tipo_val == T_INT) { $1.temp = gerar_cast($1.temp, T_FLOAT); $1.tipo_val = T_FLOAT; }
                        else { $3.temp = gerar_cast($3.temp, T_FLOAT); $3.tipo_val = T_FLOAT; }
                    }
                    $$.tipo_val = ($1.tipo_val == T_FLOAT || $3.tipo_val == T_FLOAT) ? T_FLOAT : T_INT;
                    $$.temp = novo_temp($$.tipo_val); 
                    sprintf(buf, "%s = %s - %s;\n", $$.temp, $1.temp, $3.temp); 
                    strcat(instrucoes, buf); 
                }
            }
          | expressao '*' expressao { 
                if (($1.tipo_val != T_INT && $1.tipo_val != T_FLOAT) || ($3.tipo_val != T_INT && $3.tipo_val != T_FLOAT)) {
                    yyerror("Erro Semantico: Operacao de multiplicacao com tipos invalidos.");
                } else {
                    if ($1.tipo_val != $3.tipo_val) {
                        if ($1.tipo_val == T_INT) { $1.temp = gerar_cast($1.temp, T_FLOAT); $1.tipo_val = T_FLOAT; }
                        else { $3.temp = gerar_cast($3.temp, T_FLOAT); $3.tipo_val = T_FLOAT; }
                    }
                    $$.tipo_val = ($1.tipo_val == T_FLOAT || $3.tipo_val == T_FLOAT) ? T_FLOAT : T_INT;
                    $$.temp = novo_temp($$.tipo_val); 
                    sprintf(buf, "%s = %s * %s;\n", $$.temp, $1.temp, $3.temp); 
                    strcat(instrucoes, buf); 
                }
            }
          | expressao '/' expressao { 
                if (($1.tipo_val != T_INT && $1.tipo_val != T_FLOAT) || ($3.tipo_val != T_INT && $3.tipo_val != T_FLOAT)) {
                    yyerror("Erro Semantico: Operacao de divisao com tipos invalidos.");
                } else {
                    if ($1.tipo_val != $3.tipo_val) {
                        if ($1.tipo_val == T_INT) { $1.temp = gerar_cast($1.temp, T_FLOAT); $1.tipo_val = T_FLOAT; }
                        else { $3.temp = gerar_cast($3.temp, T_FLOAT); $3.tipo_val = T_FLOAT; }
                    }
                    $$.tipo_val = ($1.tipo_val == T_FLOAT || $3.tipo_val == T_FLOAT) ? T_FLOAT : T_INT;
                    $$.temp = novo_temp($$.tipo_val); 
                    sprintf(buf, "%s = %s / %s;\n", $$.temp, $1.temp, $3.temp); 
                    strcat(instrucoes, buf); 
                }
            }

          /* Relacionais */
          | expressao EQ expressao  { $$.tipo_val = T_BOOL; $$.temp = novo_temp(T_BOOL); sprintf(buf, "%s = %s == %s;\n", $$.temp, $1.temp, $3.temp); strcat(instrucoes, buf); }
          | expressao NE expressao  { $$.tipo_val = T_BOOL; $$.temp = novo_temp(T_BOOL); sprintf(buf, "%s = %s != %s;\n", $$.temp, $1.temp, $3.temp); strcat(instrucoes, buf); }
          | expressao '>' expressao { $$.tipo_val = T_BOOL; $$.temp = novo_temp(T_BOOL); sprintf(buf, "%s = %s > %s;\n", $$.temp, $1.temp, $3.temp); strcat(instrucoes, buf); }
          | expressao '<' expressao { $$.tipo_val = T_BOOL; $$.temp = novo_temp(T_BOOL); sprintf(buf, "%s = %s < %s;\n", $$.temp, $1.temp, $3.temp); strcat(instrucoes, buf); }
          | expressao GE expressao  { $$.tipo_val = T_BOOL; $$.temp = novo_temp(T_BOOL); sprintf(buf, "%s = %s >= %s;\n", $$.temp, $1.temp, $3.temp); strcat(instrucoes, buf); }
          | expressao LE expressao  { $$.tipo_val = T_BOOL; $$.temp = novo_temp(T_BOOL); sprintf(buf, "%s = %s <= %s;\n", $$.temp, $1.temp, $3.temp); strcat(instrucoes, buf); }

          /* Lógicos */
          | expressao AND expressao { 
                if ($1.tipo_val != T_BOOL || $3.tipo_val != T_BOOL) {
                    yyerror("Erro Semantico: Operador AND requer operandos booleanos.");
                } else {
                    $$.tipo_val = T_BOOL; $$.temp = novo_temp(T_BOOL); 
                    sprintf(buf, "%s = %s && %s;\n", $$.temp, $1.temp, $3.temp); 
                    strcat(instrucoes, buf); 
                }
            }
          | expressao OR expressao  { 
                if ($1.tipo_val != T_BOOL || $3.tipo_val != T_BOOL) {
                    yyerror("Erro Semantico: Operador OR requer operandos booleanos.");
                } else {
                    $$.tipo_val = T_BOOL; $$.temp = novo_temp(T_BOOL); 
                    sprintf(buf, "%s = %s || %s;\n", $$.temp, $1.temp, $3.temp); 
                    strcat(instrucoes, buf); 
                }
            }
          | NOT expressao           { 
                if ($2.tipo_val != T_BOOL) {
                    yyerror("Erro Semantico: Operador NOT requer operando booleano.");
                } else {
                    $$.tipo_val = T_BOOL; $$.temp = novo_temp(T_BOOL); 
                    sprintf(buf, "%s = !%s;\n", $$.temp, $2.temp); 
                    strcat(instrucoes, buf); 
                }
            }
          
          /* Casts Explícitos (Com a cópia T2 = T1 para ficar igual ao PDF) */
          | '(' TOKEN_INT ')' expressao %prec CAST { 
                char* temp_copia = novo_temp($4.tipo_val);
                sprintf(buf, "%s = %s;\n", temp_copia, $4.temp);
                strcat(instrucoes, buf);

                $$.tipo_val = T_INT;   
                $$.temp = novo_temp(T_INT);
                sprintf(buf, "%s = (int) %s;\n", $$.temp, temp_copia);
                strcat(instrucoes, buf);
            }
          | '(' TOKEN_FLOAT ')' expressao %prec CAST { 
                char* temp_copia = novo_temp($4.tipo_val);
                sprintf(buf, "%s = %s;\n", temp_copia, $4.temp);
                strcat(instrucoes, buf);

                $$.tipo_val = T_FLOAT; 
                $$.temp = novo_temp(T_FLOAT);
                sprintf(buf, "%s = (float) %s;\n", $$.temp, temp_copia);
                strcat(instrucoes, buf);
            }
          | '(' expressao ')' { $$ = $2; }
          
          /* Menos Unário (Ex: -5) */
          | '-' expressao %prec UMINUS { 
                $$.tipo_val = $2.tipo_val; 
                $$.temp = novo_temp($$.tipo_val); 
                sprintf(buf, "%s = -%s;\n", $$.temp, $2.temp); 
                strcat(instrucoes, buf); 
            }
          ;

%%

int main() {
    yyparse();
    printf("Codigo Intermediario:\n");
    printf("%s\n%s", declaracoes, instrucoes);   
    return 0;
}