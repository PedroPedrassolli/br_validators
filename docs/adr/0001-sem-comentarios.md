# ADR 0001: código sem comentários

- **Data:** 13/12/2026
- **Situação:** aceita (BRV-31). É a mesma regra do Duel Project.

## Contexto

A regra de cada documento e o link da fonte oficial ficavam no comentário do módulo, e o
resto do porquê espalhado pelo código, pela página e pelos workflows. Comentário envelhece
sem ninguém perceber. O Pedro pediu a regra do Duel Project aqui também.

## Decisão

1. **Sem comentários** em Ruby, nos YAML, nos scripts, no HTML e na página (JavaScript, CSS e
   testes).
2. **Ficam só** a versão ao lado da Action fixada pelo SHA (`uses: ...@<sha> # v4.2.2`) e o que
   as ferramentas leem: `#!`, `frozen_string_literal`, `rubocop:disable`, `shellcheck disable`,
   `zizmor: ignore` e `eslint-disable`. O `Style/Documentation` do RuboCop, que pede comentário
   em cada módulo, fica desligado.
3. **Onde mora o porquê:**
   - a regra de cada documento, com o link da fonte oficial, fica em
     [`docs/regras-por-arquivo.md`](../regras-por-arquivo.md);
   - o uso da gem e a lista de documentos ficam no README e as assinaturas em `sig/`;
   - o que não é óbvio na página, nos testes, nos scripts e nos workflows fica em
     [`docs/cuidados-no-codigo.md`](../cuidados-no-codigo.md);
   - o motivo de cada mudança fica no PR e no card do Jira.

## Consequências

- Mudou uma regra ou uma fonte? Atualize o doc no mesmo PR.
- Os comentários saíram com uma ferramenta que compara a árvore de sintaxe antes e depois de
  cada arquivo: o código não mudou, então não sai versão nova da gem por isso.
