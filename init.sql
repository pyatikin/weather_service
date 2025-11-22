CREATE TABLE IF NOT EXISTS weather (
    city TEXT PRIMARY KEY,
    temperature_c NUMERIC(5,2) NOT NULL,
    humidity_pct NUMERIC(5,2) NOT NULL,
    updated_at TIMESTAMP NOT NULL DEFAULT NOW()
);

INSERT INTO weather (city, temperature_c, humidity_pct)
VALUES
    ('London', 12.3, 70.0),
    ('Paris', 15.1, 65.0),
    ('Berlin', 10.8, 68.0),
    ('Madrid', 20.5, 40.0),
    ('Rome', 18.2, 55.0)
ON CONFLICT (city) DO UPDATE SET
    temperature_c = EXCLUDED.temperature_c,
    humidity_pct = EXCLUDED.humidity_pct,
    updated_at = NOW();


