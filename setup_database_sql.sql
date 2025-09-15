-- =====================================================
-- SCRIPT DE CONFIGURAÇÃO DO BANCO DE DADOS
-- CEDRO SEGUROS AI - Sistema de Atendimento Automatizado
-- =====================================================

-- Conectar como superusuário postgres antes de executar este script
-- psql -U postgres -h localhost

-- =====================================================
-- 1. CRIAÇÃO DO BANCO DE DADOS
-- =====================================================

-- Criar database principal
DROP DATABASE IF EXISTS cedro_ai;
CREATE DATABASE cedro_ai 
    WITH 
    ENCODING = 'UTF8'
    LC_COLLATE = 'pt_BR.UTF-8'
    LC_CTYPE = 'pt_BR.UTF-8'
    TEMPLATE = template0;

-- =====================================================
-- 2. CRIAÇÃO DO USUÁRIO DA APLICAÇÃO
-- =====================================================

-- Remover usuário se existir
DROP USER IF EXISTS cedro_ai_user;

-- Criar usuário específico para a aplicação
CREATE USER cedro_ai_user WITH 
    PASSWORD 'CedroAI2024!@#'
    CREATEDB FALSE
    CREATEROLE FALSE
    INHERIT TRUE
    LOGIN TRUE
    REPLICATION FALSE
    CONNECTION LIMIT -1;

-- Comentário sobre o usuário
COMMENT ON ROLE cedro_ai_user IS 'Usuário para aplicação Cedro Seguros AI';

-- =====================================================
-- 3. CONECTAR AO BANCO CRIADO
-- =====================================================

\c cedro_ai;

-- =====================================================
-- 4. CRIAÇÃO DAS TABELAS PRINCIPAIS
-- =====================================================

