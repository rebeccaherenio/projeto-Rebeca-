# [P4-ETAPA-08] Comparação — Funcional (Haskell) vs. Lógico (Prolog)

Análise baseada no código de `funcional/Nucleo.hs` e `funcional/Main.hs`
(Etapa 06) e de `logico/sudoku.pl` (Etapa 07). As duas implementações
produzem saída idêntica para os 15 casos de `testes/casos.md`.

---

## 1. Representação

### Dados

| Aspecto | Funcional (Haskell) | Lógico (Prolog) |
|---|---|---|
| Tabuleiro | `type Tabuleiro = [[Int]]` | lista de 9 listas de 9 elementos |
| Célula vazia | o número `0` | uma **variável lógica livre** |
| Posição | `type Posicao = (Int, Int)`, índices de 0 a 8 | dois argumentos `L` e `C`, índices de 1 a 9 |
| Domínio dos valores | a expressão `[1 .. 9]` dentro de `candidatos` | o fato `digito/1` |
| Bloco 3x3 | cálculo aritmético: ``3 * (l `div` 3)`` | o fato `faixa/2` e a regra `mesmo_bloco/4` |
| Resultado | tipo algébrico `Resultado = Solucao Tabuleiro \| SemSolucao \| EntradaInvalida` | sucesso ou falha da consulta |

A diferença central está na célula vazia. Em Haskell, o `0` é um valor como
qualquer outro, e a solução é um **segundo tabuleiro**, construído a partir
do primeiro. Em Prolog, a célula vazia é uma incógnita, e a solução é o
**mesmo tabuleiro** com as incógnitas determinadas.

### Problema

- **Funcional:** o problema é uma função, `resolver :: Tabuleiro -> Maybe Tabuleiro`.
  A possibilidade de não haver solução está no tipo (`Maybe`).
- **Lógico:** o problema é uma relação, `resolver(Entrada, Solucao)`. Ela é
  verdadeira para todo par em que `Solucao` é um preenchimento válido de
  `Entrada`. A ausência de solução corresponde a não existir nenhum par.

### Regras do Sudoku

```haskell
-- Haskell: as regras são funções que devolvem os valores de um grupo
grupos :: [Tabuleiro -> Posicao -> [Int]]
grupos = [valoresDaLinha, valoresDaColuna, valoresDoBloco]
```

```prolog
% Prolog: as regras definem quando duas posições se relacionam
vizinha(L, C, L, C2)  :- indice(C2), C2 \== C.
vizinha(L, C, L2, C)  :- indice(L2), L2 \== L.
vizinha(L, C, L2, C2) :- mesmo_bloco(L, C, L2, C2), L2 \== L, C2 \== C.
```

O Haskell modela a regra como **"o que existe neste grupo"** (uma função
sobre o tabuleiro). O Prolog modela a regra como **"quem está ligado a
quem"** (uma relação entre posições, independente do tabuleiro).

---

## 2. Controle

### Funcional: o programador define transformações sobre dados

O processo inteiro é uma composição de transformações escrita
explicitamente:

```haskell
main = getContents >>= putStr . formatar . resolverTexto
```

```
texto ─lerTabuleiro→ Maybe Tabuleiro ─resolver→ Resultado ─formatar→ texto
```

Dentro de `resolver`, o programador também determina **como** a busca
acontece:

```haskell
resolver t =
  case primeiraVazia t of
    Nothing  -> Just t
    Just pos -> msum (map (resolver . tentar pos) (candidatos t pos))
```

Cada decisão está escrita no código: qual célula escolher (`primeiraVazia`),
quais valores tentar (`candidatos`), como gerar o tabuleiro seguinte
(`tentar`), e como escolher entre as alternativas (`msum`, que devolve o
primeiro `Just`).

### Lógico: o programador define relações e consultas

```prolog
preencher(Tab) :- \+ celula_vazia(Tab, _, _), !.
preencher(Tab) :-
    mais_restrita(Tab, L, C),
    valor(Tab, L, C, Celula),
    pode(Tab, L, C, Celula),
    preencher(Tab).
```

