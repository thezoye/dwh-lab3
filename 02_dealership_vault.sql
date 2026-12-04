-- Лабораторная работа № 2. Вариант 9. Участок продажи автомобилей.
-- PostgreSQL. Выполнить целиком один раз в учебной базе dealership_lab2.
-- Схема создаётся независимо от dealership_3nf.
-- loaded_at — время загрузки пакета, record_source — код системы-источника.
-- Технические ключи генерируются PostgreSQL. Бизнес-ключи уникальны в хабах.

BEGIN;

CREATE SCHEMA dealership_vault;
COMMENT ON SCHEMA dealership_vault IS 'Историческое представление участка продаж в модели Data Vault';

-- Хабы хранят стабильные идентификаторы и метаданные их первого появления.

CREATE TABLE dealership_vault.hub_car_model (
    car_model_hk bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    model_code text NOT NULL UNIQUE,
    loaded_at timestamptz NOT NULL,
    record_source text NOT NULL
);
COMMENT ON TABLE dealership_vault.hub_car_model IS 'Хаб моделей автомобилей, бизнес-ключ — model_code';

CREATE TABLE dealership_vault.hub_vehicle (
    vehicle_hk bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    vin text NOT NULL UNIQUE,
    loaded_at timestamptz NOT NULL,
    record_source text NOT NULL
);
COMMENT ON TABLE dealership_vault.hub_vehicle IS 'Хаб экземпляров автомобилей, бизнес-ключ — VIN';

CREATE TABLE dealership_vault.hub_customer (
    customer_hk bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    customer_code text NOT NULL UNIQUE,
    loaded_at timestamptz NOT NULL,
    record_source text NOT NULL
);
COMMENT ON TABLE dealership_vault.hub_customer IS 'Хаб покупателей, бизнес-ключ — customer_code';

CREATE TABLE dealership_vault.hub_salesperson (
    salesperson_hk bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    employee_no text NOT NULL UNIQUE,
    loaded_at timestamptz NOT NULL,
    record_source text NOT NULL
);
COMMENT ON TABLE dealership_vault.hub_salesperson IS 'Хаб менеджеров, бизнес-ключ — employee_no';

CREATE TABLE dealership_vault.hub_sale (
    sale_hk bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    sale_no text NOT NULL UNIQUE,
    loaded_at timestamptz NOT NULL,
    record_source text NOT NULL
);
COMMENT ON TABLE dealership_vault.hub_sale IS 'Хаб сделок, бизнес-ключ — sale_no';

-- Линки фиксируют первое появление комбинации бизнес-объектов.
-- После сопоставления по бизнес-ключам в линк передаются ключи хабов.

CREATE TABLE dealership_vault.link_vehicle_model (
    vehicle_model_lk bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    vehicle_hk bigint NOT NULL REFERENCES dealership_vault.hub_vehicle (vehicle_hk),
    car_model_hk bigint NOT NULL REFERENCES dealership_vault.hub_car_model (car_model_hk),
    loaded_at timestamptz NOT NULL,
    record_source text NOT NULL,
    CONSTRAINT link_vehicle_model_uq UNIQUE (vehicle_hk, car_model_hk)
);
COMMENT ON TABLE dealership_vault.link_vehicle_model IS 'Наблюдавшиеся пары автомобиль — модель';

CREATE TABLE dealership_vault.link_sale_participants (
    sale_participants_lk bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    sale_hk bigint NOT NULL REFERENCES dealership_vault.hub_sale (sale_hk),
    vehicle_hk bigint NOT NULL REFERENCES dealership_vault.hub_vehicle (vehicle_hk),
    customer_hk bigint NOT NULL REFERENCES dealership_vault.hub_customer (customer_hk),
    salesperson_hk bigint NOT NULL REFERENCES dealership_vault.hub_salesperson (salesperson_hk),
    loaded_at timestamptz NOT NULL,
    record_source text NOT NULL,
    CONSTRAINT link_sale_participants_uq
        UNIQUE (sale_hk, vehicle_hk, customer_hk, salesperson_hk)
);
COMMENT ON TABLE dealership_vault.link_sale_participants IS 'Наблюдавшийся состав сделки: автомобиль, покупатель и менеджер';

-- Сателлиты хранят версии описания. Загрузка добавляет строку при изменении.
-- Ключ хаба и момент загрузки вместе определяют одну версию.
-- Допущение лабораторной: один источник и максимум одна версия для объекта
-- в одном пакете с фиксированным значением loaded_at.

CREATE TABLE dealership_vault.sat_car_model (
    car_model_hk bigint NOT NULL REFERENCES dealership_vault.hub_car_model (car_model_hk),
    loaded_at timestamptz NOT NULL,
    record_source text NOT NULL,
    brand text NOT NULL,
    model_name text NOT NULL,
    PRIMARY KEY (car_model_hk, loaded_at)
);
COMMENT ON TABLE dealership_vault.sat_car_model IS 'Версии наименования модели и марки';

CREATE TABLE dealership_vault.sat_vehicle (
    vehicle_hk bigint NOT NULL REFERENCES dealership_vault.hub_vehicle (vehicle_hk),
    loaded_at timestamptz NOT NULL,
    record_source text NOT NULL,
    model_year smallint NOT NULL,
    body_color text NOT NULL,
    PRIMARY KEY (vehicle_hk, loaded_at)
);
COMMENT ON TABLE dealership_vault.sat_vehicle IS 'Версии описательных атрибутов автомобиля';

CREATE TABLE dealership_vault.sat_customer (
    customer_hk bigint NOT NULL REFERENCES dealership_vault.hub_customer (customer_hk),
    loaded_at timestamptz NOT NULL,
    record_source text NOT NULL,
    full_name text NOT NULL,
    phone text,
    PRIMARY KEY (customer_hk, loaded_at)
);
COMMENT ON TABLE dealership_vault.sat_customer IS 'Версии имени и телефона покупателя';

CREATE TABLE dealership_vault.sat_salesperson (
    salesperson_hk bigint NOT NULL REFERENCES dealership_vault.hub_salesperson (salesperson_hk),
    loaded_at timestamptz NOT NULL,
    record_source text NOT NULL,
    full_name text NOT NULL,
    PRIMARY KEY (salesperson_hk, loaded_at)
);
COMMENT ON TABLE dealership_vault.sat_salesperson IS 'Версии имени менеджера';

CREATE TABLE dealership_vault.sat_sale (
    sale_hk bigint NOT NULL REFERENCES dealership_vault.hub_sale (sale_hk),
    loaded_at timestamptz NOT NULL,
    record_source text NOT NULL,
    sale_date date NOT NULL,
    sale_amount numeric(12,2) NOT NULL,
    status text NOT NULL,
    PRIMARY KEY (sale_hk, loaded_at)
);
COMMENT ON TABLE dealership_vault.sat_sale IS 'Версии даты регистрации, цены и статуса сделки';
COMMENT ON COLUMN dealership_vault.sat_sale.sale_date IS 'Дата регистрации сделки в системе-источнике';

COMMIT;
