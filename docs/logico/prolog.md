# [P4-ETAPA-07] Implementação Lógica (Prolog)


## 1. Execução

Programa (mesmo contrato de entrada/saída das demais implementações):

```bash
swipl -g main -t halt sudoku.pl < entrada.txt
```

Modo interativo (consultas da seção 6):

```bash
swipl sudoku.pl
```

## 2. Modelo da solução

O tabuleiro é uma lista de 9 linhas, cada uma com 9 elementos. Células
preenchidas contêm o dígito; células vazias (`0` na entrada) são
representadas por **variáveis lógicas livres**.

A solução não descreve uma sequência de passos. Ela define as relações que
caracterizam um tabuleiro resolvido, toda variável recebe um dígito que não
conflita com nenhuma posição vizinha e a resolução é obtida por meio de uma
consulta, cabendo ao motor de inferência (unificação e backtracking) encontrar
os valores que a satisfazem.

## 3. Base de conhecimento

| Categoria | Predicados | Descrição |
|---|---|---|
| Fatos | `digito/1` | valores possíveis de uma célula (1 a 9) |
| | `indice/1` | índices válidos de linha e coluna (1 a 9) |
| | `faixa/2` | faixa de blocos (1, 2 ou 3) à qual pertence cada índice |
| | `puzzle/2` | casos de teste de `docs/testes/casos.md` |
| Relações entre posições | `mesmo_bloco/4` | duas posições pertencem ao mesmo bloco 3x3 |
| | `vizinha/4` | duas posições distintas compartilham linha, coluna ou bloco |
| Relações sobre o tabuleiro | `valor/4` | valor contido em uma posição |
| | `celula_vazia/3` | posição ainda não preenchida |
| | `conflito/4` | um dígito já aparece em alguma posição vizinha |
| | `pode/4` | um dígito é permitido em uma posição |
| | `candidatos/4` | lista de dígitos permitidos em uma posição |
| | `entrada_valida/1` | nenhuma célula fixa conflita com outra |
| Solução | `resolver/2` | relação entre um tabuleiro de entrada e sua solução |
| | `preencher/1` | toda célula vazia recebe um dígito permitido |
| | `mais_restrita/3` | célula vazia com menor número de candidatos |
| | `solucao_valida/1` | tabuleiro completo e sem repetições |
| Entrada e saída | `ler_tabuleiro/2`, `imprimir/1`, `main/0` | conversão de texto e interação com stdin/stdout |

### Regras centrais

```prolog
vizinha(L, C, L, C2)  :- indice(C2), C2 \== C.
vizinha(L, C, L2, C)  :- indice(L2), L2 \== L.
vizinha(L, C, L2, C2) :- mesmo_bloco(L, C, L2, C2), L2 \== L, C2 \== C.

pode(Tab, L, C, D) :- digito(D), \+ conflito(Tab, L, C, D).

preencher(Tab) :- \+ celula_vazia(Tab, _, _), !.
preencher(Tab) :-
    mais_restrita(Tab, L, C),
    valor(Tab, L, C, Celula),
    pode(Tab, L, C, Celula),
    preencher(Tab).
```

## 4. Recursos da programação lógica utilizados

