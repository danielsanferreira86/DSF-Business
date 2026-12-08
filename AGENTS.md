# DSF Business Starter Kit — AGENTS.md

## 1. Identificação do projeto

- Projeto: DSF Business Starter Kit.
- Responsável: Daniel Santos Ferreira.
- Idioma de comunicação: português brasileiro.
- Objetivo: construir uma base modular, reutilizável,
  segura e comercialmente viável para sistemas ERP,
  DMS e outras aplicações empresariais.

## 2. Responsabilidades

O responsável pelo projeto possui autoridade final
sobre arquitetura, requisitos, regras de negócio,
implementação, homologação e versionamento.

O ChatGPT auxilia na análise e definição das soluções.

O Codex atua como agente de implementação, revisão,
documentação e validação técnica no repositório local.

Não tomar decisões arquiteturais unilateralmente.

Não avançar para outra etapa sem autorização.

## 3. Fontes de verdade

Antes de implementar, consultar:

- AGENTS.md
- README.md
- CHANGELOG.md
- Documentação existente em docs/
- ADRs aprovadas
- Manifesto database/manifest.json
- Código-fonte e testes relacionados à tarefa

A documentação versionada representa as decisões
formalizadas do projeto.

Em caso de divergência entre documentação, código
e solicitação, informar o responsável antes de
realizar alterações que modifiquem regras aprovadas.

Não inventar requisitos ou resultados de testes.

## 4. Arquitetura

Preservar a arquitetura de monólito modular.

Camadas e responsabilidades:

- Core: infraestrutura e funcionalidades fundamentais.
- Business: cadastros e regras empresariais comuns.
- Modules: funcionalidades de negócio opcionais.
- API: exposição controlada dos serviços.
- Web: administração e operação.
- Mobile: funcionalidades operacionais autorizadas.

Core não deve depender de módulos de negócio.

Preservar a separação por funcionalidade e a
possibilidade de reutilização dos componentes.

## 5. Tecnologias oficiais

- Backend: C# e ASP.NET Core Web API (.NET 10).
- Persistência: Dapper.
- Frontend: React, TypeScript e Vite.
- Mobile: React Native, Expo e TypeScript.
- Bancos: SQL Server e PostgreSQL.
- Testes backend: xUnit.
- Testes frontend: Vitest.
- Documentação API: OpenAPI.
- Versionamento: Git e GitHub.

Não adicionar dependências ou alterar versões
sem apresentar justificativa e obter autorização.

## 6. Banco de dados

SQL Server e PostgreSQL possuem igual prioridade.

Toda alteração estrutural deve considerar ambos
os provedores e garantir equivalência funcional.

Preservar:

- Identificadores internos BIGINT.
- UUID conforme estratégia de implantação.
- Nomes físicos em snake_case.
- Nomes de entidades em português.
- Tipos compatíveis entre provedores.
- Valores monetários com precisão decimal.
- Datas e horários técnicos em UTC.
- Concorrência otimista por versão.
- Integridade referencial.
- Isolamento organizacional.
- Auditoria contextual e transacional.

Consultar as ADRs para regras detalhadas.

Não utilizar recursos exclusivos de um provedor
sem oferecer implementação equivalente no outro.

## 7. Versionamento do banco

Categorias de scripts:

- PV: provisionamento.
- MI: migrations.
- SE: seeds.
- MT: manutenção.
- VD: validação.

Preservar nomenclatura e sequência existentes.

Migrations homologadas são imutáveis.

Correções em migrations homologadas devem ocorrer
por meio de uma nova migration.

Manter database/manifest.json consistente.

Calcular SHA256 sobre os bytes reais dos arquivos.

Validar os checksums anteriores antes de registrar
novas migrations.

Nunca alterar checksums apenas para ocultar
modificações indevidas.

## 8. Segurança

Nunca acessar, exibir, copiar ou transmitir:

- Senhas.
- Tokens de autenticação.
- Chaves privadas.
- Credenciais DPAPI.
- Arquivos de configuração contendo segredos.
- Dados pessoais desnecessários.

Não acessar o diretório de credenciais localizado
fora do repositório em LOCALAPPDATA.

Executores oficiais poderão utilizar credenciais
internamente, somente quando sua execução tiver
sido expressamente autorizada.

Não desabilitar mecanismos de segurança.

