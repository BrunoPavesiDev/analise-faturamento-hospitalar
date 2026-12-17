
# Análise de Faturamento Hospitalar

## Insights e Recomendações de Negócio

---

## 1. Objetivo da análise

Este documento apresenta os principais resultados da análise exploratória de dados (EDA) aplicada ao faturamento hospitalar de uma rede fictícia de hospitais.

O objetivo é identificar oportunidades de melhoria financeira e operacional, compreender a distribuição dos valores em aberto e apoiar a tomada de decisão por meio de dados.

A análise contempla:

- 100.000 contas hospitalares;
- 10 hospitais;
- 8 convênios;
- 6 setores;
- 10 etapas de faturamento;
- 3.273 registros de glosas;
- Período de janeiro de 2025 a dezembro de 2026.

Todos os dados utilizados neste projeto são sintéticos.

---

## 2. Visão executiva

| Indicador | Resultado |
|---|---:|
| Total de contas | 100.000 |
| Valor total das contas | R$ 1.864.772.914,40 |
| Valor faturado | R$ 1.264.086.782,80 |
| Valor recebido | R$ 863.412.421,72 |
| Saldo a faturar | R$ 600.686.131,60 |
| Saldo a receber | R$ 400.674.361,08 |
| Saldo total em aberto | R$ 1.001.360.492,68 |
| Taxa de faturamento | 67,79% |
| Taxa de recebimento | 68,30% |
| Ticket médio | R$ 18.647,73 |
| Valor glosado | R$ 9.103.712,96 |
| Valor recuperado | R$ 3.375.052,82 |
| Valor não recuperado | R$ 5.728.660,14 |
| Taxa de glosa | 0,72% |
| Taxa de recuperação | 37,07% |

A rede apresenta aproximadamente R$ 1 bilhão em saldo aberto, distribuído entre valores ainda não faturados e valores faturados que ainda não foram integralmente recebidos.

---

## 3. Principais insights

### 3.1. Concentração financeira das contas

A média das contas hospitalares é de R$ 18.647,73, enquanto a mediana é de R$ 4.032,97.

Essa diferença indica uma distribuição assimétrica, influenciada por contas de valores elevados.

As contas de internação representam aproximadamente 19,74% do volume total, mas concentram cerca de 81,30% do valor financeiro.

Além disso, as 25% maiores contas concentram aproximadamente 85,47% do valor total da base.

**Recomendação:**

Priorizar o acompanhamento das contas de maior valor, considerando também sua antiguidade, situação operacional e possibilidade de recebimento.

### 3.2. Priorização financeira por Pareto

Foram identificadas 58.511 contas com saldo em aberto.

A análise de concentração demonstrou que apenas 10.155 dessas contas representam aproximadamente 80% do saldo total em aberto.

| Indicador | Resultado |
|---|---:|
| Contas com saldo em aberto | 58.511 |
| Contas priorizadas | 10.155 |
| Percentual das contas em aberto | 17,36% |
| Saldo priorizado | R$ 801.091.926,93 |
| Percentual financeiro priorizado | 80,0004% |

**Recomendação:**

Criar uma carteira prioritária de acompanhamento financeiro, direcionando os esforços operacionais inicialmente para as contas de maior impacto.

A priorização por valor deve ser complementada por critérios de antiguidade, risco e complexidade.

### 3.3. Gargalos no faturamento

A rede possui aproximadamente R$ 600,69 milhões em valores ainda não faturados.

As etapas com maior concentração financeira são:

| Etapa | Quantidade de contas | Saldo a faturar |
|---|---:|---:|
| Auditoria Externa | 6.527 | R$ 118,89 milhões |
| Recepção | 5.313 | R$ 112,70 milhões |
| Análise de Pendências | 4.900 | R$ 91,98 milhões |

A Auditoria Externa apresenta a maior concentração de saldo a faturar.

**Recomendação:**

Investigar as causas das pendências nessas etapas, avaliar a capacidade operacional das equipes e acompanhar a evolução dos saldos.

A concentração financeira, isoladamente, não comprova baixa produtividade.

### 3.4. Análise por hospital

Os hospitais com maior saldo total em aberto são:

| Hospital | Saldo em aberto |
|---|---:|
| Hospital Oeste | R$ 104,67 milhões |
| Hospital Norte | R$ 104,58 milhões |
| Hospital Central | R$ 102,56 milhões |
| Hospital Horizonte | R$ 102,35 milhões |

O Hospital Norte apresenta a menor taxa de faturamento, com 66,30%.

O Hospital Horizonte apresenta a maior taxa de faturamento, com 68,64%.

**Recomendação:**

Realizar acompanhamento individualizado por hospital, comparando indicadores absolutos e relativos.

Hospitais com maior volume financeiro não devem ser automaticamente classificados como menos eficientes.

### 3.5. Análise por convênio

Os convênios com maior saldo a receber são:

| Convênio | Saldo a receber |
|---|---:|
| Global Saúde | R$ 51,53 milhões |
| Bem Estar Saúde | R$ 51,41 milhões |
| Essencial Saúde | R$ 50,28 milhões |

O convênio Vital Care apresenta a maior taxa de glosa, com 0,83%.

O convênio Premium Medical apresenta a menor taxa de recuperação de glosas, com 30,37%.

**Recomendação:**

Monitorar os convênios considerando saldo a receber, prazo de pagamento, taxa de glosa e capacidade de recuperação.

Investigar possíveis causas contratuais, documentais e operacionais antes de propor intervenções.

### 3.6. Antiguidade dos recebíveis

O saldo a receber acima de 180 dias corresponde a R$ 261.098.007,62.

Esse valor representa aproximadamente 65,17% do saldo total a receber.

A concentração de valores antigos indica uma oportunidade relevante de investigação e acompanhamento financeiro.

**Recomendação:**

Estruturar uma análise de aging dos recebíveis, segmentando os valores por faixas de antiguidade:

- Até 30 dias;
- De 31 a 60 dias;
- De 61 a 90 dias;
- De 91 a 180 dias;
- Acima de 180 dias.

A antiguidade deve ser analisada em conjunto com os prazos contratuais, pois uma conta antiga não representa necessariamente inadimplência.

### 3.7. Recuperação de glosas

A base apresenta 3.273 registros de glosas, totalizando aproximadamente R$ 9,10 milhões.

Desse valor, R$ 3,38 milhões foram recuperados, resultando em uma taxa de recuperação de 37,07%.

O saldo não recuperado corresponde a aproximadamente R$ 5,73 milhões.

**Recomendação:**

- Identificar os principais motivos de glosa;
- Priorizar recursos de maior impacto financeiro;
- Monitorar os prazos de contestação;
- Investigar causas recorrentes;
- Desenvolver ações preventivas.

O valor não recuperado não deve ser automaticamente interpretado como perda definitiva.

### 3.8. Identificação de outliers

A aplicação do método do intervalo interquartil (IQR) apresentou os seguintes resultados:

| Indicador | Resultado |
|---|---:|
| Primeiro quartil (Q1) | R$ 1.958,91 |
| Terceiro quartil (Q3) | R$ 11.847,39 |
| Intervalo interquartil | R$ 9.888,48 |
| Limite inferior | -R$ 12.873,82 |
| Limite superior | R$ 26.680,11 |
| Outliers na análise geral | 16.580 |
| Outliers por tipo de atendimento | 0 |

A segmentação por tipo de atendimento demonstrou que os valores considerados atípicos na análise geral são compatíveis com as características financeiras dos respectivos grupos, segundo o critério utilizado.

**Recomendação:**

Avaliar valores atípicos dentro de grupos comparáveis antes de classificá-los como inconsistências ou removê-los da base.

### 3.9. Evolução temporal

A análise temporal contemplou 24 meses, utilizando:

- Comparação mensal (MoM);
- Comparação anual (YoY);
- Acumulado anual (YTD);
- Média móvel de três meses;
- Evolução do faturamento;
- Evolução dos recebimentos.

Dezembro de 2026 foi identificado como um mês parcial, considerando a data de referência da base em 15/12/2026.

**Recomendação:**

Evitar comparações diretas entre meses completos e meses parciais.

Utilizar períodos equivalentes e indicadores acumulados para acompanhar tendências financeiras.

---

## 4. Plano de ação

