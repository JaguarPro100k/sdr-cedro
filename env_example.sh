# ===========================================
# CEDRO SEGUROS AI - VARIÁVEIS DE AMBIENTE
# ===========================================

# OpenAI Configuration
OPENAI_API_KEY=sk-your-openai-api-key-here
OPENAI_MODEL=gpt-4o
OPENAI_ASSISTANT_ID_ORGANIZER=asst_sXd5fFWw0blR4ijGVV7ZuwRc
OPENAI_ASSISTANT_ID_MESSAGE_ARRAY=asst_md6qRefs0dCobtcj5Y4xcdYY

# Google Cloud Vision API
GOOGLE_VISION_API_KEY=AIzaSyCHmaWFn_WCMyN-JI7c4_9gWWA5oZrZB2w

# Z-API WhatsApp Integration
ZAPI_BASE_URL=https://api.z-api.io/instances
ZAPI_INSTANCE_ID=3DF4AD726A03E0DF82304AF752FBD4C9
ZAPI_TOKEN=BC5D907513B81DF1DC0CC009
ZAPI_CLIENT_TOKEN=Fb8876b38fd53462db71ad9f6998b6727S
ZAPI_ESCALATION_PHONE=553784055870

# PostgreSQL Database
POSTGRES_HOST=localhost
POSTGRES_PORT=5432
POSTGRES_DB=cedro_ai
POSTGRES_USER=postgres
POSTGRES_PASSWORD=your_postgres_password
POSTGRES_TABLE_MEMORY=miasfer_sdr

# Redis Configuration
REDIS_HOST=localhost
REDIS_PORT=6379
REDIS_PASSWORD=your_redis_password
REDIS_DB=0

# Google Sheets Integration (Optional - for AI blocking control)
GOOGLE_SHEETS_DOCUMENT_ID=1jR3gr13bMVuhJWJeO-MVhi7eNIGkZijhurw7UgLGVo8
GOOGLE_SHEETS_RANGE=Sheet1

# MCP Server Configuration
MCP_SERVER_PATH=mcpsedro
MCP_SERVER_URL=https://n8n-n8n-start.gqb6ms.easypanel.host/mcp/mcpsedro

# n8n Configuration
N8N_HOST=localhost
N8N_PORT=5678
N8N_WEBHOOK_BASE_URL=http://localhost:5678/webhook

# Application Settings
APP_TIMEZONE=America/Sao_Paulo
APP_LANGUAGE=pt-BR
APP_DEBUG=false

# Session Management
SESSION_TIMEOUT=1800  # 30 minutes in seconds
MESSAGE_BATCH_TIMEOUT=25  # seconds to wait before processing messages
MESSAGE_WAIT_TIMEOUT=70   # seconds to wait for additional messages

# File Processing
MAX_FILE_SIZE=10485760  # 10MB in bytes
SUPPORTED_IMAGE_FORMATS=jpg,jpeg,png,webp
SUPPORTED_AUDIO_FORMATS=mp3,wav,ogg,m4a
SUPPORTED_DOCUMENT_FORMATS=pdf,doc,docx

# Rate Limiting
RATE_LIMIT_REQUESTS_PER_MINUTE=60
RATE_LIMIT_MESSAGES_PER_HOUR=200

# Logging
LOG_LEVEL=info
LOG_FILE_PATH=./logs/app.log
LOG_MAX_FILES=7

# Security
WEBHOOK_SECRET=your_webhook_secret_here
API_KEY_HEADER=X-API-Key
ALLOWED_ORIGINS=http://localhost:3000,https://yourdomain.com

# Backup Settings
BACKUP_ENABLED=true
BACKUP_FREQUENCY=daily
BACKUP_RETENTION_DAYS=30