# Guia de Contribuição - Cedro Seguros AI

Obrigado por seu interesse em contribuir com o projeto Cedro Seguros AI! Este documento fornece diretrizes para contribuições efetivas e colaboração produtiva.

## 📋 Índice

1. [Como Contribuir](#como-contribuir)
2. [Tipos de Contribuição](#tipos-de-contribuição)
3. [Configuração do Ambiente](#configuração-do-ambiente)
4. [Processo de Desenvolvimento](#processo-de-desenvolvimento)
5. [Padrões e Convenções](#padrões-e-convenções)
6. [Testes](#testes)
7. [Documentação](#documentação)
8. [Pull Requests](#pull-requests)
9. [Issues](#issues)
10. [Código de Conduta](#código-de-conduta)

## 🤝 Como Contribuir

### Primeiros Passos

1. **Fork o repositório** no GitHub
2. **Clone seu fork** localmente
3. **Configure o ambiente** seguindo o [SETUP.md](docs/SETUP.md)
4. **Crie uma branch** para sua contribuição
5. **Faça suas alterações**
6. **Teste suas alterações**
7. **Submeta um Pull Request**

### Onde Começar

- **Issues marcadas como `good first issue`**: Ideais para novos contribuidores
- **Issues com label `help wanted`**: Precisamos de ajuda da comunidade
- **Documentação**: Sempre há espaço para melhorias
- **Testes**: Adicionar cobertura de testes é sempre bem-vindo

## 🎯 Tipos de Contribuição

### 1. Correções de Bugs
- Reporte bugs através de issues
- Inclua steps para reproduzir
- Forneça logs e screenshots quando relevante
- Teste sua correção antes de submeter

### 2. Novas Funcionalidades
- Discuta a funcionalidade em uma issue primeiro
- Garanta que alinha com os objetivos do projeto
- Inclua testes e documentação
- Siga os padrões de código existentes

### 3. Melhorias de Performance
- Inclua benchmarks antes/depois
- Documente o impacto da melhoria
- Garanta que não quebra funcionalidades existentes

### 4. Documentação
- Melhore clareza e precisão
- Adicione exemplos práticos
- Mantenha consistência de estilo
- Atualize documentação técnica

### 5. Workflows n8n
- Teste workflows completamente
- Documente configurações necessárias
- Inclua exemplos de uso
- Garanta compatibilidade

## ⚙️ Configuração do Ambiente

### Pré-requisitos
```bash
# Docker e Docker Compose
docker --version
docker-compose --version

# Git
git --version

# Node.js (para desenvolvimento)
node --version
npm --version
```

### Setup Local
```bash
# 1. Clone seu fork
git clone https://github.com/SEU_USERNAME/cedro-seguros-ai.git
cd cedro-seguros-ai

# 2. Adicione o repositório original como upstream
git remote add upstream https://github.com/original-repo/cedro-seguros-ai.git

# 3. Configure variáveis de ambiente
cp .env.example .env
# Edite .env com suas configurações

# 4. Inicie os serviços
docker-compose up -d

# 5. Verifique se tudo está funcionando
./scripts/health-check.sh
```

### Ambiente de Desenvolvimento
```bash
# Para desenvolvimento com hot-reload
docker-compose -f docker-compose.yml -f docker-compose.dev.yml up -d

# Verificar logs
docker-compose logs -f n8n
```

## 🔄 Processo de Desenvolvimento

### Git Flow

1. **Sempre trabalhe em branches**
```bash
git checkout -b feature/nova-funcionalidade
# ou
git checkout -b fix/correcao-bug
# ou
git checkout -b docs/atualizacao-readme
```

2. **Mantenha seu fork atualizado**
```bash
git fetch upstream
git checkout main
git merge upstream/main
git push origin main
```

3. **Commits pequenos e focados**
```bash
git add arquivo_modificado.json
git commit -m "feat: adiciona validação de CPF no workflow"
```

4. **Push e Pull Request**
```bash
git push origin feature/nova-funcionalidade
# Então abra o PR no GitHub
```

### Convenções de Branch

- `feature/` - Novas funcionalidades
- `fix/` - Correções de bugs
- `docs/` - Melhorias na documentação
- `refactor/` - Refatorações de código
- `test/` - Adição de testes
- `chore/` - Tarefas de manutenção

## 📝 Padrões e Convenções

### Commits (Conventional Commits)

Siga o padrão [Conventional Commits](https://www.conventionalcommits.org/):

```
tipo(escopo): descrição

[corpo opcional]

[rodapé opcional]
```

**Tipos permitidos:**
- `feat`: Nova funcionalidade
- `fix`: Correção de bug
- `docs`: Documentação
- `style`: Formatação
- `refactor`: Refatoração
- `test`: Testes
- `chore`: Manutenção

**Exemplos:**
```bash
feat(webhook): adiciona validação de número de telefone
fix(escalation): corrige timeout na escalação de leads
docs(api): atualiza documentação da integração Z-API
test(workflow): adiciona testes para processamento de áudio
```

### Workflows n8n

#### Estrutura de Arquivo
```json
{
  "name": "Nome Descritivo do Workflow",
  "nodes": [...],
  "connections": {...},
  "active": false,
  "settings": {
    "executionOrder": "v1"
  }
}
```

#### Nomenclatura de Nós
- Use nomes descritivos em português
- Capitalize a primeira letra
- Use espaços ao invés de underscores
- Exemplo: "Processa Mensagem de Áudio"

#### Documentação de Nós
```javascript
// Adicione comentários explicativos
// Este nó processa mensagens de áudio através da API OpenAI
const audioData = $json.audio;
```

### Documentação

#### Markdown
- Use títulos hierárquicos apropriados
- Inclua índice para documentos longos
- Adicione exemplos de código
- Use blocos de código com sintaxe highlight

#### Comentários de Código
```javascript
/**
 * Processa escalação de leads para seguro auto
 * @param {Object} leadData - Dados do lead coletados
 * @param {string} phone - Número de telefone do lead
 * @returns {boolean} Success status
 */
function processAutoEscalation(leadData, phone) {
  // Implementação...
}
```

## 🧪 Testes

### Tipos de Teste

#### 1. Testes de Webhook
```bash
# Teste básico de conectividade
curl -X POST http://localhost:5678/webhook/cedro \
  -H "Content-Type: application/json" \
  -d @examples/webhook-payload.json

# Teste de diferentes tipos de mensagem
./scripts/test-webhooks.sh
```

#### 2. Testes de Workflow
- Importe workflows em ambiente de teste
- Execute cenários de teste documentados
- Verifique escalações e logs
- Valide integrações com APIs externas

#### 3. Testes de Integração
```bash
# Teste PostgreSQL
docker exec cedro-postgres psql -U postgres -d cedro_ai -c "SELECT 1;"

# Teste Redis
docker exec cedro-redis redis-cli ping

# Teste n8n
curl http://localhost:5678/healthz
```

### Cenários de Teste Obrigatórios

Antes de submeter PR, teste:

1. **Fluxo básico de texto** ✅
2. **Processamento de imagem** ✅
3. **Processamento de áudio** ✅
4. **Processamento de documento** ✅
5. **Escalação para cada tipo de seguro** ✅
6. **Situações de erro** ✅
7. **Mensagens de grupo (rejeição)** ✅
8. **Usuários bloqueados** ✅

### Relatório de Teste
```markdown
## Checklist de Testes

- [ ] Fluxo de seguro auto novo
- [ ] Fluxo de renovação
- [ ] Processamento de documento PDF
- [ ] Transcrição de áudio
- [ ] Escalação imediata
- [ ] Rejeição de grupos
- [ ] Validação de APIs externas
- [ ] Performance (< 30s resposta)

## Resultados
- **Passou**: 8/8 testes
- **Tempo médio de resposta**: 15s
- **Erros encontrados**: Nenhum
```

## 📚 Documentação

### Atualizações Obrigatórias

Quando sua contribuição afeta:

- **APIs**: Atualize `docs/API_INTEGRATION.md`
- **Fluxos conversacionais**: Atualize `docs/CONVERSATION_FLOW.md`
- **Configuração**: Atualize `docs/SETUP.md`
- **Novos problemas**: Atualize `docs/TROUBLESHOOTING.md`

### Padrões de Documentação

#### Estrutura de Arquivo
```markdown
# Título Principal

Breve descrição do conteúdo.

## 📋 Índice

## Seção 1

### Subseção

Conteúdo com exemplos práticos.

## 📞 Suporte

Como obter ajuda.
```

#### Exemplos de Código
- Sempre inclua exemplos funcionais
- Use dados realistas mas não sensíveis
- Adicione comentários explicativos
- Teste exemplos antes de documentar

## 🔄 Pull Requests

### Antes de Submeter

1. **Sincronize com upstream**
2. **Execute todos os testes**
3. **Atualize documentação relevante**
4. **Verifique lint/formatação**
5. **Teste em ambiente limpo**

### Template de PR

```markdown
## Descrição

Breve descrição das mudanças realizadas.

## Tipo de Mudança

- [ ] Bug fix
- [ ] Nova funcionalidade
- [ ] Breaking change
- [ ] Melhoria de documentação
- [ ] Refatoração

## Como Testar

1. Passo 1
2. Passo 2
3. Resultado esperado

## Checklist

- [ ] Testes passando
- [ ] Documentação atualizada
- [ ] Sem breaking changes
- [ ] Código comentado adequadamente

## Screenshots (se aplicável)

## Issues Relacionadas

Fixes #123
```

### Processo de Review

1. **Automated checks** devem passar
2. **Pelo menos 1 aprovação** de maintainer
3. **Sem conflitos** com branch main
4. **Documentação** atualizada se necessário

### Merge

- Usamos **Squash and merge** para manter histórico limpo
- Título do commit deve seguir Conventional Commits
- Delete branch após merge

## 🐛 Issues

### Reportando Bugs

Use o template:

```markdown
## Descrição do Bug

Descrição clara e concisa do problema.

## Passos para Reproduzir

1. Vá para '...'
2. Clique em '....'
3. Role para baixo até '....'
4. Veja o erro

## Comportamento Esperado

O que deveria acontecer.

## Screenshots

Se aplicável, adicione screenshots.

## Ambiente

- OS: [ex. Ubuntu 20.04]
- Browser: [ex. Chrome 96]
- Versão do projeto: [ex. 1.2.3]

## Informações Adicionais

Logs, configurações, etc.
```

### Sugerindo Melhorias

```markdown
## Resumo

Descrição breve da melhoria.

## Motivação

Por que esta melhoria é útil?

## Solução Proposta

Como implementar a melhoria.

## Alternativas Consideradas

Outras abordagens avaliadas.

## Informações Adicionais

Mockups, referências, etc.
```

### Labels de Issues

- `bug` - Algo não está funcionando
- `enhancement` - Nova funcionalidade ou melhoria
- `documentation` - Melhorias na documentação
- `good first issue` - Bom para novos contribuidores
- `help wanted` - Ajuda da comunidade é bem-vinda
- `question` - Pergunta ou discussão
- `wontfix` - Não será implementado
- `duplicate` - Issue duplicada

## 🤝 Código de Conduta

### Nossos Padrões

**Comportamentos encorajados:**
- Usar linguagem acolhedora e inclusiva
- Respeitar diferentes pontos de vista
- Aceitar crítica construtiva graciosamente
- Focar no que é melhor para a comunidade
- Mostrar empatia com outros membros

**Comportamentos inaceitáveis:**
- Uso de linguagem sexualizada ou imagens
- Comentários insultuosos/depreciativos
- Assédio público ou privado
- Publicar informações privadas de outros
- Outras condutas inadequadas profissionalmente

### Responsabilidades

Maintainers são responsáveis por:
- Clarificar padrões de comportamento aceitável
- Tomar ações corretivas apropriadas
- Remover, editar ou rejeitar contribuições inadequadas
- Banir temporária ou permanentemente contribuidores

### Escopo

Este código se aplica em:
- Espaços do projeto (repos, issues, PRs)
- Espaços públicos representando o projeto
- Comunicações oficiais

### Aplicação

Comportamentos abusivos podem ser reportados para [email]. Todas as reclamações serão investigadas e resultarão em resposta apropriada.

## 📞 Obtendo Ajuda

### Canais de Comunicação

- **Issues**: Para bugs e melhorias
- **Discussions**: Para perguntas gerais
- **Email**: Para questões sensíveis

### Recursos Úteis

- [Documentação completa](docs/)
- [Exemplos de uso](examples/)
- [Guia de troubleshooting](docs/TROUBLESHOOTING.md)
- [FAQ](docs/FAQ.md)

### Mentoria

Novos contribuidores podem solicitar mentoria através de issues marcadas como `needs mentor`. Maintainers experientes ajudarão com:
- Configuração do ambiente
- Primeira contribuição
- Melhores práticas
- Code review

## 🎉 Reconhecimento

### Contributors

Todos os contribuidores são listados no README.md e reconhecidos em releases.

### Hall of Fame

Contribuidores excepcionais podem ser destacados como "Contributors of the Month".

### Swag

Contribuidores ativos podem receber merchandise do projeto (quando disponível).

---

**Obrigado por contribuir para o Cedro Seguros AI! 🚀**

Sua contribuição ajuda a melhorar o atendimento automatizado e a experiência dos clientes da Cedro Seguros.