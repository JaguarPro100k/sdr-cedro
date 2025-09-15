# Troubleshooting - Cedro Seguros AI

Este documento contém soluções para problemas comuns no sistema de atendimento automatizado.

## 📋 Índice

1. [Problemas de Conectividade](#problemas-de-conectividade)
2. [Erros de API](#erros-de-api)
3. [Problemas do Webhook](#problemas-do-webhook)
4. [Processamento de Mensagens](#processamento-de-mensagens)
5. [Banco de Dados](#banco-de-dados)
6. [Sistema de Escalação](#sistema-de-escalação)
7. [Performance](#performance)
8. [Logs e Monitoramento](#logs-e-monitoramento)

## 🔌 Problemas de Conectividade

### Erro: Connection Refused

**Sintomas:**
```
Error: Connection refused to PostgreSQL/Redis
```

**Possíveis Causas:**
1. Serviço não está rodando
2. Firewall bloqueando conexão
3. Configuração incorreta de host/porta

**Soluções:**

#### PostgreSQL
```bash
# Verificar se está rodando
sudo systemctl status postgresql

# Iniciar se necessário
sudo systemctl start postgresql

# Verificar conectividade
pg_isready -h localhost -p 5432
```

#### Redis
```bash
# Verificar se está rodando
sudo systemctl status redis

# Iniciar se necessário
sudo systemctl start redis

# Testar conexão
redis-cli -h localhost -p 6379 ping
```

#### Docker
```bash
# Verificar containers
docker ps

# Logs dos containers
docker logs cedro-postgres
docker logs cedro-redis
docker logs cedro-n8n
```

### Erro: Network Timeout

**Sintomas:**
```
Error: Request timeout after 30000ms
```

**Soluções:**
1. Verificar conectividade de rede
2. Aumentar timeout nas configurações
3. Verificar se não há proxy interferindo

```javascript
// Configuração de timeout no n8n
{
  "timeout": 60000,  // 60 segundos
  "retry": 3
}
```

## 🔑 Erros de API

### OpenAI API

#### Erro: Invalid API Key
```json
{
  "error": {
    "message": "Invalid API key provided",
    "type": "invalid_request_error"
  }
}
```

**Soluções:**
1. Verificar se a API key está correta no `.env`
2. Confirmar se a key não expirou
3. Verificar se há créditos disponíveis na conta

```bash
# Testar API key
curl https://api.openai.com/v1/models \
  -H "Authorization: Bearer $OPENAI_API_KEY"
```

#### Erro: Rate Limit Exceeded
```json
{
  "error": {
    "message": "Rate limit reached",
    "type": "rate_limit_error"
  }
}
```

**Soluções:**
1. Implementar retry com backoff exponencial
2. Reduzir frequência de chamadas
3. Considerar upgrade do plano OpenAI

```javascript
// Retry com backoff
const delay = (ms) => new Promise(resolve => setTimeout(resolve, ms));

async function callOpenAI(payload, retries = 3) {
  for (let i = 0; i < retries; i++) {
    try {
      return await openai.create(payload);
    } catch (error) {
      if (error.status === 429 && i < retries - 1) {
        await delay(Math.pow(2, i) * 1000); // 1s, 2s, 4s
        continue;
      }
      throw error;
    }
  }
}
```

#### Erro: Model Not Found
```json
{
  "error": {
    "message": "The model `gpt-4` does not exist",
    "type": "invalid_request_error"
  }
}
```

**Soluções:**
1. Verificar se o modelo está disponível na sua conta
2. Usar modelo alternativo (gpt-3.5-turbo)
3. Confirmar spelling do nome do modelo

### Google Vision API

#### Erro: API Key Invalid
```json
{
  "error": {
    "code": 400,
    "message": "API key not valid"
  }
}
```

**Soluções:**
1. Verificar se a Vision API está habilitada no projeto
2. Confirmar se a API key tem permissões corretas
3. Verificar se não há restrições de IP

#### Erro: Quota Exceeded
```json
{
  "error": {
    "code": 429,
    "message": "Quota exceeded"
  }
}
```

**Soluções:**
1. Verificar quotas no Google Cloud Console
2. Implementar cache para reduzir chamadas
3. Solicitar aumento de quota

### Z-API (WhatsApp)

#### Erro: Instance Disconnected
```json
{
  "error": "Instance disconnected"
}
```

**Soluções:**
1. Verificar QR Code no painel Z-API
2. Reconectar WhatsApp
3. Verificar se a instância não expirou

#### Erro: Message Not Sent
```json
{
  "error": "Failed to send message"
}
```

**Soluções:**
1. Verificar se o número está correto
2. Confirmar se o WhatsApp do destinatário está ativo
3. Verificar se não há bloqueio do número

## 🔗 Problemas do Webhook

### Webhook Não Recebido

**Diagnóstico:**
```bash
# Verificar se o n8n está escutando
curl -X POST http://localhost:5678/webhook/cedro \
  -H "Content-Type: application/json" \
  -d '{"test": "message"}'
```

**Possíveis Causas:**
1. Workflow não está ativo
2. URL do webhook incorreta
3. Firewall bloqueando
4. SSL/TLS mal configurado

**Soluções:**
1. Ativar workflow no n8n
2. Verificar URL no Z-API
3. Configurar proxy reverso se necessário

```nginx
# Configuração Nginx para n8n
server {
    listen 80;
    server_name seu-dominio.com;
    
    location /webhook/ {
        proxy_pass http://localhost:5678/webhook/;
        proxy_set_header Host $host;
        proxy_set_header X-Real-IP $remote_addr;
    }
}
```

### Webhook Recebido mas Não Processado

**Verificações:**
1. Conferir logs do n8n
2. Verificar estrutura do payload
3. Confirmar se todos os nós estão funcionando

```javascript
// Payload esperado
{
  "body": {
    "phone": "5511999999999",
    "isGroup": false,
    "fromMe": false,
    "fromApi": false,
    "text": {
      "message": "Teste"
    }
  }
}
```

## 💬 Processamento de Mensagens

### IA Não Responde

**Checklist de Diagnóstico:**
1. ✅ Workflow está ativo?
2. ✅ Mensagem não é de grupo?
3. ✅ Usuário não está bloqueado?
4. ✅ Memória PostgreSQL funcionando?
5. ✅ API OpenAI respondendo?

**Debug Step-by-Step:**
```bash
# 1. Verificar se webhook chegou
docker logs cedro-n8n | grep "webhook"

# 2. Verificar processamento
docker logs cedro-n8n | grep "AI Agent"

# 3. Verificar envio de resposta
docker logs cedro-n8n | grep "send-text"
```

### Resposta Duplicada

**Causa Comum:**
Sistema processando a mesma mensagem múltiplas vezes

**Solução:**
Verificar lógica de deduplicação no Redis:

```javascript
// Verificar se já processou essa mensagem
const messageKey = `processed:${messageId}`;
const alreadyProcessed = await redis.get(messageKey);

if (alreadyProcessed) {
  return; // Não processar novamente
}

// Marcar como processado
await redis.setex(messageKey, 3600, 'true'); // 1 hora
```

### Perda de Contexto

**Sintomas:**
IA não lembra de conversas anteriores

**Verificações:**
1. Conexão com PostgreSQL
2. Session ID correto
3. Tabela de memória configurada

```sql
-- Verificar dados de memória
SELECT * FROM miasfer_sdr 
WHERE session_id = '5511999999999' 
ORDER BY created_at DESC 
LIMIT 10;
```

## 🗄️ Banco de Dados

### PostgreSQL Connection Error

**Erro Comum:**
```
FATAL: password authentication failed for user "cedro_ai_user"
```

**Soluções:**
1. Verificar credenciais no `.env`
2. Confirmar permissões do usuário
3. Verificar configuração pg_hba.conf

```bash
# Resetar senha do usuário
sudo -u postgres psql
\c cedro_ai
ALTER USER cedro_ai_user PASSWORD 'nova_senha';
```

### Tabela Não Existe

**Erro:**
```
relation "miasfer_sdr" does not exist
```

**Solução:**
Executar script de criação de tabelas:

```sql
CREATE TABLE IF NOT EXISTS miasfer_sdr (
    id SERIAL PRIMARY KEY,
    session_id VARCHAR(255) NOT NULL,
    role VARCHAR(50) NOT NULL DEFAULT 'user',
    content TEXT NOT NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);
```

### Performance Lenta

**Otimizações:**
1. Criar índices necessários
2. Limpar dados antigos
3. Analisar queries lentas

```sql
-- Criar índices
CREATE INDEX IF NOT EXISTS idx_miasfer_sdr_session_id ON miasfer_sdr(session_id);
CREATE INDEX IF NOT EXISTS idx_miasfer_sdr_created_at ON miasfer_sdr(created_at);

-- Limpar dados antigos (> 30 dias)
DELETE FROM miasfer_sdr 
WHERE created_at < NOW() - INTERVAL '30 days';

-- Analisar performance
EXPLAIN ANALYZE SELECT * FROM miasfer_sdr 
WHERE session_id = '5511999999999' 
ORDER BY created_at DESC 
LIMIT 20;
```

## 🚀 Sistema de Escalação

### MCP Tools Não Funcionam

**Verificações:**
1. Endpoint MCP acessível
2. Credenciais corretas
3. Payload formatado corretamente

```bash
# Testar endpoint MCP
curl -X POST https://n8n-n8n-start.gqb6ms.easypanel.host/mcp/mcpsedro \
  -H "Content-Type: application/json" \
  -d '{
    "tool": "escalar_imediato",
    "parameters": {
      "resumo_chat": "Cliente quer seguro auto",
      "telefone_lead": "5511999999999"
    }
  }'
```

### Escalação Não Envia WhatsApp

**Debug:**
1. Verificar configuração Z-API
2. Confirmar tokens válidos
3. Testar envio manual

```bash
# Teste de envio direto
curl -X POST https://api.z-api.io/instances/SEU_INSTANCE/token/SEU_TOKEN/send-text \
  -H "Client-Token: SEU_CLIENT_TOKEN" \
  -H "Content-Type: application/json" \
  -d '{
    "phone": "553784055870",
    "message": "Teste de escalação"
  }'
```

### Dados Incompletos na Escalação

**Problema:**
Escalação acontece sem todos os dados necessários

**Solução:**
Verificar lógica de validação:

```javascript
// Validação antes da escalação
function validateAutoData(data) {
  const required = ['nome_lead', 'cpf', 'modelo_veiculo', 'telefone_lead'];
  
  for (const field of required) {
    if (!data[field] || data[field].trim() === '') {
      throw new Error(`Campo obrigatório não preenchido: ${field}`);
    }
  }
  
  return true;
}
```

## ⚡ Performance

### Sistema Lento

**Diagnóstico:**
1. Monitorar uso de CPU/RAM
2. Verificar tempo de resposta das APIs
3. Analisar gargalos no workflow

```bash
# Monitorar recursos
htop
iotop

# Verificar logs de performance
docker logs cedro-n8n | grep -i "slow\|timeout\|error"
```

**Otimizações:**
1. Implementar cache Redis para OCR
2. Otimizar queries PostgreSQL
3. Configurar timeouts adequados
4. Usar connection pooling

### Alto Uso de Memória

**Soluções:**
1. Limitar tamanho de arquivos processados
2. Implementar limpeza automática de cache
3. Configurar limits no Docker

```yaml
# docker-compose.yml
services:
  n8n:
    deploy:
      resources:
        limits:
          memory: 2G
        reservations:
          memory: 1G
```

## 📊 Logs e Monitoramento

### Configuração de Logs

**n8n Logs:**
```bash
# Logs detalhados
docker logs cedro-n8n --tail 100 -f

# Filtrar por tipo
docker logs cedro-n8n 2>&1 | grep "ERROR"
docker logs cedro-n8n 2>&1 | grep "webhook"
```

**PostgreSQL Logs:**
```bash
# Ubuntu/Debian
sudo tail -f /var/log/postgresql/postgresql-14-main.log

# Via Docker
docker logs cedro-postgres -f
```

**Redis Logs:**
```bash
# Monitor comandos
redis-cli -h localhost -p 6379 monitor

# Logs do container
docker logs cedro-redis -f
```

### Scripts de Monitoramento

#### Health Check Completo
```bash
#!/bin/bash
# health-check.sh

echo "=== Cedro AI Health Check ==="

# PostgreSQL
if pg_isready -h localhost -p 5432 >/dev/null 2>&1; then
    echo "✅ PostgreSQL: OK"
else
    echo "❌ PostgreSQL: FAIL"
fi

# Redis
if redis-cli -h localhost -p 6379 ping >/dev/null 2>&1; then
    echo "✅ Redis: OK"
else
    echo "❌ Redis: FAIL"
fi

# n8n
if curl -s http://localhost:5678/healthz >/dev/null 2>&1; then
    echo "✅ n8n: OK"
else
    echo "❌ n8n: FAIL"
fi

# OpenAI API
if curl -s -H "Authorization: Bearer $OPENAI_API_KEY" \
   https://api.openai.com/v1/models >/dev/null 2>&1; then
    echo "✅ OpenAI API: OK"
else
    echo "❌ OpenAI API: FAIL"
fi

echo "=== Health Check Complete ==="
```

#### Monitor de Performance
```bash
#!/bin/bash
# performance-monitor.sh

while true; do
    echo "$(date): Checking performance..."
    
    # CPU e Memória
    echo "CPU: $(top -bn1 | grep "Cpu(s)" | awk '{print $2}' | cut -d'%' -f1)"
    echo "RAM: $(free | grep Mem | awk '{printf "%.2f%%", $3/$2 * 100.0}')"
    
    # Conexões PostgreSQL
    PG_CONNECTIONS=$(sudo -u postgres psql -t -c "SELECT count(*) FROM pg_stat_activity;")
    echo "PG Connections: $PG_CONNECTIONS"
    
    # Redis memory usage
    REDIS_MEM=$(redis-cli info memory | grep used_memory_human | cut -d: -f2)
    echo "Redis Memory: $REDIS_MEM"
    
    echo "---"
    sleep 60
done
```

### Alertas Automáticos

#### Script de Alerta
```bash
#!/bin/bash
# alert-system.sh

WEBHOOK_URL="https://hooks.slack.com/seu-webhook"

send_alert() {
    local message="$1"
    curl -X POST -H 'Content-type: application/json' \
        --data "{\"text\":\"🚨 Cedro AI Alert: $message\"}" \
        $WEBHOOK_URL
}

# Verificar se n8n está respondendo
if ! curl -s http://localhost:5678/healthz >/dev/null; then
    send_alert "n8n não está respondendo!"
fi

# Verificar espaço em disco
DISK_USAGE=$(df / | awk 'NR==2 {print $5}' | cut -d% -f1)
if [ $DISK_USAGE -gt 90 ]; then
    send_alert "Espaço em disco baixo: ${DISK_USAGE}%"
fi
```

## 🆘 Contatos de Emergência

### Escalação de Problemas

1. **Problemas de Infraestrutura**: Equipe DevOps
2. **Problemas de API**: Verificar status das APIs externas
3. **Problemas de Negócio**: Equipe de Produto
4. **Problemas Críticos**: Ativar plano de contingência

### Plano de Contingência

#### Se o Sistema Falhar Completamente:
1. Ativar atendimento manual temporário
2. Configurar auto-resposta informando sobre manutenção
3. Registrar leads manualmente
4. Comunicar estimativa de retorno

#### Se APIs Externas Falharem:
1. **OpenAI**: Usar respostas pré-definidas
2. **Z-API**: Migrar para backup de WhatsApp
3. **Google Vision**: Desabilitar processamento de imagens temporariamente

### Documentos Relacionados

- [Status das APIs](https://status.openai.com)
- [Google Cloud Status](https://status.cloud.google.com)
- [Z-API Status](https://z-api.io/status)

---

**Última Atualização:** Este documento deve ser atualizado sempre que novos problemas forem identificados e solucionados.