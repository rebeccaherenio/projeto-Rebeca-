-- [P4-ETAPA-06] Implementação Funcional — ponto de contato com o mundo externo
-- Único módulo com efeitos colaterais: lê stdin e escreve stdout.

module Main (main) where

import Nucleo (formatar, resolverTexto)

main :: IO ()
main = getContents >>= putStr . formatar . resolverTexto
