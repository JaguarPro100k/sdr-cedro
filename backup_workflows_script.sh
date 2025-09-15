#!/bin/bash

# =========================================================
# SCRIPT DE BACKUP DOS WORKFLOWS N8N
# Cedro Seguros AI - Sistema de Atendimento Automatizado
# =========================================================

set -e  # Exit on any error

# Configurações
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(dirname "$SCRIPT_DIR")"
BACKUP_DIR="$PROJECT_DIR/backups"
WORKFLOWS_DIR="$PROJECT_DIR/workflows"
DATE=$(date +"%Y%m%d_%H%M%S")
BACKUP_FILE="workflows_backup_$DATE.tar.gz"

# Cores para output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Configurações do n8n (podem ser sobrescritas por variáveis de ambiente)
N8N_HOST="${N8N_HOST:-localhost}"
N8N_PORT="${N8N_PORT:-5678}"
N8N_USERNAME="${N8N_USERNAME:-admin}"
N8N_PASSWORD="${N8N_PASSWORD:-}"
N8N_BASE_URL="http://${N8N_HOST}:${N8N_PORT}"

# Função para log com timestamp
log() {
    echo -e "${BLUE}[$(date +'%Y-%m-%d %H:%M:%S')]${NC} $1"
}

error() {
    echo -e "${RED}[ERROR]${NC} $1" >&2
}

success() {
    echo -e "${GREEN}[SUCCESS]${NC} $1"
}

warning() {
    echo -e "${YELLOW}[WARNING]${NC} $1"
}

# Função para verificar se o n8n está acessível
check_n8n_availability() {
    log "Verificando disponibilidade do n8n..."
    
    if command -v curl >/dev/null 2>&1; then
        if curl -s --max-time 10 "$N8N_BASE_URL/healthz" >/dev/null 2>&1; then
            success "n8n está acessível em $N8N_BASE_URL"
            return 0
        else
            error "n8n não está acessível em $N8N_BASE_URL"
            return 1
        fi
    else
        warning "curl não está instalado. Não foi possível verificar a disponibilidade do n8n"
        return 0
    fi
}

# Função para criar diretórios necessários
create_directories() {
    log "Criando diretórios necessários..."
    
    mkdir -p "$BACKUP_DIR"
    mkdir -p "$WORKFLOWS_DIR"
    
    success "Diretórios criados: $BACKUP_DIR, $WORKFLOWS_DIR"
}

# Função para fazer backup via API do n8n (se disponível)
backup_via_api() {
    log "Tentando backup via API do n8n..."
    
    if [ -z "$N8N_PASSWORD" ]; then
        warning "N8N_PASSWORD não definido. Pulando backup via API."
        return 1
    fi
    
    # Criar arquivo temporário para cookies
    COOKIE_JAR=$(mktemp)
    
    # Login no n8n
    log "Fazendo login no n8n..."
    if curl -s -c "$COOKIE_JAR" \
        -X POST \
        -H "Content-Type: application/json" \
        -d "{\"email\":\"$N8N_USERNAME\",\"password\":\"$N8N_PASSWORD\"}" \
        "$N8N_BASE_URL/rest/login" >/dev/null 2>&1; then
        
        log "Login realizado com sucesso"
        
        # Obter lista de workflows
        log "Obtendo lista de workflows..."
        WORKFLOWS_JSON=$(curl -s -b "$COOKIE_JAR" "$N8N_BASE_URL/rest/workflows")
        
        if [ $? -eq 0 ] && [ "$WORKFLOWS_JSON" != "" ]; then
            # Salvar lista de workflows
            echo "$WORKFLOWS_JSON" | jq '.' > "$BACKUP_DIR/workflows_list_$DATE.json" 2>/dev/null || \
            echo "$WORKFLOWS_JSON" > "$BACKUP_DIR/workflows_list_$DATE.json"
            
            # Extrair IDs dos workflows e fazer backup individual
            if command -v jq >/dev/null 2>&1; then
                echo "$WORKFLOWS_JSON" | jq -r '.data[].id' | while read -r workflow_id; do
                    if [ "$workflow_id" != "null" ] && [ "$workflow_id" != "" ]; then
                        log "Fazendo backup do workflow ID: $workflow_id"
                        curl -s -b "$COOKIE_JAR" "$N8N_BASE_URL/rest/workflows/$workflow_id" \
                            > "$BACKUP_DIR/workflow_${workflow_id}_$DATE.json"
                    fi
                done
            else
                warning "jq não instalado. Salvando apenas lista completa de workflows."
            fi
            
            success "Backup via API concluído"
        else
            error "Falha ao obter workflows via API"
            rm -f "$COOKIE_JAR"
            return 1
        fi
    else
        error "Falha no login do n8n"
        rm -f "$COOKIE_JAR"
        return 1
    fi
    
    # Limpar cookie jar
    rm -f "$COOKIE_JAR"
    return 0
}

