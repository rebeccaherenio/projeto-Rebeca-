:- encoding(utf8).   % o arquivo tem acentos nos comentários

/*  ==========================================================================
    [P4-ETAPA-07] Implementação Lógica — Sudoku Solver em Prolog (SWI-Prolog)
    ==========================================================================

    Células vazias são representadas por variáveis lógicas livres.
    A solução é obtida pela consulta resolver/2; a busca é realizada pelo
    mecanismo de inferência (unificação e backtracking).

    Execução:
        swipl -g main -t halt sudoku.pl < entrada.txt

    Consultas: ver implementacao-logica.md
*/

% ==========================================================================
% 1. FATOS — o "vocabulário" do domínio
% ==========================================================================

% digito(D): D é um valor que pode ocupar uma célula.
digito(1). digito(2). digito(3).
digito(4). digito(5). digito(6).
digito(7). digito(8). digito(9).

% indice(I): I é um número de linha ou de coluna válido (1 a 9).
indice(1). indice(2). indice(3).
indice(4). indice(5). indice(6).
indice(7). indice(8). indice(9).

% faixa(I, F): o índice I pertence à faixa F de blocos (1, 2 ou 3).
% Ex.: as linhas 4, 5 e 6 formam a faixa do meio (F = 2).
faixa(1, 1). faixa(2, 1). faixa(3, 1).
faixa(4, 2). faixa(5, 2). faixa(6, 2).
faixa(7, 3). faixa(8, 3). faixa(9, 3).

% ==========================================================================
% 2. RELAÇÕES ENTRE POSIÇÕES (não dependem do tabuleiro)
% ==========================================================================

% mesmo_bloco(L1, C1, L2, C2): as duas posições estão no mesmo bloco 3x3.
% Não há cálculo com divisão: dois pontos estão no mesmo bloco quando suas
% linhas estão na mesma faixa E suas colunas estão na mesma faixa.
mesmo_bloco(L1, C1, L2, C2) :-
    faixa(L1, FL), faixa(L2, FL),
    faixa(C1, FC), faixa(C2, FC).

% vizinha(L, C, L2, C2): (L2, C2) é uma posição DIFERENTE de (L, C) que
% compartilha com ela a linha, a coluna ou o bloco.
% É uma relação, não um laço: pode ser usada para testar
% (vizinha(1,1,1,5) é verdade?) ou para gerar (quais são as vizinhas de (1,1)?).
vizinha(L, C, L, C2) :-                       % mesma linha
    indice(C2), C2 \== C.
vizinha(L, C, L2, C) :-                       % mesma coluna
    indice(L2), L2 \== L.
vizinha(L, C, L2, C2) :-                      % mesmo bloco (linha e coluna diferentes,
    mesmo_bloco(L, C, L2, C2),                % pois os outros casos já foram
    L2 \== L, C2 \== C.                       % cobertos pelas cláusulas acima)

% ==========================================================================
% 3. RELAÇÕES SOBRE UM TABULEIRO
%    Tabuleiro = lista de 9 linhas; cada linha = lista de 9 elementos.
%    Elemento = dígito (célula fixa) ou variável livre (célula vazia).
% ==========================================================================

% valor(Tab, L, C, V): no tabuleiro Tab, a célula (L, C) contém V.
% Se a célula estiver vazia, V unifica com a própria variável da célula.
valor(Tab, L, C, V) :-
    nth1(L, Tab, Linha),
    nth1(C, Linha, V).

% celula_vazia(Tab, L, C): (L, C) ainda não tem valor (é uma variável livre).
celula_vazia(Tab, L, C) :-
    valor(Tab, L, C, V),
    var(V).

% conflito(Tab, L, C, D): colocar D em (L, C) repetiria um dígito que já
% está em alguma vizinha.
conflito(Tab, L, C, D) :-
    vizinha(L, C, L2, C2),
    valor(Tab, L2, C2, V),
    V == D.                 % "==" compara sem unificar: uma vizinha vazia
                            % (variável) nunca é considerada igual a D.

% pode(Tab, L, C, D): D pode ser colocado em (L, C).
% NEGAÇÃO POR FALHA: "pode" é verdade quando o Prolog NÃO consegue provar
% que existe um conflito.
pode(Tab, L, C, D) :-
    digito(D),
    \+ conflito(Tab, L, C, D).

% candidatos(Tab, L, C, Ds): Ds é a lista de todos os dígitos aceitos em (L, C).
candidatos(Tab, L, C, Ds) :-
    findall(D, pode(Tab, L, C, D), Ds).

% entrada_valida(Tab): nenhuma célula FIXA conflita com outra célula fixa
% (pré-condição 3 de docs/especificacao.md). Também por negação por falha:
% "é válida se não existe uma célula preenchida em conflito".
entrada_valida(Tab) :-
    \+ ( valor(Tab, L, C, V),
         nonvar(V),
         conflito(Tab, L, C, V) ).

% ==========================================================================
% 4. A RELAÇÃO PRINCIPAL: resolver/2
% ==========================================================================

% resolver(Entrada, Solucao): Solucao é um preenchimento completo e válido
% de Entrada.
%   - copy_term cria uma cópia com variáveis novas, então a Entrada fica
%     intacta (o mesmo tabuleiro pode ser consultado várias vezes).
%   - Se a entrada já é inconsistente, a relação simplesmente FALHA
%     (não existe Solucao) -> o programa imprime SEM SOLUCAO.
resolver(Entrada, Solucao) :-
    copy_term(Entrada, Solucao),
    entrada_valida(Solucao),
    preencher(Solucao).