-- Tabela para memória conversacional (n8n + LangChain)
CREATE TABLE IF NOT EXISTS miasfer_sdr (
    id SERIAL PRIMARY KEY,
    session_id VARCHAR(255) NOT NULL,
    role VARCHAR(50) NOT NULL DEFAULT 'user',
    content TEXT NOT NULL,
    additional_kwargs JSONB DEFAULT '{}',
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

-- Comentário da tabela
COMMENT ON TABLE miasfer_sdr IS 'Tabela para armazenar memória conversacional do sistema de IA';
COMMENT ON COLUMN miasfer_sdr.session_id IS 'ID da sessão (normalmente o número de telefone)';
COMMENT ON COLUMN miasfer_sdr.role IS 'Papel da mensagem: user, assistant, system';
COMMENT ON COLUMN miasfer_sdr.content IS 'Conteúdo da mensagem';
COMMENT ON COLUMN miasfer_sdr.additional_kwargs IS 'Metadados adicionais em formato JSON';

-- =====================================================
-- 5. TABELAS DE LOG E AUDITORIA
-- =====================================================

-- Tabela para logs de mensagens WhatsApp
CREATE TABLE IF NOT EXISTS message_logs (
    id SERIAL PRIMARY KEY,
    phone_number VARCHAR(20) NOT NULL,
    message_id VARCHAR(255),
    message_type VARCHAR(50) NOT NULL,
    direction VARCHAR(10) NOT NULL CHECK (direction IN ('in', 'out')),
    content TEXT,
    media_url VARCHAR(500),
    media_type VARCHAR(100),
    sender_name VARCHAR(255),
    is_group BOOLEAN DEFAULT FALSE,
    from_api BOOLEAN DEFAULT FALSE,
    processed_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    raw_payload JSONB
);

-- Comentário da tabela
COMMENT ON TABLE message_logs IS 'Log completo de todas as mensagens processadas';
COMMENT ON COLUMN message_logs.direction IS 'Direção da mensagem: in (recebida) ou out (enviada)';
COMMENT ON COLUMN message_logs.raw_payload IS 'Payload completo recebido do webhook';

-- Tabela para controle de sessões de usuários
CREATE TABLE IF NOT EXISTS user_sessions (
    id SERIAL PRIMARY KEY,
    phone_number VARCHAR(20) UNIQUE NOT NULL,
    session_id VARCHAR(255) NOT NULL,
    user_name VARCHAR(255),
    last_interaction TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    is_blocked BOOLEAN DEFAULT FALSE,
    block_reason VARCHAR(255),
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

-- Comentário da tabela
COMMENT ON TABLE user_sessions IS 'Controle de sessões ativas de usuários';
COMMENT ON COLUMN user_sessions.is_blocked IS 'Se TRUE, a IA não deve responder automaticamente';

-- =====================================================
-- 6. TABELAS DE ESCALAÇÃO E LEADS
-- =====================================================

-- Tabela para registrar escalações realizadas
CREATE TABLE IF NOT EXISTS lead_escalations (
    id SERIAL PRIMARY KEY,
    phone_number VARCHAR(20) NOT NULL,
    lead_type VARCHAR(50) NOT NULL,
    escalation_tool VARCHAR(100) NOT NULL,
    lead_data JSONB NOT NULL,
    escalated_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    consultant_notified BOOLEAN DEFAULT FALSE,
    consultant_response_at TIMESTAMP WITH TIME ZONE,
    status VARCHAR(50) DEFAULT 'pending',
    notes TEXT
);

-- Comentário da tabela
COMMENT ON TABLE lead_escalations IS 'Registro de todas as escalações de leads realizadas';
COMMENT ON COLUMN lead_escalations.lead_type IS 'Tipo do lead: auto_novo, renovacao, residencial, vida, empresarial, consorcio';
COMMENT ON COLUMN lead_escalations.escalation_tool IS 'Ferramenta MCP utilizada para escalação';
COMMENT ON COLUMN lead_escalations.status IS 'Status: pending, contacted, converted, lost';

-- Tabela para métricas de conversação
CREATE TABLE IF NOT EXISTS conversation_metrics (
    id SERIAL PRIMARY KEY,
    phone_number VARCHAR(20) NOT NULL,
    session_start TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    session_end TIMESTAMP WITH TIME ZONE,
    message_count INTEGER DEFAULT 0,
    lead_identified BOOLEAN DEFAULT FALSE,
    lead_type VARCHAR(50),
    escalated BOOLEAN DEFAULT FALSE,
    escalation_time TIMESTAMP WITH TIME ZONE,
    conversation_duration INTEGER, -- em segundos
    user_satisfaction INTEGER CHECK (user_satisfaction BETWEEN 1 AND 5)
);

-- Comentário da tabela
COMMENT ON TABLE conversation_metrics IS 'Métricas de performance das conversações';
COMMENT ON COLUMN conversation_metrics.conversation_duration IS 'Duração da conversa em segundos';
COMMENT ON COLUMN conversation_metrics.user_satisfaction IS 'Nota de satisfação de 1 a 5';

-- =====================================================
-- 7. TABELAS DE CONFIGURAÇÃO
-- =====================================================

-- Tabela para configurações do sistema
CREATE TABLE IF NOT EXISTS system_config (
    id SERIAL PRIMARY KEY,
    config_key VARCHAR(100) UNIQUE NOT NULL,
    config_value TEXT NOT NULL,
    config_type VARCHAR(50) DEFAULT 'string',
    description TEXT,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

-- Comentário da tabela
COMMENT ON TABLE system_config IS 'Configurações dinâmicas do sistema';

-- Inserir configurações padrão
INSERT INTO system_config (config_key, config_value, config_type, description) VALUES
('max_session_timeout', '1800', 'integer', 'Timeout de sessão em segundos (30 min)'),
('message_batch_timeout', '25', 'integer', 'Tempo para aguardar mensagens em lote (segundos)'),
('max_file_size', '10485760', 'integer', 'Tamanho máximo de arquivo em bytes (10MB)'),
('ai_response_enabled', 'true', 'boolean', 'Se a IA deve responder automaticamente'),
('escalation_phone', '553784055870', 'string', 'Número para escalações'),
('system_maintenance', 'false', 'boolean', 'Modo manutenção ativo'),
('rate_limit_per_hour', '200', 'integer', 'Limite de mensagens por usuário por hora');

-- =====================================================
-- 8. CRIAÇÃO DOS ÍNDICES
-- =====================================================

-- Índices para performance da tabela miasfer_sdr
CREATE INDEX IF NOT EXISTS idx_miasfer_sdr_session_id ON miasfer_sdr(session_id);
CREATE INDEX IF NOT EXISTS idx_miasfer_sdr_created_at ON miasfer_sdr(created_at);
CREATE INDEX IF NOT EXISTS idx_miasfer_sdr_role ON miasfer_sdr(role);
CREATE INDEX IF NOT EXISTS idx_miasfer_sdr_session_created ON miasfer_sdr(session_id, created_at DESC);

-- Índices para message_logs
CREATE INDEX IF NOT EXISTS idx_message_logs_phone ON message_logs(phone_number);
CREATE INDEX IF NOT EXISTS idx_message_logs_processed_at ON message_logs(processed_at);
CREATE INDEX IF NOT EXISTS idx_message_logs_direction ON message_logs(direction);
CREATE INDEX IF NOT EXISTS idx_message_logs_message_id ON message_logs(message_id);
CREATE INDEX IF NOT EXISTS idx_message_logs_phone_processed ON message_logs(phone_number, processed_at DESC);

-- Índices para user_sessions
CREATE UNIQUE INDEX IF NOT EXISTS idx_user_sessions_phone ON user_sessions(phone_number);
CREATE INDEX IF NOT EXISTS idx_user_sessions_last_interaction ON user_sessions(last_interaction);
CREATE INDEX IF NOT EXISTS idx_user_sessions_blocked ON user_sessions(is_blocked);

-- Índices para lead_escalations
CREATE INDEX IF NOT EXISTS idx_lead_escalations_phone ON lead_escalations(phone_number);
CREATE INDEX IF NOT EXISTS idx_lead_escalations_type ON lead_escalations(lead_type);
CREATE INDEX IF NOT EXISTS idx_lead_escalations_escalated_at ON lead_escalations(escalated_at);
CREATE INDEX IF NOT EXISTS idx_lead_escalations_status ON lead_escalations(status);

-- Índices para conversation_metrics
CREATE INDEX IF NOT EXISTS idx_conversation_metrics_phone ON conversation_metrics(phone_number);
CREATE INDEX IF NOT EXISTS idx_conversation_metrics_session_start ON conversation_metrics(session_start);
CREATE INDEX IF NOT EXISTS idx_conversation_metrics_escalated ON conversation_metrics(escalated);

-- Índices para system_config
CREATE UNIQUE INDEX IF NOT EXISTS idx_system_config_key ON system_config(config_key);

-- =====================================================
-- 9. TRIGGERS E FUNÇÕES
-- =====================================================

-- Função para atualizar timestamp de updated_at
CREATE OR REPLACE FUNCTION update_updated_at_column()
RETURNS TRIGGER AS $$
BEGIN
    NEW.updated_at = CURRENT_TIMESTAMP;
    RETURN NEW;
END;
$$ language 'plpgsql';

-- Trigger para user_sessions
CREATE TRIGGER update_user_sessions_updated_at 
    BEFORE UPDATE ON user_sessions 
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

-- Trigger para system_config
CREATE TRIGGER update_system_config_updated_at 
    BEFORE UPDATE ON system_config 
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

-- Função para limpeza automática de dados antigos
CREATE OR REPLACE FUNCTION cleanup_old_data()
RETURNS void AS $$
BEGIN
    -- Limpar mensagens antigas (> 90 dias)
    DELETE FROM message_logs 
    WHERE processed_at < CURRENT_TIMESTAMP - INTERVAL '90 days';
    
    -- Limpar memória conversacional antiga (> 30 dias)
    DELETE FROM miasfer_sdr 
    WHERE created_at < CURRENT_TIMESTAMP - INTERVAL '30 days';
    
    -- Limpar métricas antigas (> 1 ano)
    DELETE FROM conversation_metrics 
    WHERE session_start < CURRENT_TIMESTAMP - INTERVAL '1 year';
    
    -- Log da limpeza
    RAISE NOTICE 'Limpeza de dados antigos executada em %', CURRENT_TIMESTAMP;
END;
$$ LANGUAGE plpgsql;

-- =====================================================
-- 10. VIEWS ÚTEIS
-- =====================================================

-- View para estatísticas diárias
CREATE OR REPLACE VIEW daily_stats AS
SELECT 
    DATE(processed_at) as date,
    COUNT(*) as total_messages,
    COUNT(*) FILTER (WHERE direction = 'in') as incoming_messages,
    COUNT(*) FILTER (WHERE direction = 'out') as outgoing_messages,
    COUNT(DISTINCT phone_number) as unique_users,
    COUNT(*) FILTER (WHERE is_group = true) as group_messages
FROM message_logs 
WHERE processed_at >= CURRENT_DATE - INTERVAL '30 days'
GROUP BY DATE(processed_at)
ORDER BY date DESC;

-- View para performance de escalação
CREATE OR REPLACE VIEW escalation_performance AS
SELECT 
    lead_type,
    COUNT(*) as total_escalations,
    COUNT(*) FILTER (WHERE status = 'converted') as converted,
    COUNT(*) FILTER (WHERE status = 'contacted') as contacted,
    ROUND(
        (COUNT(*) FILTER (WHERE status = 'converted')::float / 
         NULLIF(COUNT(*), 0)) * 100, 2
    ) as conversion_rate
FROM lead_escalations 
GROUP BY lead_type
ORDER BY total_escalations DESC;

-- View para sessões ativas
CREATE OR REPLACE VIEW active_sessions AS
SELECT 
    phone_number,
    session_id,
    user_name,
    last_interaction,
    is_blocked,
    (EXTRACT(EPOCH FROM (CURRENT_TIMESTAMP - last_interaction)) / 60)::integer as minutes_since_last_interaction
FROM user_sessions 
WHERE last_interaction > CURRENT_TIMESTAMP - INTERVAL '24 hours'
ORDER BY last_interaction DESC;

-- =====================================================
-- 11. PERMISSÕES
-- =====================================================

-- Conceder todas as permissões necessárias ao usuário da aplicação
GRANT CONNECT ON DATABASE cedro_ai TO cedro_ai_user;
GRANT USAGE ON SCHEMA public TO cedro_ai_user;

-- Permissões nas tabelas
GRANT SELECT, INSERT, UPDATE, DELETE ON ALL TABLES IN SCHEMA public TO cedro_ai_user;
GRANT SELECT, UPDATE ON ALL SEQUENCES IN SCHEMA public TO cedro_ai_user;

-- Permissões nas views
GRANT SELECT ON daily_stats TO cedro_ai_user;
GRANT SELECT ON escalation_performance TO cedro_ai_user;
GRANT SELECT ON active_sessions TO cedro_ai_user;

-- Permissões para executar funções
GRANT EXECUTE ON FUNCTION cleanup_old_data() TO cedro_ai_user;
GRANT EXECUTE ON FUNCTION update_updated_at_column() TO cedro_ai_user;

-- Garantir permissões futuras
ALTER DEFAULT PRIVILEGES IN SCHEMA public GRANT SELECT, INSERT, UPDATE, DELETE ON TABLES TO cedro_ai_user;
ALTER DEFAULT PRIVILEGES IN SCHEMA public GRANT SELECT, UPDATE ON SEQUENCES TO cedro_ai_user;

-- =====================================================
-- 12. CONFIGURAÇÃO DE BACKUP AUTOMÁTICO
-- =====================================================

-- Função para backup de dados críticos
CREATE OR REPLACE FUNCTION backup_critical_data()
RETURNS void AS $$
BEGIN
    -- Esta função pode ser chamada por um cron job
    -- para fazer backup dos dados mais importantes
    
    CREATE TABLE IF NOT EXISTS backup_user_sessions AS 
    SELECT * FROM user_sessions WHERE 1=0;
    
    TRUNCATE backup_user_sessions;
    INSERT INTO backup_user_sessions SELECT * FROM user_sessions;
    
    RAISE NOTICE 'Backup de dados críticos executado em %', CURRENT_TIMESTAMP;
END;
$$ LANGUAGE plpgsql;

-- =====================================================
-- 13. CONFIGURAÇÃO DE MONITORAMENTO
-- =====================================================

-- Função para estatísticas de saúde do sistema
CREATE OR REPLACE FUNCTION system_health_check()
RETURNS TABLE(
    metric VARCHAR(100),
    value VARCHAR(100),
    status VARCHAR(20)
) AS $$
BEGIN
    -- Número de sessões ativas
    RETURN QUERY SELECT 
        'Active Sessions'::VARCHAR(100),
        COUNT(*)::VARCHAR(100),
        CASE WHEN COUNT(*) > 1000 THEN 'WARNING' ELSE 'OK' END::VARCHAR(20)
    FROM user_sessions 
    WHERE last_interaction > CURRENT_TIMESTAMP - INTERVAL '1 hour';
    
    -- Mensagens na última hora
    RETURN QUERY SELECT 
        'Messages Last Hour'::VARCHAR(100),
        COUNT(*)::VARCHAR(100),
        CASE WHEN COUNT(*) > 10000 THEN 'WARNING' ELSE 'OK' END::VARCHAR(20)
    FROM message_logs 
    WHERE processed_at > CURRENT_TIMESTAMP - INTERVAL '1 hour';
    
    -- Tamanho da tabela de memória
    RETURN QUERY SELECT 
        'Memory Table Size'::VARCHAR(100),
        COUNT(*)::VARCHAR(100),
        CASE WHEN COUNT(*) > 100000 THEN 'WARNING' ELSE 'OK' END::VARCHAR(20)
    FROM miasfer_sdr;
    
    -- Escalações pendentes
    RETURN QUERY SELECT 
        'Pending Escalations'::VARCHAR(100),
        COUNT(*)::VARCHAR(100),
        CASE WHEN COUNT(*) > 50 THEN 'WARNING' ELSE 'OK' END::VARCHAR(20)
    FROM lead_escalations 
    WHERE status = 'pending' AND escalated_at > CURRENT_TIMESTAMP - INTERVAL '24 hours';
END;
$$ LANGUAGE plpgsql;

-- =====================================================
-- 14. CONFIGURAÇÃO CONCLUÍDA
-- =====================================================

-- Inserir registro de configuração inicial
INSERT INTO system_config (config_key, config_value, config_type, description) 
VALUES ('database_setup_completed', CURRENT_TIMESTAMP::text, 'timestamp', 'Data de conclusão da configuração do banco')
ON CONFLICT (config_key) DO UPDATE SET 
    config_value = CURRENT_TIMESTAMP::text,
    updated_at = CURRENT_TIMESTAMP;

-- Mostrar estatísticas finais
SELECT 
    'Configuração do banco de dados concluída com sucesso!' as status,
    CURRENT_TIMESTAMP as completed_at;

-- Mostrar informações das tabelas criadas
SELECT 
    schemaname,
    tablename,
    hasindexes,
    hastriggers
FROM pg_tables 
WHERE schemaname = 'public'
ORDER BY tablename;

-- Mostrar usuários e permissões
SELECT 
    usename as username,
    usesuper as is_superuser,
    usecreatedb as can_create_db,
    useconnlimit as connection_limit
FROM pg_user 
WHERE usename = 'cedro_ai_user';

-- =====================================================
-- 15. PRÓXIMOS PASSOS
-- =====================================================

/*
PRÓXIMOS PASSOS APÓS EXECUTAR ESTE SCRIPT:

1. Conectar a aplicação n8n usando as credenciais:
   - Host: localhost (ou seu host)
   - Database: cedro_ai
   - User: cedro_ai_user
   - Password: CedroAI2024!@#

2. Configurar job de limpeza automática:
   - Executar cleanup_old_data() diariamente
   - Executar backup_critical_data() semanalmente

3. Monitoramento:
   - Executar system_health_check() regularmente
   - Monitorar views de estatísticas

4. Segurança:
   - Alterar senha padrão do usuário cedro_ai_user
   - Configurar SSL/TLS se necessário
   - Revisar permissões conforme necessário

5. Performance:
   - Monitorar crescimento das tabelas
   - Ajustar índices conforme padrões de uso
   - Configurar autovacuum adequadamente
*/