# Função para fazer backup dos arquivos locais de workflow
backup_local_workflows() {
    log "Fazendo backup dos workflows locais..."
    
    if [ -d "$WORKFLOWS_DIR" ]; then
        # Copiar workflows para backup
        cp -r "$WORKFLOWS_DIR" "$BACKUP_DIR/workflows_$DATE/"
        
        # Contar arquivos
        WORKFLOW_COUNT=$(find "$WORKFLOWS_DIR" -name "*.json" | wc -l)
        success "Backup de $WORKFLOW_COUNT workflows locais concluído"
    else
        warning "Diretório de workflows não encontrado: $WORKFLOWS_DIR"
    fi
}

# Função para criar arquivo de metadados do backup
create_backup_metadata() {
    log "Criando metadados do backup..."
    
    cat > "$BACKUP_DIR/backup_metadata_$DATE.txt" << EOF
Cedro Seguros AI - Backup de Workflows
======================================

Data do Backup: $(date)
Versão do Script: 1.0
Diretório de Origem: $WORKFLOWS_DIR
Host n8n: $N8N_HOST:$N8N_PORT

Arquivos Incluídos:
$(find "$BACKUP_DIR" -name "*$DATE*" -type f | sort)

Hash MD5 dos Arquivos:
$(find "$BACKUP_DIR" -name "*$DATE*" -type f -exec md5sum {} \; 2>/dev/null | sort)

Sistema:
- OS: $(uname -s)
- Kernel: $(uname -r)
- Usuário: $(whoami)
- Hostname: $(hostname)

EOF
    
    success "Metadados criados: backup_metadata_$DATE.txt"
}

# Função para comprimir backup
compress_backup() {
    log "Comprimindo backup..."
    
    cd "$BACKUP_DIR"
    
    # Criar arquivo comprimido
    tar -czf "$BACKUP_FILE" *$DATE*
    
    if [ $? -eq 0 ]; then
        BACKUP_SIZE=$(du -h "$BACKUP_FILE" | cut -f1)
        success "Backup comprimido criado: $BACKUP_FILE ($BACKUP_SIZE)"
        
        # Remover arquivos individuais para economizar espaço
        rm -f *$DATE*
        
        # Manter apenas os últimos 10 backups
        log "Limpando backups antigos..."
        ls -t workflows_backup_*.tar.gz | tail -n +11 | xargs -r rm -f
        
        REMAINING_BACKUPS=$(ls workflows_backup_*.tar.gz 2>/dev/null | wc -l)
        log "Backups mantidos: $REMAINING_BACKUPS"
    else
        error "Falha ao comprimir backup"
        return 1
    fi
    
    cd "$PROJECT_DIR"
}

