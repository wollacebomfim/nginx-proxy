# nginx-proxy

Container Nginx separado para proxy reverso centralizado de todos os serviços.

## 📋 Estrutura

```
nginx-proxy/
├── Dockerfile              # Imagem Docker do nginx
├── docker-compose.yml      # Configuração Docker Compose
├── manage.sh              # Script de gerenciamento
├── conf.d/                # Configurações nginx
│   ├── nginx.conf         # Configuração base e upstreams
│   ├── performance.conf   # Tuning de performance
│   ├── appmeutreino.conf  # VirtualHost appmeutreino.com
│   └── maximum.appmeutreino.com.conf  # VirtualHost maximum
└── certbot/               # Certificados SSL (volume)
```

## 🚀 Como Usar

### Iniciar o nginx-proxy

```bash
cd /home/wolla/nginx-proxy
./manage.sh start
```

### Parar o nginx-proxy

```bash
./manage.sh stop
```

### Reiniciar o nginx-proxy

```bash
./manage.sh restart
```

### Validar configuração nginx

```bash
./manage.sh validate
```

### Recarregar configuração nginx (sem downtime)

```bash
./manage.sh reload
```

### Ver logs

```bash
./manage.sh logs
```

### Ver status dos containers

```bash
./manage.sh status
```

## 🔒 Certificados SSL

Os certificados SSL são lidos de volumes montados:
- **appmeutreino.com**: `/root/appmeutreino/data/letsencrypt/live/www.appmeutreino.com/`
- **maximum.appmeutreino.com**: `/root/appmeutreino/data/letsencrypt/live/maximum.appmeutreino.com/`

**Nota**: Os certificados já existem em `/root/appmeutreino/data/letsencrypt/` e são compartilhados via volume.

## 🌐 Arquitetura

```
Internet (80, 443)
    ↓
nginx-proxy (container isolado)
    ├─→ appmeutreino-web:5001 (appmeutreino.com)
    └─→ maximum-web:8090 (maximum.appmeutreino.com)
```

## 📝 Fluxo de Requisições

1. **appmeutreino.com**
   - HTTP (80) → Redireciona para HTTPS
   - HTTPS (443) → Proxy reverso para `appmeutreino-web:5001`
   - Estáticos: cache de 30 dias
   - APIs: rate limit 10r/s

2. **maximum.appmeutreino.com**
   - HTTP (80) → Redireciona para HTTPS
   - HTTPS (443) → Proxy reverso para `maximum-web:8090`
   - Rate limit: 30r/s geral

## 🔄 Renovação de Certificados SSL

Os certificados devem ser renovados no container `appmeutreino` original usando o certbot:

```bash
# Dentro do container appmeutreino
docker exec appmeutreino certbot renew

# Ou manualmente
docker exec appmeutreino certbot certonly --standalone -d appmeutreino.com -d www.appmeutreino.com
```

Após renovar, o nginx-proxy lerá automaticamente os novos certificados.

## ⚙️ Configurações Importantes

### Performance
- Worker processes: auto
- Connections por worker: 4096
- Gzip compression: habilitado
- Cache estático: 30 dias

### Segurança
- SSL/TLS 1.2+
- Rate limiting: 10r/s para API, 30r/s geral
- Security headers: HSTS, X-Frame-Options, X-Content-Type-Options
- Bloqueio de arquivos sensíveis (.env, .git, .sh, .sql)

### Timeouts
- Connect: 60s
- Send: 60s
- Read: 60s

## 📊 Logs

Logs disponíveis em:
- `/var/log/nginx/access.log` (dentro do container)
- `/var/log/nginx/error.log` (dentro do container)

Visualizar em tempo real:
```bash
./manage.sh logs
```

## 🐛 Troubleshooting

### nginx não inicia
```bash
./manage.sh validate
docker-compose logs nginx-proxy
```

### Certificado SSL expirado
```bash
# Verificar data de expiração
docker exec nginx-proxy openssl x509 -in /etc/letsencrypt/live/www.appmeutreino.com/fullchain.pem -noout -dates

# Renovar no container appmeutreino
docker exec appmeutreino certbot renew

# Recarregar nginx
./manage.sh reload
```

### Proxy não alcança backend
```bash
# Verificar se containers estão na mesma rede
docker network inspect proxy-network

# Verificar logs do container
docker exec nginx-proxy tail -f /var/log/nginx/error.log
```

## 🔗 Integração com Outros Containers

O nginx-proxy se conecta aos outros via network Docker:
- **appmeutreino-web** na rede `mysql-network` + `proxy-network`
- **maximum-web** via network (verificar configuração)

Para verificar:
```bash
docker network inspect proxy-network
```

## 📚 Referências

- [Nginx Documentation](https://nginx.org/en/docs/)
- [Nginx Proxy Guide](https://docs.nginx.com/nginx/admin-guide/web-server/reverse-proxy/)
- [Let's Encrypt](https://letsencrypt.org/)
- [Certbot Documentation](https://certbot.eff.org/docs/)
