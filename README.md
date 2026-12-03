# SGEI — Sistema de Gerenciamento de Escola de Idiomas

Projeto final da disciplina de Banco de Dados. O sistema modela a operação acadêmica e financeira de uma escola de idiomas, incluindo alunos, professores, idiomas, níveis, cursos, salas, turmas, matrículas, aulas, frequência, avaliações e mensalidades.

## Tecnologias

- PostgreSQL 14 ou superior
- SQL e PL/pgSQL
- Git e GitHub

## Documentação

| Etapa | Arquivo |
|---|---|
| Modelo conceitual | [PDF](documentacao/01_modelo_conceitual.pdf) |
| Modelo lógico | [PDF](documentacao/02_modelo_logico.pdf) |
| Modelo físico | [PDF](documentacao/03_modelo_fisico_padronizado.pdf) |
| Dicionário de dados | [PDF](documentacao/04_dicionario_de_dados.pdf) |
| Regras de negócio e objetos do banco | [PDF](documentacao/05_regras_de_negocio_e_objetos.pdf) |
| Infraestrutura e operações | [PDF](documentacao/06_infraestrutura_e_operacoes.pdf) |

O [diagrama conceitual](diagramas/diagrama_brmodelo.pdf) utiliza a notação visual do brModelo.

## Scripts SQL

Execute na ordem abaixo em um banco vazio, usando uma conta autorizada a criar esquemas e objetos:

1. [03_modelo_fisico.sql](sql/03_modelo_fisico.sql): esquema `sgei`, 12 tabelas, restrições, índices, funções de gatilho e gatilhos.
2. [05_objetos_banco.sql](sql/05_objetos_banco.sql): procedimentos, funções acadêmicas e views.

Exemplo no terminal, com PostgreSQL instalado e configurado:

```sh
createdb -U postgres sgei_db
psql -U postgres -d sgei_db -v ON_ERROR_STOP=1 -f sql/03_modelo_fisico.sql
psql -U postgres -d sgei_db -v ON_ERROR_STOP=1 -f sql/05_objetos_banco.sql
```

Alternativamente, use o Query Tool do pgAdmin no banco criado e execute cada arquivo integralmente, na mesma ordem. Os scripts não foram projetados para reinstalação sobre um esquema já existente.

## Consultas de verificação

```sql
SELECT table_name FROM information_schema.tables
WHERE table_schema = 'sgei' AND table_type = 'BASE TABLE';
SELECT * FROM sgei.vw_vagas_disponiveis;
SELECT * FROM sgei.vw_alunos_matriculados;
SELECT * FROM sgei.vw_desempenho_academico;
SELECT * FROM sgei.vw_mensalidades_atrasadas;
```

As views podem retornar zero linhas antes do cadastro de dados.

## Regras principais

O modelo prevê CPF único por cadastro, integridade referencial, controle de vagas e capacidade das salas, prevenção de conflitos de horários e validação de frequência. As funções acadêmicas utilizam média mínima 7,0 e frequência mínima 75%. As mensalidades vencidas e não pagas são identificadas por uma view.

## Escopo e validação

Projeto acadêmico de banco de dados. A infraestrutura e as metas de serviço são propostas documentadas, não uma implantação em produção. Os scripts foram preparados para PostgreSQL, mas ainda não possuem execução prática comprovada neste pacote. Não inclui dados pessoais reais, senhas ou credenciais.
