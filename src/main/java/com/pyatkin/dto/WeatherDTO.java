package com.pyatkin.dto;

import com.fasterxml.jackson.annotation.JsonProperty;
import lombok.AllArgsConstructor;
import lombok.Data;
import lombok.NoArgsConstructor;

import java.io.Serializable;
import java.math.BigDecimal;
import java.time.LocalDateTime;

@Data
@NoArgsConstructor
@AllArgsConstructor
public class WeatherDTO implements Serializable {

    private static final long serialVersionUID = 1L;

    @JsonProperty("city")
    private String city;

    @JsonProperty("temperature_c")
    private BigDecimal temperatureC;

    @JsonProperty("humidity_pct")
    private BigDecimal humidityPct;

    @JsonProperty("updated_at")
    private LocalDateTime updatedAt;

    @JsonProperty("source")
    private String source; // "cache" or "database"
}