O código declara a condição para um tabuleiro estar preenchido. Não existe
equivalente ao `msum`: a escolha entre alternativas, o abandono das que
falham e a passagem para a próxima são feitos pelo motor de inferência. O
ponto de escolha está em `digito(D)`, dentro de `pode/4`, e nenhuma linha
do programa o manipula diretamente.

O programa é acionado por uma **consulta** (`?- resolver(T, S).`), e a mesma
base de conhecimento aceita consultas que nunca foram programadas como
funções, como `valor(S, L, C, 7)` para localizar todos os 7 da solução.

### Síntese

| | Funcional | Lógico |
|---|---|---|
| Quem escolhe a próxima alternativa | o código (`msum`, `map`) | o motor de inferência |
| Quem desfaz uma tentativa | ninguém: o tabuleiro anterior nunca foi alterado | o motor, ao desfazer a unificação |
| O que o programador ainda controla | a ordem completa do processo | a ordem das cláusulas e dos objetivos, e a escolha da célula (`mais_restrita/3`) |

O controle em Prolog não desaparece. Ele é deslocado para a ordem dos
objetivos: em `pode/4`, `digito(D)` precisa vir antes de
`\+ conflito(...)`, porque a negação por falha só é correta com `D` já
definido.

---

## 3. Busca

As duas soluções fazem busca em profundidade com retrocesso, mas tratam a
árvore de busca de formas diferentes.

### Funcional

A árvore de busca é **construída como dado**. Em cada nível, os ramos são a
lista `map (resolver . tentar pos) (candidatos t pos)`, e `msum` percorre
essa lista até o primeiro `Just`. A avaliação preguiçosa garante que os
ramos seguintes não sejam avaliados depois que uma solução é encontrada.

Retroceder não exige nenhuma operação: um ramo que falha devolve `Nothing`
e é descartado, e o tabuleiro do nível anterior continua intacto, porque
`definir` cria um tabuleiro novo em vez de alterar o existente.

### Lógico

A árvore de busca **não aparece no código**. Ela é implícita na resolução
SLD do Prolog: cada cláusula ou fato alternativo (`digito(1)`,
`digito(2)`, ...) é um ramo. Quando um objetivo falha, o motor volta ao
último ponto de escolha e desfaz as unificações feitas depois dele.

### Ordem de exploração

| | Funcional | Lógico |
|---|---|---|
| Célula escolhida | a primeira vazia, em ordem de leitura (`primeiraVazia`) | a com menos candidatos (`mais_restrita/3`) |
| Ordem dos valores | `[1 .. 9]` filtrado por `aceita` | ordem dos fatos `digito/1`, filtrada por `\+ conflito` |
| Término da busca | primeiro `Just` em `msum` | primeira prova de `resolver/2`; mais provas sob demanda (`;`, `findall`) |

A heurística de célula mais restrita não é exclusiva do paradigma lógico.
Ela poderia ser aplicada também em Haskell, substituindo `primeiraVazia`. A
diferença de paradigma está em **quem executa** a busca, não na ordem
escolhida.

---

## 4. Recursão

### Funcional

`resolver` é recursiva sobre **tabuleiros novos**: cada chamada recebe um
tabuleiro com um zero a menos e **devolve** um resultado
(`Maybe Tabuleiro`). O caso base (`primeiraVazia t == Nothing`) devolve o
próprio tabuleiro.

As demais repetições ficam encapsuladas em funções de alta ordem (`map`,
`filter`, `all`, `mapM`, `msum`) e em compreensões de lista
(`atualizarEm`, `valoresDoBloco`). Não há recursão escrita à mão fora de
`resolver`.

### Lógico

`preencher/1` é recursiva sobre o **mesmo tabuleiro**: cada chamada recebe
a mesma estrutura, com uma variável a mais unificada. A recursão **não
devolve valor**; o resultado são as ligações das variáveis. O caso base é a
primeira cláusula, encerrada por corte.

As demais repetições ficam em predicados de biblioteca (`nth1/3`,
`maplist/3`, `findall/3`) e, principalmente, no backtracking sobre fatos:
percorrer os dígitos de 1 a 9 não exige recursão, apenas o fato
`digito/1`.