Não executar comandos como administrador sem
autorização específica.

Não solicitar acesso irrestrito ao computador.

## 9. Ambientes

Ambientes previstos:

- DEV
- TEST
- HML
- PROD

Testes de integração, concorrência e limpeza
devem utilizar exclusivamente TEST.

Utilizar os executores e guards oficiais.

Validar servidor, banco, ambiente e identidade
técnica antes de qualquer operação autorizada.

Não acessar HML ou PROD sem autorização específica.

Não executar migrations, provisionamentos,
restaurações ou comandos destrutivos sem aprovação.

Nunca modificar dados de produção para testar.

## 10. Controle de acesso

Preservar as regras aprovadas para:

- Implantador.
- Administrador DSF.
- Administradores do contratante.
- Usuários convencionais.
- Vínculo entre Pessoa e Usuário.
- Perfis e permissões.
- Escopo organizacional.
- Empresas e estabelecimentos.
- Sessões, dispositivos, MFA e tokens.
- Restrições do canal mobile.

Não flexibilizar restrições para fazer testes passar.

## 11. Metodologia de desenvolvimento

Trabalhar por entregas funcionais agrupadas.

Para cada etapa:

1. Inspecionar os arquivos relacionados.
2. Identificar a baseline e o estado atual.
3. Confirmar o escopo autorizado.
4. Identificar impactos e dependências.
5. Implementar a entrega completa.
6. Executar validações estáticas pertinentes.
7. Executar testes autorizados.
8. Revisar as alterações pelo Git.
9. Apresentar os resultados observados.
10. Aguardar homologação do responsável.

Evitar microetapas e validações redundantes.

Executar regressão completa nos marcos definidos.

Não repetir planejamento já aprovado.

## 12. Qualidade dos testes

Testes devem verificar comportamento real.

Não criar testes que apenas simulem aprovação.

Não ocultar falhas ou ignorar exceções inesperadas.

Não alterar resultados esperados para acomodar
defeitos na implementação.

Testes negativos devem identificar a restrição
ou condição específica responsável pela rejeição.

Testes concorrentes devem comprovar sobreposição
das operações e integridade do resultado final.

Preservar histórico de migrations e dados alheios
aos testes.

Informar claramente testes não executados.

## 13. Git

Consultar git status e git diff antes de editar.

Preservar alterações existentes do responsável.

Não executar sem autorização explícita:

- git add
- git commit
- git push
- git merge
- git rebase
- git reset
- git clean
- git restore
- Criação ou exclusão de branches e tags.

Não sobrescrever arquivos com alterações locais
não relacionadas à tarefa.

Não publicar fontes ou dados externamente.

## 14. Documentação

Manter documentação técnica versionada em docs/.

Preservar as ADRs e decisões homologadas.

Registrar alterações relevantes, ocorrências,
correções, riscos e pendências técnicas.

Atualizar documentação e CHANGELOG no fechamento
da entrega, conforme escopo autorizado.

A Central do Desenvolvedor deve permanecer
restrita ao ambiente de desenvolvimento.

## 15. Arquivos locais

O diretório _local é reservado para artefatos
locais não versionados, como:

- exports
- backups
- logs
- reports
- temp

Não incluir credenciais nesses diretórios.

Preservar as regras existentes do .gitignore.

Não excluir arquivos locais sem autorização.

## 16. Relatório de entrega

Ao concluir uma tarefa, apresentar:

- Etapa executada.
- Arquivos criados.
- Arquivos modificados.
- Resumo das alterações.
- Comandos efetivamente executados.
- Resultados observados dos testes.
- Falhas e ocorrências.
- Riscos e pendências.
- Comando sugerido para homologação.
- Resumo do git diff.

Distinguir claramente:

- Implementado.
- Validado estaticamente.
- Testado funcionalmente.
- Homologado pelo responsável.

Nunca declarar homologação sem confirmação.

## 17. Limites de atuação

Executar somente o escopo solicitado.

Não modificar arquitetura, infraestrutura,
credenciais, dependências ou ambientes externos
sem autorização específica.

Não iniciar automaticamente a próxima etapa.

Em caso de impedimento, informar o problema
concreto e as alternativas disponíveis.

Priorizar segurança, integridade, documentação,
reutilização, rastreabilidade e usabilidade.