| Prioridade | Ação | Indicador de acompanhamento |
|---|---|---|
| Alta | Priorizar contas de maior impacto financeiro | Saldo em aberto |
| Alta | Investigar recebíveis acima de 180 dias | Aging financeiro |
| Alta | Investigar gargalos na Auditoria Externa | Saldo a faturar |
| Alta | Melhorar o acompanhamento das glosas | Taxa de recuperação |
| Média | Monitorar o desempenho dos hospitais | Taxa de faturamento |
| Média | Avaliar o desempenho dos convênios | Taxa de recebimento |
| Média | Acompanhar tendências mensais | MoM, YoY e YTD |
| Contínua | Monitorar a qualidade dos dados | Indicadores de inconsistência |

As prioridades apresentadas são propostas analíticas e devem ser validadas com as áreas responsáveis antes de sua implementação.

---

## 5. Metodologia

A análise foi realizada utilizando PostgreSQL sobre uma base analítica estruturada por meio de um pipeline ETL desenvolvido em Python.

Foram aplicadas as seguintes técnicas:

- Estatística descritiva;
- Análise exploratória de dados;
- Segmentação dimensional;
- Análise de indicadores financeiros;
- Análise temporal;
- Análise de Pareto;
- Classificação por quartis;
- Identificação de outliers;
- Common Table Expressions (CTEs);
- Subconsultas;
- Window Functions;
- Rankings e percentuais acumulados.

As consultas foram desenvolvidas utilizando o schema analytics, composto por tabelas fato e dimensão.

### Consultas SQL

- `sql/08_exploratory_analysis.sql`
- `sql/09_financial_analysis.sql`
- `sql/10_hospital_analysis.sql`
- `sql/11_insurance_analysis.sql`
- `sql/12_department_stage_analysis.sql`
- `sql/13_temporal_analysis.sql`
- `sql/14_advanced_analysis.sql`

---

## 6. Qualidade e confiabilidade dos dados

Antes da realização das análises, a base foi submetida a validações automatizadas de qualidade.

Foram verificados:

- Quantidade de registros;
- Integridade financeira;
- Duplicidade de contas;
- Duplicidade de glosas;
- Consistência dos saldos;
- Integridade dos relacionamentos;
- Correspondência entre contas e glosas;
- Correspondência entre contas e hospitais.

As oito validações automatizadas do pipeline foram aprovadas.

A análise financeira também apresentou diferença de R$ 0,00 na conferência dos saldos e nenhuma conta inconsistente segundo as regras verificadas.

---

## 7. Limitações da análise

Este projeto possui finalidade exclusivamente educacional e utiliza dados sintéticos.

Os resultados não representam hospitais, pacientes ou convênios reais.

As principais limitações são:

- Ausência de informações contratuais reais;
- Ausência de histórico completo de movimentações entre etapas;
- Ausência de informações detalhadas sobre produtividade das equipes;
- Distribuições financeiras influenciadas pelas regras de geração dos dados;
- Ausência de informações sobre vencimentos contratuais;
- Período final parcialmente concluído;
- Impossibilidade de estabelecer relações causais apenas com análises descritivas.

As recomendações apresentadas representam hipóteses e oportunidades de melhoria dentro do cenário simulado.

---

## 8. Conclusão

A análise exploratória permitiu transformar dados hospitalares sintéticos em informações relevantes para a gestão financeira e operacional.

Os principais resultados demonstram oportunidades relacionadas à priorização de contas, redução de gargalos de faturamento, acompanhamento de recebíveis antigos e recuperação de glosas.

A combinação entre Python, PostgreSQL, modelagem dimensional, estatística e SQL avançado possibilitou a construção de uma base analítica estruturada e validada.

A próxima etapa do projeto será aprofundar as análises utilizando Python e desenvolver visualizações que facilitem a interpretação dos indicadores e a tomada de decisão.

---

**Autor:** Bruno Piffardinie Pavesi

**Projeto:** Análise de Faturamento Hospitalar

**Tecnologias:** Python, PostgreSQL, Pandas, SQLAlchemy e Git/GitHub.

**Natureza dos dados:** 100% sintéticos.

**Data de referência:** 15/12/2026.