### Diferença essencial

| | Funcional | Lógico |
|---|---|---|
| Argumento da chamada recursiva | um valor novo | a mesma estrutura, mais instanciada |
| Resultado | valor de retorno | ligações de variáveis |
| Iteração sobre alternativas | `map` sobre uma lista | backtracking sobre fatos |

---

## 5. Determinismo

### Funcional

**Todas** as funções são determinísticas: por transparência referencial,
a mesma entrada produz sempre a mesma saída.

A solução produz **no máximo uma** resposta, porque `resolver` devolve
`Maybe Tabuleiro`. O não determinismo da busca é simulado pela lista de
candidatos, mas `msum` reduz essa lista a um único resultado. Obter várias
soluções exigiria alterar o tipo de `resolver` para `Tabuleiro -> [Tabuleiro]`.

### Lógico

| Determinístico | Pode produzir múltiplas soluções |
|---|---|
| `faixa(5, F)`, `valor/4` com posição informada | `digito(X)` |
| `entrada_valida/1`, `solucao_valida/1` | `vizinha(1, 1, L, C)` e `mesmo_bloco(5, 5, L, C)` com argumentos livres |
| `mais_restrita/3` (corte) | `celula_vazia(T, L, C)` com posição livre |
| `ler_celula/2` (corte) | `pode(T, L, C, D)` com `D` livre |
| `main/0` (`->` seleciona a primeira solução) | `resolver/2`: no CL-01, `findall` com `limit(3, ...)` obtém três soluções distintas |

Em Prolog, o não determinismo é o comportamento padrão, e o determinismo é
obtido com recursos explícitos (corte e `->`) onde alternativas não fazem
sentido. Em Haskell, ocorre o oposto: o determinismo é o padrão, e a
multiplicidade de respostas precisa ser representada explicitamente em uma
lista.

---

## 6. Legibilidade

### Aspectos mais bem expressos em Haskell

- **Fluxo do programa:** `formatar . resolverTexto` mostra a sequência
  completa de transformações em uma linha.
- **Contrato da solução:** as assinaturas documentam o comportamento.
  `resolver :: Tabuleiro -> Maybe Tabuleiro` informa, sem ler o corpo, que
  pode não haver solução; `Resultado` lista os três desfechos possíveis.
- **Separação entre puro e impuro:** o tipo `IO` restringe os efeitos a
  `Main.hs`.

### Aspectos mais bem expressos em Prolog

- **Regras do Sudoku:** as três cláusulas de `vizinha/4` correspondem
  diretamente às três regras (linha, coluna, bloco).
- **Condição de validade:** `pode(Tab, L, C, D) :- digito(D), \+ conflito(Tab, L, C, D).`
  é praticamente a definição em linguagem natural.
- **Blocos 3x3:** a definição por fatos (`faixa/2`) dispensa a aritmética
  de `div`.

### Custos de leitura

- **Haskell:** composições como `msum (map (resolver . tentar pos) ...)`
  são compactas, mas exigem familiaridade com funções de alta ordem e com a
  avaliação preguiçosa para entender por que a busca para no primeiro
  sucesso.
- **Prolog:** a leitura declarativa não basta para entender a execução.
  Ordem dos objetivos, cortes e predicados extralógicos (`var/1`,
  `nonvar/1`, `==`) alteram o comportamento sem aparecer no significado
  lógico das cláusulas.

---

## 7. Manutenção

Comparação a partir de modificações concretas:

| Modificação | Funcional | Lógico | Mais simples |
|---|---|---|---|
| Sudoku-X (diagonais) | nova função `valoresDaDiagonal` adicionada a `grupos` | nova cláusula em `vizinha/4` | equivalente |
| Tabuleiro 16x16 | alterar `[1 .. 9]`, `[0 .. 8]` e o `3` de `valoresDoBloco` no código | alterar os fatos `digito/1`, `indice/1` e `faixa/2` | lógico |
| Listar ou contar todas as soluções | trocar `Maybe` por lista em `resolver` e ajustar `resolverTexto` | nenhuma alteração: basta consultar com `findall` ou `aggregate_all` | lógico |
| Novo tipo de resultado (ex.: indicar a célula em conflito) | novo construtor em `Resultado`; o compilador aponta os casos não tratados | falha não carrega motivo; exige argumento adicional nas relações | funcional |
| Correção de erro de digitação ou de tipo | detectado na compilação | detectado só na execução, muitas vezes como falha silenciosa | funcional |

