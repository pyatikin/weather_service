package com.pyatkin.service;

import com.pyatkin.dto.WeatherDTO;
import com.pyatkin.model.Weather;
import com.pyatkin.repository.WeatherRepository;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.data.redis.core.RedisTemplate;
import org.springframework.stereotype.Service;

import java.util.Optional;
import java.util.concurrent.TimeUnit;

@Service
@RequiredArgsConstructor
@Slf4j
public class WeatherService {

    private final WeatherRepository weatherRepository;
    private final RedisTemplate<String, Object> redisTemplate;

    private static final String CACHE_KEY_PREFIX = "weather:";
    private static final long CACHE_TTL = 300; // 5 minutes in seconds


    public Optional<WeatherDTO> getWeather(String city) {
        log.info("Запрос погоды для города: {}", city);

        String cacheKey = CACHE_KEY_PREFIX + city;
        WeatherDTO cachedWeather = getFromCache(cacheKey);

        if (cachedWeather != null) {
            log.info("Cache HIT для города: {}", city);
            cachedWeather.setSource("cache");
            return Optional.of(cachedWeather);
        }

        log.info("Cache MISS для города: {}. Запрос к PostgreSQL", city);
        Optional<Weather> weatherFromDb = weatherRepository.findByCity(city);

        if (weatherFromDb.isEmpty()) {
            log.warn("Данные для города {} не найдены в базе данных", city);
            return Optional.empty();
        }

        WeatherDTO weatherDTO = convertToDTO(weatherFromDb.get());
        weatherDTO.setSource("database");

        saveToCache(cacheKey, weatherDTO);
        log.info("Данные для города {} сохранены в кеш", city);

        return Optional.of(weatherDTO);
    }

    private WeatherDTO getFromCache(String key) {
        try {
            Object cachedObject = redisTemplate.opsForValue().get(key);
            if (cachedObject instanceof WeatherDTO) {
                return (WeatherDTO) cachedObject;
            }
            return null;
        } catch (Exception e) {
            log.error("Ошибка при чтении из кеша: {}", e.getMessage());
            return null;
        }
    }

    private void saveToCache(String key, WeatherDTO weatherDTO) {
        try {
            redisTemplate.opsForValue().set(key, weatherDTO, CACHE_TTL, TimeUnit.SECONDS);
        } catch (Exception e) {
            log.error("Ошибка при сохранении в кеш: {}", e.getMessage());
        }
    }

    private WeatherDTO convertToDTO(Weather weather) {
        WeatherDTO dto = new WeatherDTO();
        dto.setCity(weather.getCity());
        dto.setTemperatureC(weather.getTemperatureC());
        dto.setHumidityPct(weather.getHumidityPct());
        dto.setUpdatedAt(weather.getUpdatedAt());
        return dto;
    }

    public void invalidateCache(String city) {
        String cacheKey = CACHE_KEY_PREFIX + city;
        redisTemplate.delete(cacheKey);
        log.info("Кеш для города {} был удален", city);
    }

    public void clearAllCache() {
        try {
            redisTemplate.keys(CACHE_KEY_PREFIX + "*").forEach(key -> redisTemplate.delete(key));
            log.info("Весь кеш погоды был очищен");
        } catch (Exception e) {
            log.error("Ошибка при очистке кеша: {}", e.getMessage());
        }
    }
}