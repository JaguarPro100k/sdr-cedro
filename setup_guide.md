# Guia de Configuração - Cedro Seguros AI

Este documento fornece instruções detalhadas para configurar o sistema de atendimento automatizado da Cedro Seguros.

## 📋 Índice

1. [Pré-requisitos](#pré-requisitos)
2. [Configuração do Banco de Dados](#configuração-do-banco-de-dados)
3. [Configuração do Redis](#configuração-do-redis)
4. [APIs Necessárias](#apis-necessárias)
5. [Configuração do n8n](#configuração-do-n8n)
6. [Importação dos Workflows](#importação-dos-workflows)
7. [Testes](#testes)
8. [Solução de Problemas](#solução-de-problemas)

## 🔧 Pré-requisitos

### Software Necessário
- **Docker & Docker Compose** (recomendado)
- **PostgreSQL 12+**
- **Redis 6+**
- **n8n** (versão mais recente)
- **Node.js 18+** (se executando localmente)

### Contas e APIs
- Conta OpenAI com créditos disponíveis
- Projeto Google Cloud com Vision API habilitado
- Conta Z-API para WhatsApp Business
- Google Sheets API (opcional)

## 🗄️ Configuração do Banco de Dados

### 1. Instalação do PostgreSQL

#### Via Docker
```bash
docker run --name cedro-postgres \
  -e POSTGRES_DB=cedro_ai \
  -e POSTGRES_USER=postgres \
  -e POSTGRES_PASSWORD=sua_senha_aqui \
  -p 5432:5432 \
  -d postgres:14
```

#### Via APT (Ubuntu/Debian)
```bash
sudo apt update
sudo apt install postgresql postgresql-contrib
sudo systemctl start postgresql
sudo systemctl enable postgresql
```

### 2. Criação do Banco e Tabelas

Conecte ao PostgreSQL e execute:

```sql
-- Criar database
CREATE DATABASE cedro_ai;

-- Conectar ao database
\c cedro_ai;

-- Criar tabela para memória conversacional
CREATE TABLE miasfer_sdr (
    id SERIAL PRIMARY KEY,
    session_id VARCHAR(255) NOT NULL,
    role VARCHAR(50) NOT NULL DEFAULT 'user',
    content TEXT NOT NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- Criar índices para performance
CREATE INDEX idx_miasfer_sdr_session_id ON miasfer_sdr(session_id);
CREATE INDEX idx_miasfer_sdr_created_at ON miasfer_sdr(created_at);

-- Criar tabela para logs de mensagens (opcional)
CREATE TABLE message_logs (
    id SERIAL PRIMARY KEY,
    phone_number VARCHAR(20) NOT NULL,
    message_type VARCHAR(50) NOT NULL,
    content TEXT,
    direction VARCHAR(10) NOT NULL, -- 'in' ou 'out'
    message_id VARCHAR(255),
    processed_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- Criar tabela para controle de sessões
CREATE TABLE user_sessions (
    id SERIAL PRIMARY KEY,
    phone_number VARCHAR(20) UNIQUE NOT NULL,
    session_id VARCHAR(255) NOT NULL,
    last_interaction TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    is_blocked BOOLEAN DEFAULT FALSE,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);
```

### 3. Configuração de Usuário

```sql
-- Criar usuário específico para a aplicação
CREATE USER cedro_ai_user WITH PASSWORD 'senha_segura_aqui';

-- Conceder permissões
GRANT ALL PRIVILEGES ON DATABASE cedro_ai TO cedro_ai_user;
GRANT ALL PRIVILEGES ON ALL TABLES IN SCHEMA public TO cedro_ai_user;
GRANT ALL PRIVILEGES ON ALL SEQUENCES IN SCHEMA public TO cedro_ai_user;
```

## 🔴 Configuração do Redis

### Via Docker
```bash
docker run --name cedro-redis \
  -p 6379:6379 \
  -d redis:7-alpine \
  redis-server --requirepass sua_senha_redis
```

### Via APT (Ubuntu/Debian)
```bash
sudo apt update
sudo apt install redis-server
sudo systemctl start redis-server
sudo systemctl enable redis-server

# Configurar senha no arquivo /etc/redis/redis.conf
sudo nano /etc/redis/redis.conf
# Descomente e configure: requirepass sua_senha_redis

sudo systemctl restart redis-server
```

### Teste da Conexão Redis
```bash
redis-cli -h localhost -p 6379 -a sua_senha_redis ping
# Deve retornar: PONG
```

## 🔑 APIs Necessárias

### 1. OpenAI API

1. Acesse [platform.openai.com](https://platform.openai.com)
2. Vá em **API Keys**
3. Clique em **Create new secret key**
4. Copie a chave para o arquivo `.env`

#### Configuração dos Assistants
O sistema usa dois assistants específicos:
- **Organiza Informações** (`asst_sXd5fFWw0blR4ijGVV7ZuwRc`)
- **Gera Array Mensagem** (`asst_md6qRefs0dCobtcj5Y4xcdYY`)

**Instruções para criar os assistants:**

```
Assistant 1 - Organiza Informações:
- Nome: Organiza Informações
- Modelo: gpt-4
- Instruções: "Organize e estruture informações de documentos de forma clara e concisa."

Assistant 2 - Gera Array Mensagem:
- Nome: Gera Array Mensagem  
- Modelo: gpt-4
- Instruções: "Converta mensagens em formato de array estruturado para processamento."
```

### 2. Google Cloud Vision API

1. Acesse [Google Cloud Console](https://console.cloud.google.com)
2. Crie um novo projeto ou selecione existente
3. Habilite a **Vision API**
4. Vá em **Credenciais** > **Criar Credenciais** > **Chave de API**
5. Copie a chave para o arquivo `.env`

### 3. Z-API (WhatsApp)

1. Acesse [z-api.io](https://z-api.io)
2. Crie uma conta e configure uma instância
3. Obtenha:
   - Instance ID
   - Token
   - Client Token
4. Configure o webhook para apontar para seu n8n

**URL do Webhook:**
```
https://seu-n8n-host.com/webhook/cedro
```

### 4. Google Sheets API (Opcional)

Para controle de bloqueios da IA:

1. Acesse [Google Cloud Console](https://console.cloud.google.com)
2. Habilite a **Google Sheets API**
3. Crie credenciais de conta de serviço
4. Baixe o arquivo JSON das credenciais
5. Configure no n8n

## ⚙️ Configuração do n8n

### 1. Instalação via Docker

```yaml
# docker-compose.yml
version: '3.8'
services:
  n8n:
    image: n8nio/n8n:latest
    container_name: cedro-n8n
    restart: always
    ports:
      - "5678:5678"
    environment:
      - N8N_BASIC_AUTH_ACTIVE=true
      - N8N_BASIC_AUTH_USER=admin
      - N8N_BASIC_AUTH_PASSWORD=sua_senha_admin
      - N8N_HOST=0.0.0.0
      - N8N_PORT=5678
      - N8N_PROTOCOL=http
      - WEBHOOK_URL=https://seu-dominio.com/
      - GENERIC_TIMEZONE=America/Sao_Paulo
    volumes:
      - n8n_data:/home/node/.n8n
    depends_on:
      - postgres
      - redis

volumes:
  n8n_data:
```

### 2. Configuração de Credenciais no n8n

Após iniciar o n8n, configure as seguintes credenciais:

#### OpenAI API
- **Nome**: `OpenAi JAGUAR`
- **API Key**: Sua chave OpenAI

#### PostgreSQL
- **Nome**: `Postgres JAGUAR`
- **Host**: Endereço do PostgreSQL
- **Database**: `cedro_ai`
- **User**: `cedro_ai_user`
- **Password**: Senha configurada

#### Redis
- **Nome**: `Redis - JAGUAR`
- **Host**: Endereço do Redis
- **Password**: Senha configurada

#### Google Sheets (Opcional)
- **Nome**: `Google sheets Jaguar`
- **Configurar OAuth2** ou **Service Account**

## 📥 Importação dos Workflows

### 1. Ordem de Importação

1. **Primeiro**: `workflows/mcp-tools.json`
2. **Segundo**: `workflows/sdr-cedro-main.json`

### 2. Processo de Importação

1. Acesse o n8n via browser
2. Clique em **Import from File**
3. Selecione o arquivo do workflow
4. Verifique se todas as credenciais estão associadas
5. Ative o workflow

### 3. Configuração do Webhook

No workflow principal, configure:
- **Path**: `cedro`
- **HTTP Method**: `POST`
- **Response Mode**: `Last Node`

## ✅ Testes

### 1. Teste de Conectividade

```bash
# Teste PostgreSQL
psql -h localhost -U cedro_ai_user -d cedro_ai -c "SELECT 1;"

# Teste Redis
redis-cli -h localhost -p 6379 -a sua_senha_redis ping

# Teste n8n
curl http://localhost:5678/webhook/cedro
```

### 2. Teste do Webhook

Use Postman ou curl para testar:

```bash
curl -X POST http://seu-n8n-host.com/webhook/cedro \
  -H "Content-Type: application/json" \
  -d '{
    "body": {
      "phone": "5511999999999",
      "text": {
        "message": "Olá, quero um seguro auto"
      },
      "isGroup": false,
      "fromMe": false,
      "fromApi": false,
      "senderName": "Teste",
      "messageId": "test123",
      "momment": "2024-01-01T10:00:00Z"
    }
  }'
```

### 3. Teste de Funcionalidades

1. **Processamento de Texto**: Envie mensagem simples
2. **Processamento de Imagem**: Envie imagem com documento
3. **Processamento de Áudio**: Envie áudio de voz
4. **Escalação**: Complete um fluxo de qualificação

## 🔧 Solução de Problemas

### Problemas Comuns

#### 1. Erro de Conexão com Banco
```
Erro: password authentication failed
```
**Solução**: Verifique credenciais e permissões do usuário PostgreSQL

#### 2. Erro de API OpenAI
```
Erro: Invalid API key
```
**Solução**: Verifique se a chave OpenAI está correta e tem créditos

#### 3. Webhook não responde
```
Erro: 404 Not Found
```
**Solução**: Verifique se o workflow está ativo e o path está correto

### Logs e Monitoramento

#### Logs do n8n
```bash
docker logs cedro-n8n -f
```

#### Logs do PostgreSQL
```bash
# Ubuntu/Debian
sudo tail -f /var/log/postgresql/postgresql-14-main.log
```

#### Monitoramento Redis
```bash
redis-cli -h localhost -p 6379 -a sua_senha_redis monitor
```

## 📞 Suporte

Para problemas não resolvidos:
1. Verifique os logs detalhadamente
2. Consulte a documentação das APIs utilizadas
3. Abra uma issue no repositório GitHub