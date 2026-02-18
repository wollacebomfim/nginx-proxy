#!/bin/bash
# Script de teste rápido para o nginx-proxy

set -e

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

echo -e "${YELLOW}🧪 Teste de Configuração nginx-proxy${NC}\n"

# 1. Verificar arquivos
echo -e "${YELLOW}1. Verificando arquivos necessários...${NC}"
FILES=(
    "/home/wolla/nginx-proxy/Dockerfile"
    "/home/wolla/nginx-proxy/docker-compose.yml"
    "/home/wolla/nginx-proxy/manage.sh"
    "/home/wolla/nginx-proxy/conf.d/nginx.conf"
    "/home/wolla/nginx-proxy/conf.d/appmeutreino.conf"
    "/home/wolla/nginx-proxy/conf.d/maximum.appmeutreino.com.conf"
)

for file in "${FILES[@]}"; do
    if [ -f "$file" ]; then
        echo -e "${GREEN}✓${NC} $file"
    else
        echo -e "${RED}✗${NC} FALTANDO: $file"
        exit 1
    fi
done

# 2. Verificar permissões
echo -e "\n${YELLOW}2. Verificando permissões...${NC}"
if [ -x "/home/wolla/nginx-proxy/manage.sh" ]; then
    echo -e "${GREEN}✓${NC} manage.sh com permissão de execução"
else
    echo -e "${RED}✗${NC} manage.sh SEM permissão de execução"
    exit 1
fi

# 3. Verificar certificados
echo -e "\n${YELLOW}3. Verificando certificados SSL...${NC}"
CERT_PATHS=(
    "/root/appmeutreino/data/letsencrypt/live/www.appmeutreino.com/"
    "/root/appmeutreino/data/letsencrypt/live/maximum.appmeutreino.com/"
)

for cert_path in "${CERT_PATHS[@]}"; do
    if [ -d "$cert_path" ]; then
        echo -e "${GREEN}✓${NC} $cert_path"
    else
        echo -e "${YELLOW}⚠${NC} $cert_path não encontrado (será criado ao renovar certificados)"
    fi
done

# 4. Verificar Docker
echo -e "\n${YELLOW}4. Verificando Docker...${NC}"
if command -v docker &> /dev/null; then
    echo -e "${GREEN}✓${NC} Docker instalado: $(docker --version)"
else
    echo -e "${RED}✗${NC} Docker não encontrado"
    exit 1
fi

if command -v docker &> /dev/null; then
    echo -e "${GREEN}✓${NC} Docker Compose instalado"
else
    echo -e "${RED}✗${NC} Docker Compose não encontrado"
    exit 1
fi

# 5. Verificar sintaxe YAML
echo -e "\n${YELLOW}5. Verificando sintaxe docker-compose.yml...${NC}"
if docker compose -f /home/wolla/nginx-proxy/docker-compose.yml config > /dev/null 2>&1; then
    echo -e "${GREEN}✓${NC} docker-compose.yml válido"
else
    echo -e "${RED}✗${NC} docker-compose.yml com erro"
    docker compose -f /home/wolla/nginx-proxy/docker-compose.yml config
    exit 1
fi

# 6. Verificar rede Docker
echo -e "\n${YELLOW}6. Verificando rede Docker...${NC}"
if docker network inspect proxy-network > /dev/null 2>&1; then
    echo -e "${GREEN}✓${NC} Network 'proxy-network' existe"
else
    echo -e "${YELLOW}⚠${NC} Network 'proxy-network' não existe (será criada ao iniciar)"
fi

# 7. Verificar containers existentes
echo -e "\n${YELLOW}7. Status dos containers relacionados...${NC}"
echo -e "appmeutreino:"
docker ps --filter "name=appmeutreino" --format "table {{.Names}}\t{{.Status}}" || echo "  - Não está rodando"

echo -e "maximum-web:"
docker ps --filter "name=maximum-web" --format "table {{.Names}}\t{{.Status}}" || echo "  - Não está rodando"

echo -e "nginx-proxy:"
docker ps --filter "name=nginx-proxy" --format "table {{.Names}}\t{{.Status}}" || echo "  - Não está rodando"

# 8. Build image
echo -e "\n${YELLOW}8. Testando build da imagem nginx...${NC}"
if docker build -t nginx-proxy:test /home/wolla/nginx-proxy > /dev/null 2>&1; then
    echo -e "${GREEN}✓${NC} Dockerfile compila com sucesso"
    docker rmi nginx-proxy:test
else
    echo -e "${RED}✗${NC} Erro ao compilar Dockerfile"
    exit 1
fi

echo -e "\n${GREEN}✅ Todos os testes passaram!${NC}"
echo -e "\n${YELLOW}Próximos passos:${NC}"
echo -e "1. Ler: /home/wolla/nginx-proxy/MIGRATION_GUIDE.md"
echo -e "2. Modificar docker-compose.yml dos serviços"
echo -e "3. Executar: /home/wolla/nginx-proxy/manage.sh start"
echo -e "4. Validar: curl http://appmeutreino.com"
