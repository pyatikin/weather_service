package com.pyatkin.controller;

import com.pyatkin.dto.WeatherDTO;
import com.pyatkin.service.WeatherService;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;

import java.util.Map;
import java.util.Optional;

@RestController
@RequestMapping("/weather")
@RequiredArgsConstructor
@Slf4j
public class WeatherController {

    private final WeatherService weatherService;

    @GetMapping
    public ResponseEntity<?> getWeather(@RequestParam(name = "city") String city) {
        log.info("GET /weather запрос получен для города: {}", city);

        if (city == null || city.trim().isEmpty()) {
            log.warn("Параметр city отсутствует или пустой");
            return ResponseEntity
                    .badRequest()
                    .body(Map.of(
                            "error", "Bad Request",
                            "message", "Параметр 'city' обязателен"
                    ));
        }

        Optional<WeatherDTO> weatherOpt = weatherService.getWeather(city);
        if (weatherOpt.isPresent()) {
            WeatherDTO weatherDTO = weatherOpt.get();
            log.info("Погода для города {} успешно получена из источника: {}",
                    city, weatherDTO.getSource());
            return ResponseEntity.ok(weatherDTO);
        } else {
            log.warn("Погода для города {} не найдена", city);
            return ResponseEntity
                    .status(HttpStatus.NOT_FOUND)
                    .body(Map.of(
                            "error", "Not Found",
                            "message", "Данные для города '" + city + "' не найдены"
                    ));
        }
    }

    @DeleteMapping("/cache")
    public ResponseEntity<?> invalidateCache(@RequestParam(name = "city") String city) {
        log.info("DELETE /weather/cache запрос получен для города: {}", city);
        weatherService.invalidateCache(city);
        return ResponseEntity.ok(Map.of(
                "message", "Кеш для города '" + city + "' был очищен"
        ));
    }

    @DeleteMapping("/cache/all")
    public ResponseEntity<?> clearAllCache() {
        log.info("DELETE /weather/cache/all запрос получен");
        weatherService.clearAllCache();
        return ResponseEntity.ok(Map.of(
                "message", "Весь кеш погоды был очищен"
        ));
    }

    @GetMapping("/health")
    public ResponseEntity<?> health() {
        return ResponseEntity.ok(Map.of(
                "status", "UP",
                "service", "Weather Service"
        ));
    }
}