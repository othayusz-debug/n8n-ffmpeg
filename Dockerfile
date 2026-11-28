# Estágio 1: Pega o FFmpeg estático pronto (funciona em qualquer sistema)
FROM mwader/static-ffmpeg:latest AS ffmpeg_source

# Estágio 2: A imagem do n8n
FROM n8nio/n8n:2.49.8

USER root

# Copia os binários do FFmpeg direto para a pasta de programas do n8n
COPY --from=ffmpeg_source /ffmpeg /usr/local/bin/
COPY --from=ffmpeg_source /ffprobe /usr/local/bin/

# Garante permissão de execução (só por segurança)
RUN chmod +x /usr/local/bin/ffmpeg /usr/local/bin/ffprobe

# Patch bug - resource:workflow sem versionId quebra addScopes
# Procura o trecho em qualquer .js do n8n, aplica se achar e registra o resultado no log.
RUN set -e; \
    echo "== role.service.js encontrados:"; \
    find /usr/local /opt /app /home -name 'role.service.js' 2>/dev/null || true; \
    FILES=$(find /usr/local /opt /app /home -type f -name '*.js' 2>/dev/null | xargs -r grep -l "'triggerCount' in entity;" 2>/dev/null || true); \
    if [ -n "$FILES" ]; then \
      for f in $FILES; do \
        sed -i "s/const isWorkflow = 'versionId' in entity || 'activeVersionId' in entity || 'triggerCount' in entity;/const isWorkflow = 'versionId' in entity || 'activeVersionId' in entity || 'triggerCount' in entity || entity.resource === 'workflow';/" "$f"; \
        grep -q "entity.resource === 'workflow'" "$f"; \
        echo "PATCH APLICADO: $f"; \
      done; \
    else \
      echo "PATCH IGNORADO: trecho nao encontrado nesta versao do n8n"; \
    fi

USER node