# Função para validar backup
validate_backup() {
    log "Validando integridade do backup..."
    
    if [ -f "$BACKUP_DIR/$BACKUP_FILE" ]; then
        # Testar integridade do arquivo comprimido
        if tar -tzf "$BACKUP_DIR/$BACKUP_FILE" >/dev/null 2>&1; then
            success "Backup validado com sucesso"
            
            # Mostrar conteúdo do backup
            log "Conteúdo do backup:"
            tar -tzf "$BACKUP_DIR/$BACKUP_FILE" | head -20
            
            TOTAL_FILES=$(tar -tzf "$BACKUP_DIR/$BACKUP_FILE" | wc -l)
            if [ "$TOTAL_FILES" -gt 20 ]; then
                log "... e mais $(($TOTAL_FILES - 20)) arquivos"
            fi
            
            return 0
        else
            error "Backup corrompido ou inválido"
            return 1
        fi
    else
        error "Arquivo de backup não encontrado"
        return 1
    fi
}

# Função para enviar backup para storage externo (opcional)
upload_backup() {
    if [ -n "$BACKUP_UPLOAD_URL" ]; then
        log "Enviando backup para storage externo..."
        
        if command -v curl >/dev/null 2>&1; then
            curl -X POST \
                -F "file=@$BACKUP_DIR/$BACKUP_FILE" \
                "$BACKUP_UPLOAD_URL" >/dev/null 2>&1
            
            if [ $? -eq 0 ]; then
                success "Backup enviado para storage externo"
            else
                warning "Falha ao enviar backup para storage externo"
            fi
        else
            warning "curl não disponível para upload"
        fi
    fi
}

# Função para mostrar estatísticas
show_statistics() {
    log "Estatísticas do Backup:"
    echo "========================"
    
    if [ -d "$BACKUP_DIR" ]; then
        echo "Diretório de backup: $BACKUP_DIR"
        echo "Espaço usado: $(du -sh "$BACKUP_DIR" | cut -f1)"
        echo "Total de backups: $(ls "$BACKUP_DIR"/workflows_backup_*.tar.gz 2>/dev/null | wc -l)"
        
        if [ -f "$BACKUP_DIR/$BACKUP_FILE" ]; then
            echo "Último backup: $BACKUP_FILE"
            echo "Tamanho: $(du -h "$BACKUP_DIR/$BACKUP_FILE" | cut -f1)"
            echo "Criado em: $(date)"
        fi
    fi
    
    echo "========================"
}

# Função para restaurar backup
restore_backup() {
    local backup_file="$1"
    
    if [ -z "$backup_file" ]; then
        error "Nome do arquivo de backup não especificado"
        echo "Uso: $0 restore <arquivo_backup>"
        echo "Backups disponíveis:"
        ls -1 "$BACKUP_DIR"/workflows_backup_*.tar.gz 2>/dev/null || echo "Nenhum backup encontrado"
        return 1
    fi
    
    if [ ! -f "$BACKUP_DIR/$backup_file" ]; then
        error "Arquivo de backup não encontrado: $backup_file"
        return 1
    fi
    
    log "Restaurando backup: $backup_file"
    
    # Criar backup dos workflows atuais
    if [ -d "$WORKFLOWS_DIR" ]; then
        mv "$WORKFLOWS_DIR" "${WORKFLOWS_DIR}_backup_$(date +%Y%m%d_%H%M%S)"
        warning "Workflows atuais movidos para backup"
    fi
    
    # Extrair backup
    mkdir -p "$WORKFLOWS_DIR"
    cd "$BACKUP_DIR"
    
    if tar -xzf "$backup_file" -C /tmp/; then
        # Copiar workflows restaurados
        find /tmp/ -name "workflows_*" -type d -exec cp -r {} "$WORKFLOWS_DIR/" \;
        find /tmp/ -name "*.json" -path "*/workflows/*" -exec cp {} "$WORKFLOWS_DIR/" \;
        
        # Limpar arquivos temporários
        find /tmp/ -name "*$(echo $backup_file | cut -d_ -f3 | cut -d. -f1)*" -delete
        
        success "Backup restaurado com sucesso"
        cd "$PROJECT_DIR"
        return 0
    else
        error "Falha ao extrair backup"
        cd "$PROJECT_DIR"
        return 1
    fi
}