| Recurso | Ocorrência | Papel na solução |
|---|---|---|
| Fatos | `digito/1`, `indice/1`, `faixa/2`, `puzzle/2` | descrevem o domínio; os blocos 3x3 são definidos pelo fato `faixa/2`, sem cálculo aritmético |
| Regras | `mesmo_bloco/4`, `vizinha/4`, `conflito/4`, `pode/4`, `resolver/2` | definem as condições sob as quais cada relação é verdadeira |
| Relações | `vizinha/4`, `mesmo_bloco/4`, `valor/4` | podem ser usadas tanto para verificar quanto para gerar posições ou valores (consultas 3, 4 e 11) |
| Variáveis lógicas | células vazias | a solução consiste em atribuir valores a essas variáveis |
| Unificação | `pode(Tab, L, C, Celula)` em `preencher/1` | a variável da célula é unificada com um dígito; não há atribuição destrutiva |
| Recursão | `preencher/1` | cada chamada preenche uma célula e prossegue sobre o restante do tabuleiro |
| Busca e backtracking | alternativas de `digito/1` em `pode/4` | tentativas sem continuação são desfeitas automaticamente pelo motor de inferência, que passa à alternativa seguinte |
| Corte | `preencher/1`, `mais_restrita/3`, `ler_celula/2`; `->` em `main/0` | elimina alternativas desnecessárias: tabuleiro completo, escolha de célula já definida, caractere já classificado como vazio, primeira solução encontrada |
| Negação por falha | `pode/4`, `entrada_valida/1`, `solucao_valida/1`, `preencher/1` | um dígito é permitido quando não é possível provar um conflito; a entrada é válida quando não é possível provar uma célula fixa em conflito |

O predicado `mais_restrita/3` define a ordem de exploração da árvore de busca
(célula com menos candidatos primeiro). A ordem não altera o conjunto de
soluções, apenas reduz o número de ramos explorados em tabuleiros com poucas
pistas.

## 5. Caracterização da solução como lógica

- O tabuleiro não é alterado por atribuição: células vazias são variáveis,
  e a solução é obtida por unificação.
- Não há laços explícitos: a enumeração dos valores de 1 a 9 resulta do
  backtracking sobre o fato `digito/1`.
- Não há código de desfazimento: tentativas malsucedidas são revertidas pelo
  próprio motor de inferência.
- A ausência de solução não é representada por valor de retorno, mas pela
  falha da consulta `resolver/2`.
- As mesmas relações respondem a perguntas diferentes (verificar, gerar,
  resolver, contar soluções) sem alteração no código, conforme as
  consultas da seção 6.

## 6. Consultas

### Consulta 1
```prolog
?- digito(X).
```
**Resultado esperado:** `X = 1 ; X = 2 ; ... ; X = 9.`

**Explicação:** enumera, por backtracking, os valores possíveis de uma célula.

### Consulta 2
```prolog
?- mesmo_bloco(1, 1, 3, 2).
?- mesmo_bloco(1, 1, 4, 4).
```
**Resultado esperado:** `true.` / `false.`

**Explicação:** verifica se duas posições pertencem ao mesmo bloco. As linhas
1 e 3 estão na faixa 1; a linha 4 está na faixa 2.

### Consulta 3
```prolog
?- findall((L,C), mesmo_bloco(5, 5, L, C), Ps).
```
**Resultado esperado:**
`Ps = [(4,4),(4,5),(4,6),(5,4),(5,5),(5,6),(6,4),(6,5),(6,6)].`

**Explicação:** a mesma relação da consulta 2, com variáveis livres, gera
todas as posições do bloco central.

### Consulta 4
```prolog
?- aggregate_all(count, vizinha(1, 1, _, _), N).
```
**Resultado esperado:** `N = 20.`

**Explicação:** cada posição possui 20 vizinhas (8 na linha, 8 na coluna e
4 restantes no bloco), sem repetição entre as cláusulas de `vizinha/4`.

### Consulta 5
```prolog
?- tabuleiro(ct01, _T), valor(_T, 1, 1, V).
?- tabuleiro(ct01, _T), celula_vazia(_T, 1, 2).
```
**Resultado esperado:** `V = 4.` / `true.`

**Explicação:** a posição (1,1) do CT-01 contém a pista 4; a posição (1,2) é
uma variável livre.

### Consulta 6
```prolog
?- tabuleiro(ct01, _T), aggregate_all(count, celula_vazia(_T, _, _), N).
```
**Resultado esperado:** `N = 20.`

**Explicação:** número de células vazias do CT-01, conforme
`docs/testes/casos.md`.

### Consulta 7
```prolog
?- tabuleiro(ct01, _T), pode(_T, 1, 2, 4).
?- tabuleiro(ct01, _T), pode(_T, 1, 2, 8).
```
**Resultado esperado:** `false.` / `true.`

