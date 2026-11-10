# [P4-ETAPA-06] Implementação Funcional (Haskell) — Identificação e Reflexão

## 1. Separação entre núcleo e mundo externo

| Arquivo | Natureza | Conteúdo |
|---|---|---|
| `Nucleo.hs` | **100% puro** | leitura/validação de texto, regras, busca, formatação |
| `Main.hs` | **impuro** | `getContents` e `putStr`, e nada mais |

O programa inteiro é uma cadeia de transformações:

```
texto ─lerTabuleiro→ Maybe Tabuleiro ─resolver→ Resultado ─formatar→ texto
```

e `main` apenas liga essa cadeia pura ao mundo externo:

```haskell
main = getContents >>= putStr . formatar . resolverTexto
```

## 2. Identificação dos conceitos no código

### Funções puras
Todas as de `Nucleo.hs`: `digito`, `lerLinha`, `lerTabuleiro`, `valorEm`,
`atualizarEm`, `definir`, `valoresDaLinha`, `valoresDaColuna`,
`valoresDoBloco`, `aceita`, `candidatos`, `primeiraVazia`,
`entradaValida`, `resolver`, `resolverTexto`, `formatar`.
Nenhuma lê ou escreve nada fora de seus argumentos e resultado.

### Funções impuras
Apenas `main` (tipo `IO ()`), por usar `getContents` e `putStr`. O
próprio tipo `IO` torna visível, na assinatura, que há efeito colateral.

### Dados imutáveis
`Tabuleiro` (`[[Int]]`), `Posicao` e `Resultado`. Não existe, em
Haskell, sintaxe de atribuição destrutiva: nenhum desses valores pode
ser alterado depois de criado.

### Transformações de dados
- `definir pos valor t` produz um **novo** tabuleiro (o `t` original
  permanece intacto; as linhas não alteradas são reaproveitadas, não
  copiadas).
- `lerTabuleiro`: `String → Maybe Tabuleiro`.
- `resolver`: `Tabuleiro → Maybe Tabuleiro`.
- `formatar`: `Resultado → String`.

### Funções de alta ordem (recebem ou devolvem funções)
`map`, `filter`, `all`, `find`, `maybe`, `mapM`, `msum` (da biblioteca) e
`atualizarEm` (escrita por nós: recebe a transformação `f` como
argumento).

### Funções de primeira classe
`grupos :: [Tabuleiro -> Posicao -> [Int]]` é uma **lista de funções**
(as três regras: linha, coluna, bloco), tratadas como qualquer outro
dado. Também aparecem como valores seções como `(== 0)` e `(!! c)`, e a
lambda em `aceita`.

### Composição funcional
- `main = getContents >>= putStr . formatar . resolverTexto`
- `definir (l, c) valor = atualizarEm l (atualizarEm c (const valor))`
- `find ((== 0) . valorEm t) posicoes`
- `map (resolver . tentar pos) (candidatos t pos)`: cada candidato é
  primeiro transformado em tabuleiro (`tentar`) e depois resolvido.

### Pontos de contato com o mundo externo
Somente dois, ambos em `Main.hs`: leitura de `stdin` e escrita em
`stdout`.

### Transparência referencial
Qualquer chamada pode ser substituída pelo seu valor sem mudar o
programa. Por exemplo, `aceita t (0,2) 5` sempre dá o mesmo resultado
para o mesmo `t`, porque depende apenas dos argumentos. Isso só é
possível porque não há estado escondido: nenhuma função consulta uma
variável global (diferente do `tabuleiro` global do C).

## 3. Reflexão: de "que estado devo modificar?" para "que transformação aplicar?"

**No imperativo (C)**, a pergunta que guiava o código era: *qual célula
da matriz global eu altero agora, e como desfaço depois?* O programa era
uma sequência de mutações, e o backtracking exigia escrever
explicitamente o desfazer (`tabuleiro[linha][coluna] = 0`).

**No funcional**, a pergunta passou a ser: *que função leva este
tabuleiro ao próximo?* Preencher uma célula deixou de ser "mudar o
tabuleiro" e virou "calcular um tabuleiro novo" (`definir pos v t`). Três
consequências concretas, todas visíveis no código:

1. **Sumiu o "desfazer".** Como cada tentativa trabalha sobre um tabuleiro
   novo, uma tentativa que falha é simplesmente descartada; o `t` anterior
   nunca foi alterado. O backtracking virou "tente cada candidato e fique
   com o primeiro `Just`": `msum (map (resolver . tentar pos) candidatos)`.
2. **O fluxo de controle virou dados.** Em C, o "para cada valor de 1 a 9"
   era um `for` com `if`. Aqui, os candidatos são uma lista
   (`filter (aceita t pos) [1..9]`) sobre a qual se aplica `map`. Eu
   descrevo *o que* quero obter, e não o mecanismo de iteração.
3. **O "talvez não haja solução" entrou no tipo.** `resolver` devolve
   `Maybe Tabuleiro`, e o compilador obriga a tratar `Just` e `Nothing`.
   Em C, "sem solução" era uma convenção (`return 0` mais um `printf`).

**Comparação com a versão OOP:** em Java, as regras eram objetos
(`RestricaoLinha`, ...) que respondem a `violada()`, com polimorfismo por
herança. Em Haskell, as mesmas três regras são **funções numa lista**
(`grupos`). O papel que a hierarquia de classes cumpria (tratar as regras
de forma uniforme e permitir acrescentar outra) é cumprido aqui por
funções de primeira classe, com muito menos cerimônia: acrescentar uma
regra é acrescentar um elemento à lista.

## 4. Limitações e custos

- **Desempenho**: listas com `!!` têm acesso O(n) e cada `definir`
  reconstrói parte da estrutura. Para um Sudoku 9x9 isso é irrelevante,
  mas seria um problema em tabuleiros grandes (uma alternativa seria
  `Data.Array` ou `Data.Map`, com atualização persistente mais eficiente).
- **A pureza tem fronteira**: ela vale para o núcleo. Ler e escrever ainda
  são efeitos, e o programa os isola em um único lugar em vez de
  eliminá-los (nenhum programa útil consegue eliminá-los).
  
