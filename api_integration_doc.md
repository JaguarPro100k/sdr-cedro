# Integração de APIs - Cedro Seguros AI

Este documento detalha as integrações de APIs utilizadas no sistema de atendimento automatizado.

## 📋 Índice

1. [Z-API (WhatsApp)](#z-api-whatsapp)
2. [OpenAI API](#openai-api)
3. [Google Cloud Vision API](#google-cloud-vision-api)
4. [Google Sheets API](#google-sheets-api)
5. [MCP (Model Context Protocol)](#mcp-model-context-protocol)
6. [Webhooks e Callbacks](#webhooks-e-callbacks)

## 📱 Z-API (WhatsApp)

### Configuração Base

```javascript
// Configuração do Z-API
const ZAPI_CONFIG = {
  baseUrl: "https://api.z-api.io/instances",
  instanceId: "3DF4AD726A03E0DF82304AF752FBD4C9",
  token: "BC5D907513B81DF1DC0CC009",
  clientToken: "Fb8876b38fd53462db71ad9f6998b6727S"
};
```

### Endpoints Utilizados

#### 1. Envio de Mensagens de Texto
```http
POST /instances/{instanceId}/token/{token}/send-text
Content-Type: application/json
Client-Token: {clientToken}

{
  "phone": "5511999999999",
  "message": "Mensagem de texto"
}
```

#### 2. Recebimento de Webhooks
O sistema recebe webhooks no endpoint `/webhook/cedro` com o seguinte formato:

```json
{
  "body": {
    "phone": "5511999999999",
    "isGroup": false,
    "fromMe": false,
    "fromApi": false,
    "senderName": "Nome do Cliente",
    "messageId": "message_id_unique",
    "momment": "2024-01-01T10:00:00Z",
    "text": {
      "message": "Conteúdo da mensagem"
    },
    "image": {
      "imageUrl": "https://url-da-imagem.com/image.jpg",
      "mimeType": "image/jpeg"
    },
    "audio": {
      "audioUrl": "https://url-do-audio.com/audio.mp3",
      "mimeType": "audio/mpeg"
    },
    "document": {
      "documentUrl": "https://url-do-documento.com/doc.pdf",
      "mimeType": "application/pdf"
    }
  }
}
```

### Tratamento de Diferentes Tipos de Mídia

#### Filtros de Entrada
```javascript
// Determina o tipo de mensagem recebida
function detectMessageType(body) {
  if (body?.image?.mimeType) return "imagem";
  if (body?.audio?.mimeType) return "áudio";
  if (body?.document?.mimeType) return "documento";
  return "texto";
}
```

#### Regras de Processamento
- **Mensagens de Grupo**: Automaticamente rejeitadas
- **Mensagens da API**: Filtradas para evitar loops
- **Mensagens Próprias**: Utilizadas para atualizar histórico

## 🤖 OpenAI API

### Modelos Utilizados

#### 1. GPT-4 para Conversação
```javascript
{
  "model": "gpt-4o",
  "temperature": 0.7,
  "max_tokens": 1000,
  "top_p": 1.0
}
```

#### 2. Whisper para Transcrição de Áudio
```javascript
{
  "model": "whisper-1",
  "file": "audio_file",
  "response_format": "text"
}
```

#### 3. Assistants API

**Assistant 1 - Organiza Informações**
- **ID**: `asst_sXd5fFWw0blR4ijGVV7ZuwRc`
- **Função**: Organizar e estruturar informações de documentos
- **Uso**: Processamento de PDFs e documentos complexos

**Assistant 2 - Gera Array Mensagem**
- **ID**: `asst_md6qRefs0dCobtcj5Y4xcdYY`
- **Função**: Converter saídas em formato de array estruturado
- **Uso**: Formatação final das respostas para envio

### Integração com n8n

```javascript
// Exemplo de uso do Agent no n8n
{
  "systemPromptTemplate": `
    Você é Ana, membro do time comercial da Cedro Seguros.
    Sua missão é receber leads via WhatsApp, qualificar demandas 
    e direcionar para os consultores especialistas adequados.
    
    Comportamento:
    - Seja natural, calorosa e profissional
    - Use linguagem acolhedora e próxima
    - Use no máximo 200 caracteres por mensagem
    - Nunca se identifique como IA, bot ou assistente virtual
  `,
  "memory": "threadId",
  "tools": ["MCP Client Tools"]
}
```

## 👁️ Google Cloud Vision API

### OCR para Imagens

```http
POST https://vision.googleapis.com/v1/images:annotate?key={API_KEY}
Content-Type: application/json

{
  "requests": [
    {
      "image": {
        "content": "base64_encoded_image"
      },
      "features": [
        {
          "type": "TEXT_DETECTION"
        }
      ]
    }
  ]
}
```

### OCR para PDFs

```http
POST https://vision.googleapis.com/v1/files:annotate?key={API_KEY}
Content-Type: application/json

{
  "requests": [
    {
      "inputConfig": {
        "mimeType": "application/pdf",
        "content": "base64_encoded_pdf"
      },
      "features": [
        {
          "type": "DOCUMENT_TEXT_DETECTION"
        }
      ]
    }
  ]
}
```

### Classificação de Documentos

O sistema usa IA para classificar se uma imagem/PDF é um documento oficial:

```javascript
// Prompt para classificação
const classificationPrompt = `
Seu trabalho é verificar se a imagem é ou não é um documento.
Volte uma resposta simples e direta.
Caso seja um documento informe apenas: Sim
Se for uma imagem informe apenas: Não

Não mude o sim ou não colocando minúscula ou outro item.
`;
```

## 📊 Google Sheets API

### Controle de Bloqueios da IA

O sistema utiliza uma planilha Google para controlar quando a IA deve ou não responder automaticamente.

#### Estrutura da Planilha
| Nome | telefone | travar IA? | ultimo envio |
|------|----------|------------|--------------|
| João | 5511999999999 | Não | 15/09/2024, 10:30:00 |

#### Operações Realizadas

**1. Consulta de Status**
```javascript
// Verifica se o número deve ser bloqueado
GET /spreadsheets/{spreadsheetId}/values/{range}
Filter: telefone = "5511999999999"
```

**2. Atualização de Status**
```javascript
// Atualiza o status de bloqueio
PUT /spreadsheets/{spreadsheetId}/values/{range}
{
  "values": [
    ["João", "5511999999999", "Sim", "15/09/2024, 10:30:00"]
  ]
}
```

**3. Inserção de Novo Registro**
```javascript
// Adiciona novo usuário
POST /spreadsheets/{spreadsheetId}/values/{range}:append
{
  "values": [
    ["Nome", "5511999999999", "Não", "15/09/2024, 10:30:00"]
  ]
}
```

## 🔄 MCP (Model Context Protocol)

### Ferramentas de Escalação

O sistema MCP implementa 7 ferramentas específicas para escalação de leads:

#### 1. escala_auto_novo
```javascript
{
  "toolDescription": "Use this tool to escalate a lead looking for new vehicle insurance",
  "parameters": {
    "nome_lead": "nome completo do lead",
    "cpf": "cpf do lead",
    "modelo_veiculo": "modelo do veiculo",
    "ano_veiculo": "ano do veiculo",
    "tipo_garagem": "tipo garagem",
    "tipo_uso": "tipo de uso do veiculo para trabalho ou passeio",
    "telefone_lead": "telefone do lead"
  }
}
```

#### 2. escala_renovacao
```javascript
{
  "toolDescription": "Use this tool to escalate a lead looking to renew their vehicle insurance",
  "parameters": {
    "ja_e_cliente": "se o lead já é cliente da cedro ou não",
    "apolice_seguro": "numero da polisse de seguro",
    "resumo": "resumo do chat",
    "telefone_lead": "numero de telefone do lead"
  }
}
```

#### 3. escala_residencial
```javascript
{
  "toolDescription": "Use this tool to escalate a lead looking for home insurance",
  "parameters": {
    "nome_lead": "nome completo do lead",
    "cpf": "cpf do lead",
    "tipo_casa": "se é casa propria ou alugada",
    "casa_terrea_ou_sobrada": "se a casa é terrea ou sobrado",
    "local": "localização da residencia/endereço",
    "telefone_lead": "telefone do lead"
  }
}
```

#### 4. escala_vida
```javascript
{
  "toolDescription": "Use this tool to escalate a lead looking for life insurance",
  "parameters": {
    "tipo_seguro": "se é individual ou de familia",
    "resumo": "resumo do chat com as perguntas colhidas",
    "telefone_lead": "telefone do lead"
  }
}
```

#### 5. escala_empresarial
```javascript
{
  "toolDescription": "Use this tool to escalate a lead seeking business insurance",
  "parameters": {
    "cnpj": "cnpj do lead",
    "tipo_imovel": "tipo de imovel",
    "endereco": "endereço do lead",
    "atividade": "atividade da empresa",
    "telefone_lead": "telefone do lead"
  }
}
```

#### 6. escala_consorcio
```javascript
{
  "toolDescription": "Use this tool to scale the service of a lead looking for a consortium",
  "parameters": {
    "tipo_consorcio": "tipo de consorcio se é veiculo ou para casa",
    "nome": "nome lead",
    "cpf": "cpf lead",
    "resumo": "resumo chat",
    "telefone_lead": "telefone do lead"
  }
}
```

#### 7. escalar_imediato
```javascript
{
  "toolDescription": "use this tool to escalate the lead immediately",
  "parameters": {
    "resumo_chat": "resumo do chat",
    "telefone_lead": "telefone do lead"
  }
}
```

### Endpoint MCP
```
URL: https://n8n-n8n-start.gqb6ms.easypanel.host/mcp/mcpsedro
Método: POST
Tipo: MCP Client Tool
```

## 🔗 Webhooks e Callbacks

### Fluxo de Processamento

1. **Recebimento**: Webhook Z-API → n8n
2. **Validação**: Filtros de grupo, API, etc.
3. **Processamento**: Baseado no tipo de mídia
4. **Armazenamento**: Redis + PostgreSQL
5. **IA**: Processamento conversacional
6. **Resposta**: Envio via Z-API
7. **Log**: Registro em banco de dados

### Tratamento de Erros

#### Retry Logic
```javascript
// Configuração de retry para APIs externas
{
  "maxRetries": 3,
  "retryDelay": 2000,
  "backoffMultiplier": 2
}
```

#### Error Handling
```javascript
// Tratamento específico por tipo de erro
switch (error.status) {
  case 401:
    // Erro de autenticação - verificar tokens
    break;
  case 429:
    // Rate limit - aguardar e tentar novamente
    break;
  case 500:
    // Erro do servidor - log e notificar
    break;
}
```

### Monitoramento e Logs

#### Métricas Importantes
- Taxa de sucesso de webhooks
- Tempo de resposta das APIs
- Volume de mensagens processadas
- Erros por tipo de integração

#### Logs Estruturados
```json
{
  "timestamp": "2024-01-01T10:00:00Z",
  "level": "info",
  "component": "zapi_integration",
  "action": "send_message",
  "phone": "5511999999999",
  "message_id": "msg_123",
  "duration_ms": 150,
  "success": true
}
```

## 🔐 Segurança

### Autenticação
- **Z-API**: Client-Token nos headers
- **OpenAI**: Bearer token
- **Google APIs**: API Key ou Service Account
- **n8n**: Basic Auth ou JWT

### Validação de Dados
- Sanitização de inputs
- Validação de formatos (CPF, telefone, etc.)
- Limite de tamanho para uploads
- Verificação de tipos MIME

### Rate Limiting
- **OpenAI**: Respeitar limites da API
- **Google Vision**: Quotas por minuto
- **Z-API**: Limites de mensagens por dia
- **Webhooks**: Throttling interno

## 📞 Suporte e Troubleshooting

### Problemas Comuns

#### 1. Webhook não recebido
- Verificar URL do webhook
- Confirmar conectividade de rede
- Validar configuração no Z-API

#### 2. Erro de API
- Verificar limites de quota
- Confirmar validade dos tokens
- Checar formato das requisições

#### 3. Processamento lento
- Verificar carga do sistema
- Otimizar queries de banco
- Considerar cache Redis