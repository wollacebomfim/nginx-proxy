# 🚀 Guia de Migração - Nginx para Container Separado

## ⚠️ Importante: Leia antes de começar

Este guia mostra como separar o Nginx do container `appmeutreino` para um container dedicado (`nginx-proxy`).

**Cronograma de Migração:**
1. ✅ Estrutura completa do nginx-proxy criada em `/home/wolla/nginx-proxy/`
2. 📋 Agora: Modificar docker-compose.yml dos serviços
3. 🔧 Remover nginx do Dockerfile do appmeutreino
4. 🧪 Testar em staging
5. 🚀 Deploy em production

---

## 1️⃣ Verificar Estrutura Criada

```bash
ls -la /home/wolla/nginx-proxy/
```

Você deve ver:
- `Dockerfile` - Imagem nginx
- `docker-compose.yml` - Configuração Docker Compose
- `manage.sh` - Script de gerenciamento
- `conf.d/` - Configurações nginx
- `README.md` - Documentação

---

## 2️⃣ Modificar docker-compose.yml do appmeutreino

**Localização:** `/home/wolla/appmeutreino/webapp/docker-compose.yml`

### Mudanças Necessárias:

```yaml
services:
  appmeutreino-web:
    # ... resto da config ...
    
    # ❌ REMOVER estas portas (nginx não entra mais aqui)
    # ports:
    #   - "80:80"
    #   - "443:443"
    
    # ✅ MANTER apenas a porta da aplicação Flask
    ports:
      - "5000:5000"  # Flask direto (opcional, para debug)
    
    # ✅ ADICIONAR: Conectar à rede do proxy
    networks:
      - mysql-network
      - proxy-network
    
    # ✅ MODIFICAR: volume dos certificados (não precisa mais)
    volumes:
      # ❌ REMOVER:
      # - /root/appmeutreino/data/letsencrypt:/etc/letsencrypt
      
      # ✅ MANTER os outros volumes
      - ./app:/app
      - ./.env:/app/.env:ro
      - ./app/static:/app/static
      - ./app/templates:/app/templates
      # nginx não entra mais (remover quando limpar Dockerfile)
      # - ./nginx:/etc/nginx/templates:ro

networks:
  mysql-network:
    external: true
  proxy-network:  # ✅ ADICIONAR
    external: true
```

---

## 3️⃣ Modificar docker-compose.yml do maximum-web

**Localização:** `/home/wolla/maximum-web/docker-compose.yml`

### Mudanças Necessárias:

```yaml
services:
  maximum-web-flaskapp:
    # ... resto da config ...
    
    # ✅ MODIFICAR: Conectar à rede do proxy
    networks:
      - backend  # ou qualquer rede que use
      - proxy-network  # ✅ ADICIONAR
    
    # ❌ Verificar se expõe porta 8090 localmente (pode remover se só nginx acessa)
    ports:
      - "8090:8090"  # Mantém para debug, mas nginx acessa via network

networks:
  backend:
    external: true
  proxy-network:  # ✅ ADICIONAR
    external: true
```

---

## 4️⃣ Criar Network Compartilhada

Antes de subir os containers, criar a network Docker:

```bash
docker network create proxy-network
```

Ou usar o script de gerenciamento:

```bash
/home/wolla/nginx-proxy/manage.sh create-network
```

---

## 5️⃣ Sequência de Deploy

### Fase 1: Preparar (Zero Downtime)

```bash
# 1. Criar network
docker network create proxy-network

# 2. Começar nginx-proxy em background (ainda não escuta em 80/443)
cd /home/wolla/nginx-proxy
docker-compose build

# Não inicia ainda - appmeutreino-web precisa ser modificado
```

### Fase 2: Atualizar Serviços

```bash
# 3. Atualizar e reiniciar appmeutreino
cd /home/wolla/appmeutreino/webapp
docker-compose down
# ⚠️ Editar docker-compose.yml conforme acima
docker-compose up -d

# 4. Atualizar e reiniciar maximum-web
cd /home/wolla/maximum-web
docker-compose down
# ⚠️ Editar docker-compose.yml conforme acima
docker-compose up -d

# 5. Agora nginx-proxy pode escutar em 80/443
cd /home/wolla/nginx-proxy
/home/wolla/nginx-proxy/manage.sh start
```

