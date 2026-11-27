-- Copyright The OpenTelemetry Authors
-- SPDX-License-Identifier: Apache-2.0

-- Enable pg_stat_statements in the default postgres database
CREATE EXTENSION IF NOT EXISTS pg_stat_statements;

-- Create application user
CREATE USER astronomy_user WITH PASSWORD 'astronomy_password';

-- Create application database
CREATE DATABASE astronomy_db OWNER astronomy_user;

-- Create monitoring user with pg_monitor role (visibility on all databases and schemas)
CREATE USER monitoring_user WITH PASSWORD 'monitoring_password';
GRANT pg_monitor TO monitoring_user;

-- Switch to the application database
\connect astronomy_db

-- Enable pg_stat_statements in the application database
CREATE EXTENSION IF NOT EXISTS pg_stat_statements;

-- Accounting Service: create a schema
CREATE SCHEMA accounting;
GRANT USAGE ON SCHEMA accounting TO astronomy_user;

-- Accounting Service: create tables
CREATE TABLE accounting."order" (
    order_id TEXT PRIMARY KEY
);

CREATE TABLE accounting.shipping (
    shipping_tracking_id TEXT PRIMARY KEY,
    shipping_cost_currency_code TEXT NOT NULL,
    shipping_cost_units BIGINT NOT NULL,
    shipping_cost_nanos INT NOT NULL,
    street_address TEXT,
    city TEXT,
    state TEXT,
    country TEXT,
    zip_code TEXT,
    order_id TEXT NOT NULL,
    FOREIGN KEY (order_id) REFERENCES accounting."order"(order_id) ON DELETE CASCADE
);

CREATE TABLE accounting.orderitem (
    item_cost_currency_code TEXT NOT NULL,
    item_cost_units BIGINT NOT NULL,
    item_cost_nanos INT NOT NULL,
    product_id TEXT NOT NULL,
    quantity INT NOT NULL,
    order_id TEXT NOT NULL,
    PRIMARY KEY (order_id, product_id),
    FOREIGN KEY (order_id) REFERENCES accounting."order"(order_id) ON DELETE CASCADE
);

-- Accounting Service: grant permission to schema
GRANT SELECT, INSERT, UPDATE ON ALL TABLES IN SCHEMA accounting TO astronomy_user;

-- Product Catalog Service: create a schema
CREATE SCHEMA catalog;
GRANT USAGE ON SCHEMA catalog TO astronomy_user;

-- Product Catalog Service: create tables
CREATE TABLE catalog.products (
    id TEXT PRIMARY KEY,
    name TEXT NOT NULL,
    description TEXT,
    picture TEXT,
    price_currency_code TEXT NOT NULL,
    price_units BIGINT NOT NULL,
    price_nanos INT NOT NULL,
    categories TEXT
);

-- Product Catalog Service: grant permission to schema
-- UPDATE is required to acquire the ACCESS EXCLUSIVE lock used by the
-- productCatalogLockContention fault-injection flag; the service otherwise
-- only reads from this schema.
GRANT SELECT, UPDATE ON ALL TABLES IN SCHEMA catalog TO astronomy_user;

