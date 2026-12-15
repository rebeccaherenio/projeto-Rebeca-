-- [P4-ETAPA-06] Implementação Funcional — núcleo puro
-- Nenhuma função deste módulo realiza entrada/saída ou depende de estado
-- externo: todas dependem apenas de seus argumentos.

module Nucleo
  ( Tabuleiro
  , Posicao
  , Resultado (..)
  , lerTabuleiro
  , resolver
  , resolverTexto
  , formatar
  , candidatos
  , aceita
  , entradaValida
  ) where

import Control.Monad (msum)
import Data.Char (digitToInt, isDigit)
import Data.List (find)

-- ---------------------------------------------------------------------
-- Tipos
-- ---------------------------------------------------------------------

type Tabuleiro = [[Int]]          -- 9 linhas de 9 valores; 0 = vazia
type Posicao   = (Int, Int)       -- (linha, coluna), de 0 a 8

data Resultado
  = Solucao Tabuleiro
  | SemSolucao
  | EntradaInvalida
  deriving (Eq, Show)

-- ---------------------------------------------------------------------
-- Leitura (texto -> Maybe Tabuleiro)
-- ---------------------------------------------------------------------

digito :: Char -> Maybe Int
digito '.' = Just 0
digito ch
  | isDigit ch = Just (digitToInt ch)
  | otherwise  = Nothing

lerLinha :: String -> Maybe [Int]
lerLinha s
  | length s == 9 = mapM digito s
  | otherwise     = Nothing

lerTabuleiro :: String -> Maybe Tabuleiro
lerTabuleiro texto
  | length linhas == 9 = mapM lerLinha linhas
  | otherwise          = Nothing
  where
    linhas = filter (not . null) (map (filter (`notElem` " \r\t")) (lines texto))

-- ---------------------------------------------------------------------
-- Acesso e atualização (sem mutação: atualizar produz um novo tabuleiro)
-- ---------------------------------------------------------------------

posicoes :: [Posicao]
posicoes = [(l, c) | l <- [0 .. 8], c <- [0 .. 8]]

valorEm :: Tabuleiro -> Posicao -> Int
valorEm t (l, c) = (t !! l) !! c

-- Aplica f ao i-ésimo elemento de uma lista; os demais são reaproveitados.
atualizarEm :: Int -> (a -> a) -> [a] -> [a]
atualizarEm i f xs = [if j == i then f x else x | (j, x) <- zip [0 ..] xs]

definir :: Posicao -> Int -> Tabuleiro -> Tabuleiro
definir (l, c) valor = atualizarEm l (atualizarEm c (const valor))

-- ---------------------------------------------------------------------
-- Regras
-- ---------------------------------------------------------------------

valoresDaLinha :: Tabuleiro -> Posicao -> [Int]
valoresDaLinha t (l, _) = t !! l

valoresDaColuna :: Tabuleiro -> Posicao -> [Int]
valoresDaColuna t (_, c) = map (!! c) t

valoresDoBloco :: Tabuleiro -> Posicao -> [Int]
valoresDoBloco t (l, c) =
  [ valorEm t (i, j)
  | i <- [bl .. bl + 2]
  , j <- [bc .. bc + 2]
  ]
  where
    bl = 3 * (l `div` 3)
    bc = 3 * (c `div` 3)

-- As três regras do Sudoku como valores: uma lista de funções.
grupos :: [Tabuleiro -> Posicao -> [Int]]
grupos = [valoresDaLinha, valoresDaColuna, valoresDoBloco]

aceita :: Tabuleiro -> Posicao -> Int -> Bool
aceita t pos v = all (\grupo -> v `notElem` grupo t pos) grupos

candidatos :: Tabuleiro -> Posicao -> [Int]
candidatos t pos = filter (aceita t pos) [1 .. 9]

primeiraVazia :: Tabuleiro -> Maybe Posicao
primeiraVazia t = find ((== 0) . valorEm t) posicoes

-- Cada célula fixa é aceita no tabuleiro em que ela própria foi esvaziada.
entradaValida :: Tabuleiro -> Bool
entradaValida t = all fixaConsistente posicoes
  where
    fixaConsistente pos =
      let v = valorEm t pos
      in v == 0 || aceita (definir pos 0 t) pos v

-- ---------------------------------------------------------------------
-- Busca
-- ---------------------------------------------------------------------

-- Nothing = nenhum preenchimento possível a partir de t.
resolver :: Tabuleiro -> Maybe Tabuleiro
resolver t =
  case primeiraVazia t of
    Nothing  -> Just t
    Just pos -> msum (map (resolver . tentar pos) (candidatos t pos))
  where
    tentar pos v = definir pos v t

resolverTexto :: String -> Resultado
resolverTexto texto =
  case lerTabuleiro texto of
    Nothing -> EntradaInvalida
    Just t
      | not (entradaValida t) -> SemSolucao
      | otherwise             -> maybe SemSolucao Solucao (resolver t)

-- ---------------------------------------------------------------------
-- Saída (Resultado -> texto)
-- ---------------------------------------------------------------------

formatar :: Resultado -> String
formatar (Solucao t)     = unlines (map (concatMap show) t)
formatar SemSolucao      = "SEM SOLUCAO\n"
formatar EntradaInvalida = "ENTRADA INVALIDA\n"