### Fase 3: Validar

```bash
# Verificar que tudo está online
/home/wolla/nginx-proxy/manage.sh status

# Verificar conectividade
curl -v http://appmeutreino.com
curl -v http://maximum.appmeutreino.com
```

---

## 6️⃣ Rollback (Se Algo Dar Errado)

```bash
# Parar nginx-proxy
/home/wolla/nginx-proxy/manage.sh stop

# Voltar docker-compose.yml do appmeutreino para versão original
cd /home/wolla/appmeutreino/webapp
git checkout docker-compose.yml

# Reiniciar com nginx original
docker-compose down
docker-compose up -d
```

---

## 7️⃣ Remover Nginx do Dockerfile do appmeutreino

**Após validar que tudo funciona**, remover nginx:

**Arquivo:** `/home/wolla/appmeutreino/webapp/Dockerfile`

```dockerfile
# ❌ REMOVER estas linhas:
# RUN apt-get update \
#      && apt-get install -y --no-install-recommends \
#         ... 
#         nginx  # ← REMOVER
#         ...

# ❌ REMOVER:
# RUN rm -f /etc/nginx/sites-enabled/default /etc/nginx/conf.d/default.conf

# ❌ REMOVER:
# COPY nginx/ /etc/nginx/templates/

# ❌ REMOVER das EXPOSE:
# EXPOSE 80 443  # ← Manter apenas 5000 e 3306

# ❌ Modificar CMD para não iniciar nginx
# Remover execução de nginx do entrypoint
```

---

## 8️⃣ Monitorar Após Deploy

```bash
# Logs em tempo real
/home/wolla/nginx-proxy/manage.sh logs

# Verificar errors
docker exec nginx-proxy tail -f /var/log/nginx/error.log

# Status dos containers
docker ps | grep -E "nginx-proxy|appmeutreino|maximum-web"

# Testar SSL
openssl s_client -connect appmeutreino.com:443 -servername appmeutreino.com
```

---

## 9️⃣ Certificados SSL

### Localização Atual
```
/root/appmeutreino/data/letsencrypt/
├── live/
│   ├── www.appmeutreino.com/ ← appmeutreino.com
│   ├── maximum.appmeutreino.com/
```

### Volume no nginx-proxy
```yaml
volumes:
  - /root/appmeutreino/data/letsencrypt:/etc/letsencrypt:ro
```

### Renovação (continua no appmeutreino)
```bash
# Renovar certificados
docker exec appmeutreino certbot renew

# nginx-proxy lerá automaticamente
/home/wolla/nginx-proxy/manage.sh reload
```

---

## 🔟 Checklist Final

- [ ] Network `proxy-network` criada
- [ ] `docker-compose.yml` do appmeutreino modificado
- [ ] `docker-compose.yml` do maximum-web modificado
- [ ] nginx-proxy subido e testado
- [ ] appmeutreino.com respondendo via nginx-proxy
- [ ] maximum.appmeutreino.com respondendo via nginx-proxy
- [ ] Logs sem erros
- [ ] SSL funcionando (https://)
- [ ] (Futuro) Dockerfile do appmeutreino limpo
- [ ] (Futuro) Nginx removido do Dockerfile

---

## 📞 Suporte

Se algo não funcionar:

```bash
# Validar nginx
/home/wolla/nginx-proxy/manage.sh validate

# Restart
/home/wolla/nginx-proxy/manage.sh restart

# Ver logs completos
docker-compose -f /home/wolla/nginx-proxy/docker-compose.yml logs

# Verificar networks
docker network inspect proxy-network
```

---

## 📚 Documentação Completa

Ver `/home/wolla/nginx-proxy/README.md` para:
- Comandos completos
- Troubleshooting
- Performance tuning
- Monitoramento