-- Product Catalog Service: add product data
INSERT INTO catalog.products (id, name, description, picture, price_currency_code, price_units, price_nanos, categories)
VALUES
    ('OLJCESPC7Z', 'Ferry to Cairnryan and Belfast', 'Travel by ferry to Belfast and Cairnryan with Stena Line. Discover low cost fares when you sail direct to Northern Ireland and Scotland. The crossing takes 2 hours 15 minutes, and onboard you can eat, shop and relax.', 'CairnryanBelfast.jpg', 'EUR', 185, 500000000, 'irish-sea'),
    ('66VCHSJNUP', 'Ferry to Liverpool and Belfast', 'Travel by ferry to Belfast and Liverpool with Stena Line. Discover low cost fares when you sail direct to Northern Ireland and England. Imagine a drink in our stunning Sky Bar, or check out the onboard shop after a good meal.', 'LiverpoolBelfast.jpg', 'EUR', 185, 500000000, 'irish-sea'),
    ('1YMWWN1N4O', 'Ferry to Dublin and Holyhead', 'Travel by ferry to Dublin and Holyhead with Stena Line. Discover low cost fares when you sail direct to Ireland and Wales. Dublin is just a short sail away from Holyhead: relax onboard with good food, drinks and shopping.', 'HolyheadDublin.jpg', 'EUR', 179, 500000000, 'irish-sea'),
    ('L9ECAV7KIM', 'Ferry to Rosslare and Fishguard', 'Travel by ferry to Rosslare and Fishguard with Stena Line. Discover low cost fares when you sail direct to Ireland and South Wales. It is the shortest crossing to Ireland, with the Stena Plus Lounge and many onboard facilities.', 'FishguardRosslare.jpg', 'EUR', 179, 500000000, 'irish-sea'),
    ('2ZYFJ3GM2N', 'Ferry to Hook of Holland and Harwich', 'Travel by ferry to Hook of Holland and Harwich with Stena Line. Discover low cost fares when you sail direct to the Netherlands and England. Travel between England and Holland in luxury and in style.', 'HarwichHookOfHolland.jpg', 'EUR', 107, 0, 'north-sea'),
    ('0PUK6V6EV0', 'Ferry to Gothenburg and Kiel', 'Travel by ferry to Gothenburg and Kiel with Stena Line. Discover low cost fares when you sail direct to Sweden and Germany. Enjoy delicious food, great deals in the shop and play areas for the kids, before our cabins offer you a good night''s sleep.', 'KielGothenburg.jpg', 'EUR', 206, 100000000, 'scandinavia'),
    ('LS4PSXUNUM', 'Ferry to Gothenburg and Frederikshavn', 'Travel by ferry to Gothenburg and Frederikshavn with Stena Line. Discover low cost fares when you sail direct to Sweden and Denmark. The most direct route between Sweden and Denmark: just 3 hours and 30 minutes.', 'FrederikshavnGothenburg.jpg', 'EUR', 99, 600000000, 'scandinavia'),
    ('9SIQT8TOJO', 'Ferry to Trelleborg and Rostock', 'Travel by ferry to Trelleborg and Rostock with Stena Line. Discover low cost fares when you sail direct to Sweden and Germany. Onboard you will find the shop and several restaurants, cafés and bars to choose from.', 'TrelleborgRostock.jpg', 'EUR', 62, 900000000, 'baltic'),
    ('6E92ZMYYFZ', 'Ferry to Karlskrona and Gdynia', 'Travel by ferry to Karlskrona and Gdynia with Stena Line. Discover low cost fares when you sail direct to Sweden and Poland. Go for a mini cruise and treat yourself with good food and shopping, at the destination and onboard.', 'KarlskronaGdynia.jpg', 'EUR', 92, 500000000, 'baltic'),
    ('HQTGWGPNH4', 'Ferry to Liepāja and Travemünde', 'Travel by ferry to Liepāja and Travemünde with Stena Line. Discover low cost fares when you sail direct to Latvia and Germany. Enjoy a good meal, some coffee and stop by the onboard shop to treat yourself.', 'TravemundeLiepaja.jpg', 'EUR', 135, 0, 'baltic'),
    ('VN4NYV8T2Q', 'Ferry to Nynäshamn and Ventspils', 'Travel by ferry to Nynäshamn and Ventspils with Stena Line. Discover low cost fares when you sail direct to Sweden and Latvia. Sailing between Ventspils and Nynäshamn is all about relaxation: enjoy a good meal and the deals in our onboard shop.', 'VentspilsNynashamn.jpg', 'EUR', 94, 0, 'baltic');

-- Grant schema access for postgresql receiver's top_query metric
-- The receiver needs SELECT access to explain its own query samples
GRANT USAGE ON SCHEMA catalog TO monitoring_user;
GRANT SELECT ON ALL TABLES IN SCHEMA catalog TO monitoring_user;
ALTER DEFAULT PRIVILEGES IN SCHEMA catalog GRANT SELECT ON TABLES TO monitoring_user;
GRANT USAGE ON SCHEMA accounting TO monitoring_user;
-- Scope to non-PII tables only: shipping contains customer address data (street, city, state, country, zip)
GRANT SELECT ON accounting."order" TO monitoring_user;
GRANT SELECT ON accounting.orderitem TO monitoring_user;