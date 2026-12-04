-- Лабораторная работа № 2. Вариант 9. Участок продажи автомобилей.
-- PostgreSQL. Выполнить целиком один раз в учебной базе dealership_lab2.
-- Обе модели используют одну базу и разные схемы.
-- Подключившись к базе postgres, при наличии разрешения выполните отдельно:
-- CREATE DATABASE dealership_lab2;
-- Затем переключите подключение на dealership_lab2.

BEGIN;

CREATE SCHEMA dealership_3nf;
COMMENT ON SCHEMA dealership_3nf IS 'Текущие данные участка продаж в третьей нормальной форме';

-- Марка и название характеризуют модель, на которую ссылаются экземпляры.
CREATE TABLE dealership_3nf.car_model (
    model_id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    model_code text NOT NULL UNIQUE,
    brand text NOT NULL,
    model_name text NOT NULL
);
COMMENT ON TABLE dealership_3nf.car_model IS 'Справочник моделей автомобилей';

-- Строка описывает один физический автомобиль. VIN — естественный ключ.
CREATE TABLE dealership_3nf.vehicle (
    vehicle_id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    vin text NOT NULL UNIQUE,
    model_id bigint NOT NULL REFERENCES dealership_3nf.car_model (model_id),
    model_year smallint NOT NULL,
    body_color text NOT NULL,
    CONSTRAINT vehicle_vin_format CHECK (vin ~ '^[A-HJ-NPR-Z0-9]{17}$'),
    CONSTRAINT vehicle_model_year CHECK (model_year BETWEEN 1886 AND 2100)
);
COMMENT ON TABLE dealership_3nf.vehicle IS 'Экземпляры автомобилей, идентифицируемые по VIN';

-- Код клиента остаётся постоянным при изменении его контактных данных.
CREATE TABLE dealership_3nf.customer (
    customer_id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    customer_code text NOT NULL UNIQUE,
    full_name text NOT NULL,
    phone text
);
COMMENT ON TABLE dealership_3nf.customer IS 'Покупатели и их контактные данные';

CREATE TABLE dealership_3nf.salesperson (
    salesperson_id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    employee_no text NOT NULL UNIQUE,
    full_name text NOT NULL
);
COMMENT ON TABLE dealership_3nf.salesperson IS 'Менеджеры отдела продаж и их табельные номера';

-- Одна строка соответствует одной сделке по одному автомобилю.
-- Сумма задаётся в рублях. sale_date — дата регистрации сделки.
CREATE TABLE dealership_3nf.sale (
    sale_id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    sale_no text NOT NULL UNIQUE,
    vehicle_id bigint NOT NULL REFERENCES dealership_3nf.vehicle (vehicle_id),
    customer_id bigint NOT NULL REFERENCES dealership_3nf.customer (customer_id),
    salesperson_id bigint NOT NULL REFERENCES dealership_3nf.salesperson (salesperson_id),
    sale_date date NOT NULL,
    sale_amount numeric(12,2) NOT NULL,
    status text NOT NULL DEFAULT 'draft',
    CONSTRAINT sale_amount_positive CHECK (sale_amount > 0 AND sale_amount <> 'NaN'::numeric),
    CONSTRAINT sale_status_allowed CHECK (status IN ('draft', 'completed', 'cancelled'))
);
COMMENT ON TABLE dealership_3nf.sale IS 'Текущее состояние каждой сделки по продаже автомобиля';
COMMENT ON COLUMN dealership_3nf.sale.sale_amount IS 'Согласованная цена автомобиля в рублях';
COMMENT ON COLUMN dealership_3nf.sale.status IS 'draft — черновик, completed — завершена, cancelled — отменена';

-- Отменённые сделки сохраняются. Черновик и завершённая сделка
-- занимают одно и то же место в ограничении по автомобилю.
CREATE UNIQUE INDEX sale_one_non_cancelled_per_vehicle
    ON dealership_3nf.sale (vehicle_id)
    WHERE status IN ('draft', 'completed');

COMMIT;
