#!/bin/bash
# Script para gerenciar nginx-proxy

set -e

DOCKER_COMPOSE_FILE="/home/wolla/nginx-proxy/docker-compose.yml"
NGINX_CONTAINER="nginx-proxy"

# Colors for output
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
NC='\033[0m' # No Color

log_info() {
    echo -e "${GREEN}[INFO]${NC} $1"
}

log_warn() {
    echo -e "${YELLOW}[WARN]${NC} $1"
}

log_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

# Function to start nginx-proxy
start() {
    log_info "Iniciando nginx-proxy..."
    cd /home/wolla/nginx-proxy
    docker compose -f "$DOCKER_COMPOSE_FILE" up -d
    log_info "nginx-proxy iniciado com sucesso!"
    docker compose -f "$DOCKER_COMPOSE_FILE" ps
}

# Function to stop nginx-proxy
stop() {
    log_info "Parando nginx-proxy..."
    cd /home/wolla/nginx-proxy
    docker compose -f "$DOCKER_COMPOSE_FILE" down
    log_info "nginx-proxy parado com sucesso!"
}

# Function to restart nginx-proxy
restart() {
    log_info "Reiniciando nginx-proxy..."
    stop
    sleep 2
    start
}

# Function to check nginx configuration
validate_config() {
    log_info "Validando configuração nginx..."
    docker compose -f "$DOCKER_COMPOSE_FILE" exec nginx-proxy nginx -t
}

# Function to reload nginx configuration
reload_config() {
    log_info "Recarregando configuração nginx..."
    docker compose -f "$DOCKER_COMPOSE_FILE" exec nginx-proxy nginx -s reload
    log_info "Configuração recarregada com sucesso!"
}

# Function to view logs
view_logs() {
    log_info "Exibindo logs nginx-proxy..."
    docker compose -f "$DOCKER_COMPOSE_FILE" logs -f nginx-proxy
}

# Function to check status
status() {
    log_info "Status dos containers:"
    docker compose -f "$DOCKER_COMPOSE_FILE" ps
}

# Function to create network if it doesn't exist
create_network() {
    NETWORK_NAME="proxy-network"
    if ! docker network ls | grep -q "$NETWORK_NAME"; then
        log_info "Criando rede Docker: $NETWORK_NAME"
        docker network create "$NETWORK_NAME"
    else
        log_info "Rede $NETWORK_NAME já existe"
    fi
}

# Help function
show_help() {
    cat << EOF
Uso: $0 [comando]

Comandos disponíveis:
    start           Inicia nginx-proxy
    stop            Para nginx-proxy
    restart         Reinicia nginx-proxy
    validate        Valida configuração nginx
    reload          Recarrega configuração nginx
    logs            Mostra logs
    status          Mostra status dos containers
    create-network  Cria network Docker
    help            Mostra esta mensagem

Exemplos:
    $0 start
    $0 reload
    $0 logs
EOF
}

# Main script logic
case "${1:-help}" in
    start)
        create_network
        start
        ;;
    stop)
        stop
        ;;
    restart)
        restart
        ;;
    validate)
        validate_config
        ;;
    reload)
        reload_config
        ;;
    logs)
        view_logs
        ;;
    status)
        status
        ;;
    create-network)
        create_network
        ;;
    help)
        show_help
        ;;
    *)
        log_error "Comando desconhecido: $1"
        show_help
        exit 1
        ;;
esac
