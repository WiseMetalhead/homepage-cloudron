FROM cloudron/base:5.0.0@sha256:04fd70dbd8ad6149c19de39e35718e024417c3e01dc9c6637eaf4a41ec4e596c

RUN apt-get update && apt-get install -y curl ca-certificates tar && rm -rf /var/lib/apt/lists/*

RUN curl -fsSL https://deb.nodesource.com/setup_20.x | bash - && \
    apt-get install -y nodejs && \
    npm install -g pnpm@10.8.1

WORKDIR /app/code

RUN curl -L https://github.com/gethomepage/homepage/archive/refs/tags/v1.5.0.tar.gz \
    | tar -zxvf - --strip-components=1 -C /app/code

RUN pnpm install --frozen-lockfile && pnpm build

RUN mkdir -p /app/data && chown cloudron:cloudron /app/data

VOLUME /app/data

EXPOSE 3000

COPY start.sh /app/code/start.sh
RUN chmod +x /app/code/start.sh

CMD ["/app/code/start.sh"]