% preencher(Tab): toda célula vazia de Tab recebe um dígito sem conflito.
%
% Leitura declarativa:
%   "Um tabuleiro está preenchido se não há célula vazia; OU se, escolhida
%    a célula vazia mais restrita, ela vale algum dígito permitido e o
%    resto do tabuleiro também está preenchido."
%
% Não existe "desfazer" escrito em lugar nenhum: quando um dígito leva a um
% beco sem saída, o BACKTRACKING do Prolog desfaz sozinho a unificação
% (a variável volta a ficar livre) e tenta a próxima alternativa de pode/4.
preencher(Tab) :-
    \+ celula_vazia(Tab, _, _),
    !.                                        % CORTE: tabuleiro completo,
                                              % não há outra cláusula a tentar.
preencher(Tab) :-
    mais_restrita(Tab, L, C),
    valor(Tab, L, C, Celula),                 % Celula é a variável da posição
    pode(Tab, L, C, Celula),                  % UNIFICAÇÃO: Celula passa a valer
                                              % um dígito permitido
    preencher(Tab).                           % RECURSÃO sobre o resto

% mais_restrita(Tab, L, C): (L, C) é a célula vazia com menos candidatos.
% Escolher primeiro a célula com menos opções não muda QUAIS soluções
% existem, só a ORDEM em que o Prolog explora a árvore de busca — e evita
% que tabuleiros com poucas pistas (CL-03) demorem demais.
mais_restrita(Tab, L, C) :-
    findall(N-(L0, C0),
            ( celula_vazia(Tab, L0, C0),
              aggregate_all(count, pode(Tab, L0, C0, _), N) ),
            Pares),
    keysort(Pares, [_-(L, C) | _]),
    !.                                        % CORTE: basta a primeira (melhor)
                                              % escolha; não há por que voltar
                                              % aqui e tentar outra célula.

% solucao_valida(Tab): Tab está completo e não tem nenhuma repetição
% (pós-condições 1 e 3). Útil para conferir resultados, como no CL-01.
solucao_valida(Tab) :-
    \+ celula_vazia(Tab, _, _),
    entrada_valida(Tab).

% ==========================================================================
% 5. BASE DE TABULEIROS (fatos) — casos de docs/testes/casos.md
% ==========================================================================

% puzzle(Nome, Linhas): fato que guarda um caso de teste em texto.
puzzle(ct01, ["400957260", "905362708", "067184953",
              "198405032", "652893100", "374621500",
              "031046807", "840010305", "729530416"]).

puzzle(ct05, ["400900061", "005362040", "267180900",
              "108070600", "050800174", "300001509",
              "530000800", "006019320", "029500016"]).

puzzle(cl01, ["000000000", "000000000", "000000000",
              "000000000", "000000000", "000000000",
              "000000000", "000000000", "000000000"]).

puzzle(cl02, ["483957261", "915362748", "267184953",
              "198475632", "652893174", "374621589",
              "531246897", "846719325", "729538416"]).

puzzle(cl03, ["400057000", "010000008", "007004900",
              "000005030", "000000174", "004620000",
              "530200000", "000000000", "000000416"]).

puzzle(ei01, ["550000000", "000000000", "000000000",
              "000000000", "000000000", "000000000",
              "000000000", "000000000", "000000000"]).

puzzle(ei02, ["40005700",  "010000008", "007004900",
              "000005030", "000000174", "004620000",
              "530200000", "000000000", "000000416"]).

% tabuleiro(Nome, Tab): Tab é o tabuleiro do caso Nome, já com as células
% vazias representadas como variáveis lógicas.
tabuleiro(Nome, Tab) :-
    puzzle(Nome, Linhas),
    ler_tabuleiro(Linhas, Tab).

% ==========================================================================
% 6. LEITURA E ESCRITA (a "borda" do programa, onde há efeitos colaterais)
% ==========================================================================

% ler_tabuleiro(Linhas, Tab): as linhas de texto descrevem o tabuleiro Tab.
% Falha (sem erro) se o formato for inválido: quantidade de linhas diferente
% de 9, linha com tamanho diferente de 9 ou caractere que não é dígito.
ler_tabuleiro(Linhas, Tab) :-
    length(Linhas, 9),
    maplist(ler_linha, Linhas, Tab).

ler_linha(Texto, Linha) :-
    string_chars(Texto, Chars),
    length(Chars, 9),
    maplist(ler_celula, Chars, Linha).

% ler_celula(Caractere, Valor)
ler_celula('0', _) :- !.        % CORTE: '0' (ou '.') vira variável livre e
ler_celula('.', _) :- !.        % não deve cair na cláusula de dígito abaixo.
ler_celula(Ch, D) :-
    atom_number(Ch, D),
    digito(D).

% imprimir(Tab): escreve 9 linhas de 9 dígitos.
imprimir(Tab) :-
    forall(member(Linha, Tab),
           ( atomic_list_concat(Linha, Texto),
             writeln(Texto) )).

% main: lê stdin, resolve e escreve stdout — mesmo contrato das outras
% versões (ENTRADA INVALIDA para formato errado, SEM SOLUCAO quando a
% relação resolver/2 não tem nenhuma resposta).
main :-
    read_string(user_input, _, Texto),
    split_string(Texto, "\n", " \r\t", Partes),
    exclude(==(""), Partes, Linhas),
    (   ler_tabuleiro(Linhas, Tab)
    ->  (   resolver(Tab, Solucao)            % "->" pega só a 1ª solução
        ->  imprimir(Solucao)                 % (corte implícito)
        ;   writeln('SEM SOLUCAO')
        )
    ;   writeln('ENTRADA INVALIDA')
    ).