# Função de ajuda
show_help() {
    echo "Cedro Seguros AI - Script de Backup de Workflows"
    echo "================================================="
    echo ""
    echo "Uso: $0 [comando] [opções]"
    echo ""
    echo "Comandos:"
    echo "  backup          Executar backup completo (padrão)"
    echo "  restore <file>  Restaurar backup específico"
    echo "  list            Listar backups disponíveis"
    echo "  clean           Limpar backups antigos"
    echo "  help            Mostrar esta ajuda"
    echo ""
    echo "Variáveis de Ambiente:"
    echo "  N8N_HOST        Host do n8n (padrão: localhost)"
    echo "  N8N_PORT        Porta do n8n (padrão: 5678)"
    echo "  N8N_USERNAME    Usuário do n8n (padrão: admin)"
    echo "  N8N_PASSWORD    Senha do n8n (obrigatório para backup via API)"
    echo "  BACKUP_UPLOAD_URL URL para upload automático do backup"
    echo ""
    echo "Exemplos:"
    echo "  $0                                    # Backup padrão"
    echo "  $0 restore workflows_backup_20240101_120000.tar.gz"
    echo "  N8N_PASSWORD=senha $0 backup         # Backup com API"
    echo "  $0 list                              # Listar backups"
}

# Função para listar backups
list_backups() {
    echo "Backups Disponíveis:"
    echo "==================="
    
    if [ -d "$BACKUP_DIR" ]; then
        ls -lh "$BACKUP_DIR"/workflows_backup_*.tar.gz 2>/dev/null | \
        awk '{print $9 "\t" $5 "\t" $6 " " $7 " " $8}' | \
        column -t -s$'\t' -N "Arquivo,Tamanho,Data"
    else
        echo "Nenhum backup encontrado"
    fi
}

# Função para limpar backups antigos
clean_old_backups() {
    log "Limpando backups antigos..."
    
    if [ -d "$BACKUP_DIR" ]; then
        # Manter apenas os 5 backups mais recentes
        BACKUPS_TO_DELETE=$(ls -t "$BACKUP_DIR"/workflows_backup_*.tar.gz 2>/dev/null | tail -n +6)
        
        if [ -n "$BACKUPS_TO_DELETE" ]; then
            echo "$BACKUPS_TO_DELETE" | xargs rm -f
            DELETED_COUNT=$(echo "$BACKUPS_TO_DELETE" | wc -l)
            success "Removidos $DELETED_COUNT backups antigos"
        else
            log "Nenhum backup antigo para remover"
        fi
    fi
}

# Função principal de backup
main_backup() {
    log "Iniciando backup dos workflows do Cedro Seguros AI..."
    
    # Verificar dependências
    if ! command -v tar >/dev/null 2>&1; then
        error "tar não está instalado"
        exit 1
    fi
    
    # Criar diretórios
    create_directories
    
    # Verificar n8n
    check_n8n_availability
    N8N_AVAILABLE=$?
    
    # Fazer backup
    BACKUP_SUCCESS=false
    
    if [ $N8N_AVAILABLE -eq 0 ] && backup_via_api; then
        success "Backup via API realizado com sucesso"
        BACKUP_SUCCESS=true
    fi
    
    backup_local_workflows
    if [ $? -eq 0 ]; then
        BACKUP_SUCCESS=true
    fi
    
    if [ "$BACKUP_SUCCESS" = false ]; then
        error "Falha em todos os métodos de backup"
        exit 1
    fi
    
    # Criar metadados
    create_backup_metadata
    
    # Comprimir
    compress_backup
    
    # Validar
    validate_backup
    
    # Upload (opcional)
    upload_backup
    
    # Estatísticas
    show_statistics
    
    success "Backup concluído com sucesso: $BACKUP_DIR/$BACKUP_FILE"
}

# Script principal
case "${1:-backup}" in
    "backup")
        main_backup
        ;;
    "restore")
        restore_backup "$2"
        ;;
    "list")
        list_backups
        ;;
    "clean")
        clean_old_backups
        ;;
    "help"|"-h"|"--help")
        show_help
        ;;
    *)
        error "Comando inválido: $1"
        show_help
        exit 1
        ;;
esac

exit $?