O Prolog é mais fácil de **estender o domínio e as perguntas**: regras e
fatos novos se somam aos existentes, e consultas novas não exigem código
novo. O Haskell é mais seguro para **alterar o comportamento**: o sistema
de tipos impede que uma mudança deixe casos sem tratamento.

---

## 8. Expressividade

### Situações em que a programação funcional foi mais expressiva

- **Validação da entrada:** `mapM digito` interrompe a leitura no primeiro
  caractere inválido, e o resultado `Nothing` se propaga sem nenhum teste
  explícito.
- **Desfechos distintos:** `EntradaInvalida` e `SemSolucao` são valores
  diferentes do mesmo tipo. Em Prolog, as duas situações são apenas falhas
  e precisam ser separadas no `main` por `->` aninhados.
- **Regras como dados:** `grupos` trata as três regras como elementos de uma
  lista, aplicados uniformemente por `all` em `aceita`.
- **Formatação da saída:** `formatar` converte cada desfecho em texto por
  casamento de padrões.

### Situações em que a programação lógica foi mais expressiva

- **Definição das regras:** `vizinha/4` e `pode/4` descrevem as condições
  do problema, não um procedimento para verificá-las.
- **Busca:** a busca com retrocesso não é escrita; ela resulta da execução
  da consulta.
- **Consultas em múltiplas direções:** `mesmo_bloco(5, 5, L, C)` gera
  posições, `valor(S, L, C, 7)` localiza um valor e `pode(T, 1, 2, D)`
  enumera candidatos, sempre com os mesmos predicados.
- **Múltiplas soluções:** contar ou listar soluções (`aggregate_all`,
  `findall`, `limit`) não exige alteração no programa.
- **Ausência de solução:** não precisa de representação; é a falha da
  consulta.

---

## 9. Conclusão

Nenhum dos dois paradigmas é superior de forma geral. As vantagens dependem
do aspecto analisado:

- **Para descrever o problema**, o paradigma lógico foi mais adequado. O
  Sudoku é um problema de restrições, e a solução em Prolog é praticamente
  a definição dessas restrições. A busca, o retrocesso e a geração de
  múltiplas soluções vêm do motor de inferência, sem código adicional.

- **Para descrever o processo e o programa como um todo**, o paradigma
  funcional foi mais adequado. A leitura da entrada, a distinção entre
  entrada inválida e ausência de solução, e a formatação da saída ficaram
  mais claras e mais seguras com tipos e composição de funções. Nessas
  partes, a versão em Prolog precisou de corte, `->` e predicados
  extralógicos, que se afastam da leitura declarativa.

- **Para garantir correção**, o funcional apresenta vantagem: tipos e
  transparência referencial permitem verificar o comportamento por
  inspeção e detectar erros em compilação. O Prolog depende da ordem de
  execução, e a negação por falha só é correta quando seus argumentos já
  estão instanciados.

- **Para explorar o espaço de soluções**, o lógico apresenta vantagem: uma
  única relação responde a perguntas de verificação, geração, contagem e
  consulta parcial. Em Haskell, cada nova pergunta exige uma nova função ou
  uma mudança de tipo.

As duas implementações compartilham a ausência de mutação explícita: em
Haskell, porque cada tentativa cria um tabuleiro novo; em Prolog, porque a
unificação é desfeita automaticamente no retrocesso. Elas diferem em quem
controla a solução. No funcional, o programador descreve **como transformar**
o tabuleiro até a resposta. No lógico, o programador descreve **o que deve
ser verdade** na resposta, e a linguagem determina como encontrá-la.
