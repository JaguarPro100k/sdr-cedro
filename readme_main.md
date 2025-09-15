# Cedro Seguros AI - Sistema de Atendimento Automatizado

[![n8n](https://img.shields.io/badge/n8n-Latest-red.svg)](https://n8n.io)
[![WhatsApp API](https://img.shields.io/badge/WhatsApp-Z--API-green.svg)](https://z-api.io/)
[![OpenAI](https://img.shields.io/badge/OpenAI-GPT--4-blue.svg)](https://openai.com)

Sistema inteligente de atendimento automatizado para Cedro Seguros, desenvolvido em n8n com integração WhatsApp, processamento de múltiplas mídias e escalação automática para consultores especializados.

## 🚀 Funcionalidades

### 🤖 Bot Conversacional (Ana - SDR)
- **Atendimento Natural**: Simula atendimento humano com personalidade acolhedora
- **Qualificação de Leads**: Coleta informações específicas por tipo de seguro
- **Escalação Inteligente**: Direciona leads para consultores especializados
- **Memória Conversacional**: Mantém contexto das conversações usando PostgreSQL

### 📱 Processamento Multimodal
- **Texto**: Processamento direto de mensagens
- **Áudio**: Transcrição automática via OpenAI Whisper
- **Imagens**: OCR e análise de documentos via Google Vision API
- **PDFs**: Extração de texto e classificação de documentos

### 🎯 Tipos de Seguro Suportados
- **Seguro Auto** (Novo e Renovação)
- **Seguro Residencial**
- **Seguro de Vida**
- **Seguro Empresarial**
- **Consórcio** (Veículo e Imóvel)

### 🔄 Sistema de Escalação MCP
- Ferramentas especializadas para cada tipo de produto
- Coleta automática de dados necessários
- Integração com sistema de notificações via WhatsApp

## 📋 Pré-requisitos

- **n8n** (versão mais recente)
- **PostgreSQL** (para memória conversacional)
- **Redis** (para gerenciamento de sessões)
- **Google Cloud Vision API** (para OCR)
- **OpenAI API** (para IA conversacional e transcrição)
- **Z-API** (para integração WhatsApp)

## 🛠️ Instalação

### 1. Clone o Repositório
```bash
git clone https://github.com/seu-usuario/cedro-seguros-ai.git
cd cedro-seguros-ai
```

### 2. Configure as Variáveis de Ambiente
```bash
cp .env.example .env
```

### 3. Configure o Banco de Dados
Consulte o arquivo `docs/SETUP.md` para instruções detalhadas.

### 4. Importe os Fluxos no n8n
1. Acesse sua instância do n8n
2. Vá em **Import Workflow**
3. Importe os arquivos na seguinte ordem:
   - `workflows/mcp-tools.json` (Sistema MCP)
   - `workflows/sdr-cedro-main.json` (Fluxo principal)

## 📁 Estrutura do Projeto

```
cedro-seguros-ai/
├── README.md
├── .env.example
├── .gitignore
├── LICENSE
├── docs/
│   ├── SETUP.md
│   ├── API_INTEGRATION.md
│   ├── CONVERSATION_FLOW.md
│   └── TROUBLESHOOTING.md
├── workflows/
│   ├── mcp-tools.json
│   └── sdr-cedro-main.json
├── scripts/
│   ├── setup-database.sql
│   └── backup-workflows.sh
└── examples/
    ├── webhook-payload.json
    └── conversation-examples.json
```

## 🔧 Configuração

### Variáveis de Ambiente Obrigatórias

Consulte o arquivo `.env.example` para todas as variáveis necessárias.

### APIs Necessárias

1. **OpenAI API**: Para conversação e transcrição de áudio
2. **Google Vision API**: Para OCR de imagens e documentos
3. **Z-API**: Para integração com WhatsApp
4. **Google Sheets API**: Para controle de bloqueios (opcional)

## 📖 Documentação

- [Guia de Configuração](docs/SETUP.md)
- [Integração de APIs](docs/API_INTEGRATION.md)
- [Fluxo de Conversação](docs/CONVERSATION_FLOW.md)
- [Resolução de Problemas](docs/TROUBLESHOOTING.md)

## 🤝 Como Contribuir

1. Faça um fork do projeto
2. Crie uma branch para sua feature (`git checkout -b feature/nova-feature`)
3. Commit suas mudanças (`git commit -am 'Adiciona nova feature'`)
4. Push para a branch (`git push origin feature/nova-feature`)
5. Abra um Pull Request

## 📄 Licença

Este projeto está licenciado sob a licença MIT - veja o arquivo [LICENSE](LICENSE) para detalhes.

## 📞 Suporte

Para suporte técnico, abra uma issue neste repositório ou entre em contato com a equipe de desenvolvimento.

## ⚠️ Aviso Legal

Este sistema processa dados pessoais. Certifique-se de estar em conformidade com a LGPD e outras regulamentações de proteção de dados aplicáveis.