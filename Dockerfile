FROM cloudron/base:5.0.0@sha256:04fd70dbd8ad6149c19de39e35718e024417c3e01dc9c6637eaf4a41ec4e596c

# Установим зависимости
RUN apt-get update && apt-get install -y curl ca-certificates tar && rm -rf /var/lib/apt/lists/*

# Установим Node.js LTS (20.x) и pnpm
RUN curl -fsSL https://deb.nodesource.com/setup_20.x | bash - && \
    apt-get install -y nodejs && \
    npm install -g pnpm

# Рабочая директория для приложения
WORKDIR /app/code

# Скачаем исходники Homepage (актуальная версия v1.5.0)
RUN curl -L https://github.com/gethomepage/homepage/archive/refs/tags/v1.5.0.tar.gz \
    | tar -zxvf - --strip-components=1 -C /app/code

# Устанавливаем PNPM и собираем проект
RUN npm install -g pnpm@10.8.1 && \
    pnpm install --frozen-lockfile && \
    pnpm build

# Создадим директорию данных и назначим владельца
RUN mkdir -p /app/data && chown cloudron:cloudron /app/data

# Папка данных
VOLUME /app/data

# Порт, который слушает приложение
EXPOSE 3000

# Добавим конфиг по умолчанию
COPY configs /app/code/configs

# Копируем стартовый скрипт и делаем его исполняемым
COPY start.sh /app/code/start.sh
RUN chmod +x /app/code/start.sh

# Запуск
CMD ["/app/code/start.sh"]

