# Weather Service

Микросервис для получения данных о погоде с кешированием в Redis и хранением в PostgreSQL.

## Технологии

- Java 21
- Spring Boot 3.5.7
- PostgreSQL 15
- Redis 7
- Docker & Docker Compose
- Gradle

## Быстрый старт

### Требования

- Docker
- Docker Compose

### Запуск

1. Сборка приложения:
```bash
./gradlew clean build
```

2. Запуск всех сервисов:
```bash
docker-compose up -d
```

3. Проверка статуса:
```bash
docker-compose ps
```

Приложение доступно на `http://localhost:8080`

### Остановка

```bash
docker-compose down
```

## Тестирование

Запуск тестового скрипта:

```bash
bash test-api.sh
```

Скрипт тестирует:
- Health check
- Работу с кешем (cache HIT/MISS)
- Запросы погоды для разных городов
- Очистку кеша
- Обработку ошибок

## API Endpoints

### Получить погоду
```
GET /weather?city={cityName}
```

Пример:
```bash
curl "http://localhost:8080/weather?city=London"
```

### Health Check
```
GET /weather/health
```

### Очистка кеша
```
# Очистить кеш для конкретного города
DELETE /weather/cache?city={cityName}

# Очистить весь кеш
DELETE /weather/cache/all
```

## Структура проекта

```
.
├── src/                    # Исходный код
├── Dockerfile             # Docker образ приложения
├── docker-compose.yml     # Оркестрация сервисов
├── init.sql              # Инициализация БД
├── test-api.sh           # Тестовый скрипт
└── build.gradle          # Конфигурация сборки
```

## Архитектура

- **PostgreSQL**: Хранение данных о погоде
- **Redis**: Кеширование запросов (TTL: 10 минут)
- **Spring Boot**: REST API сервис

## Порты

- `8080` - Weather Service
- `5432` - PostgreSQL
- `6379` - Redis