**Explicação:** o dígito 4 conflita com a pista em (1,1), na mesma linha e no
mesmo bloco; para o dígito 8 não é possível provar conflito, e a negação por
falha é satisfeita.

### Consulta 8
```prolog
?- tabuleiro(ct01, _T), candidatos(_T, 1, 2, Ds).
```
**Resultado esperado:** `Ds = [1, 8].`

**Explicação:** dígitos permitidos em (1,2) após a exclusão dos valores
presentes na linha, na coluna e no bloco.

### Consulta 9
```prolog
?- tabuleiro(ct01, _T), resolver(_T, S), imprimir(S).
```
**Resultado esperado:**
```
483957261
915362748
267184953
198475632
652893174
374621589
531246897
846719325
729538416
```
**Explicação:** consulta principal; o resultado coincide com o gabarito do
CT-01.

### Consulta 10
```prolog
?- tabuleiro(ct01, _T), resolver(_T, _S), valor(_S, 5, 9, V).
```
**Resultado esperado:** `V = 4.`

**Explicação:** combina a resolução com a consulta de uma posição específica
da solução.

### Consulta 11
```prolog
?- tabuleiro(ct01, _T), resolver(_T, _S), findall((L,C), valor(_S, L, C, 7), Ps).
```
**Resultado esperado:**
`Ps = [(1,6),(2,7),(3,3),(4,5),(5,8),(6,2),(7,9),(8,4),(9,1)].`

**Explicação:** `valor/4` usado no sentido inverso: dado o valor, obtêm-se as
posições. Há exatamente um 7 em cada linha, coluna e bloco.

### Consulta 12
```prolog
?- tabuleiro(ct01, _T), aggregate_all(count, resolver(_T, _), N).
?- tabuleiro(cl03, _T), aggregate_all(count, resolver(_T, _), N).
```
**Resultado esperado:** `N = 1.` / `N = 1.`

**Explicação:** o backtracking esgota todas as soluções possíveis,
confirmando a unicidade da solução do CT-01 e do CL-03.

### Consulta 13
```prolog
?- tabuleiro(ei01, _T), entrada_valida(_T).
?- tabuleiro(ei01, _T), resolver(_T, S).
```
**Resultado esperado:** `false.` / `false.`

**Explicação:** a repetição do dígito 5 na primeira linha invalida a entrada;
consequentemente, `resolver/2` falha, o que corresponde à saída
`SEM SOLUCAO`.

### Consulta 14
```prolog
?- tabuleiro(cl02, _T), resolver(_T, S), S == _T.
```
**Resultado esperado:** `true.`

**Explicação:** sem células vazias, a primeira cláusula de `preencher/1` é
satisfeita e o corte impede a busca; a solução é idêntica à entrada.

### Consulta 15
```prolog
?- tabuleiro(cl01, _T), resolver(_T, S), solucao_valida(S).
?- tabuleiro(cl01, _T), findall(S, limit(3, resolver(_T, S)), Ss), length(Ss, N).
```
**Resultado esperado:** `true.` (primeira solução: `123456789 / 456789123 /
789123456 / ...`) / `N = 3.`

**Explicação:** para o tabuleiro vazio, a primeira solução satisfaz as
pós-condições; o backtracking permite obter soluções distintas sob demanda.

## 7. Validação contra os casos de teste (Etapa 2)

Os 15 casos de `docs/testes/casos.md` foram executados com
`swipl -g main -t halt sudoku.pl`:

- **CT-01 a CT-10**: saída idêntica ao gabarito.
- **CL-01** (tabuleiro vazio): tabuleiro completo e válido, verificado
  programaticamente contra as pós-condições.
- **CL-02** (já completo): saída idêntica à entrada.
- **CL-03** (22 pistas): saída idêntica ao gabarito.
- **EI-01** (contradição entre células fixas): `SEM SOLUCAO`.
- **EI-02** (formato malformado): `ENTRADA INVALIDA`.

A política de tratamento de erros é a mesma adotada nas implementações em C
e Java.
