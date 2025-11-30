-- =============================================================================
-- Sample Data Generation for ShopSphere E-Commerce
-- =============================================================================
-- This script generates realistic sample data for development and testing
-- =============================================================================

-- =============================================================================
-- CATEGORIES
-- =============================================================================
INSERT INTO categories (category_name, parent_category_id, category_level, description) VALUES
('Electronics', NULL, 1, 'Electronic devices and accessories'),
('Clothing', NULL, 1, 'Apparel and fashion items'),
('Home & Garden', NULL, 1, 'Home improvement and garden supplies'),
('Sports & Outdoors', NULL, 1, 'Sporting goods and outdoor equipment'),
('Books', NULL, 1, 'Physical and digital books');

INSERT INTO categories (category_name, parent_category_id, category_level, description) VALUES
('Smartphones', 1, 2, 'Mobile phones and accessories'),
('Laptops', 1, 2, 'Portable computers'),
('Headphones', 1, 2, 'Audio equipment'),
('Mens Clothing', 2, 2, 'Clothing for men'),
('Womens Clothing', 2, 2, 'Clothing for women'),
('Furniture', 3, 2, 'Home furniture'),
('Garden Tools', 3, 2, 'Tools for gardening'),
('Fitness Equipment', 4, 2, 'Exercise and fitness gear'),
('Fiction', 5, 2, 'Fiction books'),
('Non-Fiction', 5, 2, 'Non-fiction books');

-- =============================================================================
-- CUSTOMERS
-- =============================================================================
INSERT INTO customers (email, first_name, last_name, phone, date_of_birth, gender, customer_segment, registration_date, loyalty_points) VALUES
('john.doe@email.com', 'John', 'Doe', '555-0101', '1985-03-15', 'Male', 'premium', '2023-01-15 10:30:00', 2500),
('jane.smith@email.com', 'Jane', 'Smith', '555-0102', '1990-07-22', 'Female', 'premium', '2023-02-20 14:15:00', 1800),
('bob.johnson@email.com', 'Bob', 'Johnson', '555-0103', '1978-11-30', 'Male', 'standard', '2023-03-10 09:45:00', 950),
('alice.williams@email.com', 'Alice', 'Williams', '555-0104', '1995-05-18', 'Female', 'standard', '2023-04-05 16:20:00', 620),
('charlie.brown@email.com', 'Charlie', 'Brown', '555-0105', '1988-09-25', 'Male', 'new', '2024-01-10 11:00:00', 150),
('emma.davis@email.com', 'Emma', 'Davis', '555-0106', '1992-12-08', 'Female', 'premium', '2023-05-12 13:30:00', 3200),
('michael.wilson@email.com', 'Michael', 'Wilson', '555-0107', '1982-04-17', 'Male', 'standard', '2023-06-22 10:15:00', 840),
('sophia.martinez@email.com', 'Sophia', 'Martinez', '555-0108', '1998-08-03', 'Female', 'new', '2024-02-14 15:45:00', 200),
('david.garcia@email.com', 'David', 'Garcia', '555-0109', '1975-02-28', 'Male', 'premium', '2023-07-18 12:00:00', 2750),
('olivia.rodriguez@email.com', 'Olivia', 'Rodriguez', '555-0110', '1993-10-12', 'Female', 'standard', '2023-08-25 14:30:00', 1100);

-- =============================================================================
-- SHIPPING ADDRESSES
-- =============================================================================
INSERT INTO shipping_addresses (customer_id, address_line1, city, state, postal_code, country, is_default) VALUES
(1, '123 Main St', 'New York', 'NY', '10001', 'USA', true),
(2, '456 Oak Ave', 'Los Angeles', 'CA', '90001', 'USA', true),
(3, '789 Pine Rd', 'Chicago', 'IL', '60601', 'USA', true),
(4, '321 Elm St', 'Houston', 'TX', '77001', 'USA', true),
(5, '654 Maple Dr', 'Phoenix', 'AZ', '85001', 'USA', true),
(6, '987 Cedar Ln', 'Philadelphia', 'PA', '19019', 'USA', true),
(7, '147 Birch Ct', 'San Antonio', 'TX', '78201', 'USA', true),
(8, '258 Spruce Way', 'San Diego', 'CA', '92101', 'USA', true),
(9, '369 Willow Blvd', 'Dallas', 'TX', '75201', 'USA', true),
(10, '741 Ash Pkwy', 'San Jose', 'CA', '95101', 'USA', true);

-- =============================================================================
-- PRODUCTS
-- =============================================================================
INSERT INTO products (product_name, category_id, brand, sku, description, unit_price, cost_price, weight_kg, launch_date) VALUES
('iPhone 15 Pro', 6, 'Apple', 'APPL-IP15P-128', 'Latest iPhone with A17 Pro chip', 999.99, 650.00, 0.187, '2023-09-15'),
('Samsung Galaxy S24', 6, 'Samsung', 'SAMS-GS24-256', 'Flagship Android smartphone', 899.99, 580.00, 0.195, '2024-01-20'),
('MacBook Pro 16"', 7, 'Apple', 'APPL-MBP16-512', 'Professional laptop with M3 chip', 2499.99, 1650.00, 2.140, '2023-11-01'),
('Dell XPS 15', 7, 'Dell', 'DELL-XPS15-1TB', 'High-performance laptop', 1899.99, 1250.00, 1.920, '2023-10-10'),
('Sony WH-1000XM5', 8, 'Sony', 'SONY-WH1000M5-BLK', 'Premium noise-cancelling headphones', 399.99, 220.00, 0.254, '2023-05-12'),
('Bose QuietComfort 45', 8, 'Bose', 'BOSE-QC45-WHT', 'Wireless noise-cancelling headphones', 329.99, 180.00, 0.240, '2023-04-20'),
('Nike Air Max 2024', 9, 'Nike', 'NIKE-AM2024-BLK-10', 'Running shoes for men', 159.99, 75.00, 0.680, '2024-01-05'),
('Adidas Ultraboost', 9, 'Adidas', 'ADID-UB-WHT-9', 'Premium running shoes', 179.99, 85.00, 0.720, '2023-12-15'),
('Lululemon Yoga Mat', 13, 'Lululemon', 'LULU-YMAT-PRP', 'Professional yoga mat', 78.99, 32.00, 1.200, '2023-09-01'),
('Peloton Bike+', 13, 'Peloton', 'PELO-BIKE-PLUS', 'Connected fitness bike', 2495.00, 1450.00, 62.000, '2023-08-15'),
('IKEA Kallax Shelf', 11, 'IKEA', 'IKEA-KALLAX-4X4', '4x4 shelf unit', 89.99, 45.00, 28.500, '2023-06-01'),
('Dyson V15 Vacuum', 11, 'Dyson', 'DYSON-V15-DETECT', 'Cordless vacuum cleaner', 649.99, 380.00, 3.050, '2023-07-20'),
('The Midnight Library', 14, 'Various', 'BOOK-ML-001', 'Fiction bestseller by Matt Haig', 16.99, 6.50, 0.340, '2023-01-01'),
('Atomic Habits', 15, 'Various', 'BOOK-AH-001', 'Self-help book by James Clear', 18.99, 7.20, 0.380, '2023-01-01'),
('Gardening Tool Set', 12, 'Fiskars', 'FISK-GTS-15PC', '15-piece garden tool set', 89.99, 42.00, 4.500, '2023-05-15');

-- =============================================================================
-- INVENTORY TRANSACTIONS
-- =============================================================================
INSERT INTO inventory_transactions (product_id, transaction_type, quantity, transaction_date, warehouse_location) VALUES
-- Initial stock
(1, 'purchase', 100, '2024-01-01 08:00:00', 'Warehouse A'),
(2, 'purchase', 150, '2024-01-01 08:00:00', 'Warehouse A'),
(3, 'purchase', 50, '2024-01-01 08:00:00', 'Warehouse B'),
(4, 'purchase', 75, '2024-01-01 08:00:00', 'Warehouse B'),
(5, 'purchase', 200, '2024-01-01 08:00:00', 'Warehouse A'),
-- Sales
(1, 'sale', -2, '2024-01-15 14:30:00', 'Warehouse A'),
(2, 'sale', -1, '2024-01-16 10:15:00', 'Warehouse A'),
(5, 'sale', -3, '2024-01-16 10:15:00', 'Warehouse A'),
(3, 'sale', -1, '2024-01-18 16:45:00', 'Warehouse B'),
(7, 'sale', -2, '2024-01-20 11:20:00', 'Warehouse A');

-- =============================================================================
-- ORDERS
-- =============================================================================
INSERT INTO orders (customer_id, order_date, order_status, shipping_address_id, total_amount, discount_amount, tax_amount, shipping_cost, order_source, shipped_date, delivered_date) VALUES
(1, '2024-01-15 14:30:00', 'delivered', 1, 2149.98, 50.00, 172.00, 0.00, 'web', '2024-01-16 10:00:00', '2024-01-18 15:30:00'),
(2, '2024-01-16 10:15:00', 'delivered', 2, 1329.97, 30.00, 104.00, 15.00, 'mobile_app', '2024-01-17 09:00:00', '2024-01-20 14:00:00'),
(3, '2024-01-18 16:45:00', 'shipped', 3, 2499.99, 0.00, 200.00, 0.00, 'web', '2024-01-19 11:00:00', NULL),
(4, '2024-01-20 11:20:00', 'processing', 4, 339.98, 20.00, 25.60, 12.00, 'mobile_app', NULL, NULL),
(5, '2024-01-22 09:30:00', 'delivered', 5, 16.99, 0.00, 1.36, 5.00, 'web', '2024-01-23 08:00:00', '2024-01-25 16:00:00'),
(6, '2024-02-01 13:15:00', 'delivered', 6, 999.99, 100.00, 72.00, 0.00, 'mobile_app', '2024-02-02 10:00:00', '2024-02-05 11:30:00'),
(7, '2024-02-05 15:45:00', 'cancelled', 7, 89.99, 0.00, 7.20, 8.00, 'web', NULL, NULL),
(8, '2024-02-10 10:00:00', 'delivered', 8, 1899.99, 0.00, 152.00, 0.00, 'web', '2024-02-11 09:00:00', '2024-02-14 13:00:00'),
(9, '2024-02-14 12:30:00', 'delivered', 9, 399.99, 0.00, 32.00, 10.00, 'mobile_app', '2024-02-15 08:00:00', '2024-02-17 15:00:00'),
(10, '2024-02-20 14:00:00', 'processing', 10, 737.97, 40.00, 55.84, 0.00, 'web', NULL, NULL);

-- =============================================================================
-- ORDER ITEMS
-- =============================================================================
INSERT INTO order_items (order_id, product_id, quantity, unit_price, discount_amount, line_total) VALUES
-- Order 1
(1, 1, 2, 999.99, 50.00, 1949.98),
(1, 13, 1, 16.99, 0.00, 16.99),
-- Order 2
(2, 2, 1, 899.99, 30.00, 869.99),
(2, 5, 3, 399.99, 0.00, 1199.97),
-- Order 3
(3, 3, 1, 2499.99, 0.00, 2499.99),
-- Order 4
(4, 7, 2, 159.99, 20.00, 299.98),
-- Order 5
(5, 13, 1, 16.99, 0.00, 16.99),
-- Order 6
(6, 1, 1, 999.99, 100.00, 899.99),
-- Order 7
(7, 11, 1, 89.99, 0.00, 89.99),
-- Order 8
(8, 4, 1, 1899.99, 0.00, 1899.99),
-- Order 9
(9, 5, 1, 399.99, 0.00, 399.99),
-- Order 10
(10, 7, 2, 159.99, 20.00, 299.98),
(10, 9, 2, 78.99, 10.00, 147.98),
(10, 14, 2, 18.99, 10.00, 27.98);

-- =============================================================================
-- PAYMENTS
-- =============================================================================
INSERT INTO payments (order_id, payment_date, payment_method, payment_status, amount, transaction_id, card_last_four) VALUES
(1, '2024-01-15 14:32:00', 'credit_card', 'completed', 2149.98, 'txn_001_abc123', '4532'),
(2, '2024-01-16 10:17:00', 'paypal', 'completed', 1329.97, 'txn_002_def456', NULL),
(3, '2024-01-18 16:47:00', 'credit_card', 'completed', 2499.99, 'txn_003_ghi789', '5412'),
(4, '2024-01-20 11:22:00', 'debit_card', 'completed', 339.98, 'txn_004_jkl012', '6011'),
(5, '2024-01-22 09:32:00', 'credit_card', 'completed', 16.99, 'txn_005_mno345', '4916'),
(6, '2024-02-01 13:17:00', 'credit_card', 'completed', 999.99, 'txn_006_pqr678', '4532'),
(7, '2024-02-05 15:47:00', 'credit_card', 'refunded', 89.99, 'txn_007_stu901', '5412'),
(8, '2024-02-10 10:02:00', 'bank_transfer', 'completed', 1899.99, 'txn_008_vwx234', NULL),
(9, '2024-02-14 12:32:00', 'credit_card', 'completed', 399.99, 'txn_009_yza567', '4716'),
(10, '2024-02-20 14:02:00', 'paypal', 'pending', 737.97, 'txn_010_bcd890', NULL);

-- =============================================================================
-- REVIEWS
-- =============================================================================
INSERT INTO reviews (product_id, customer_id, order_id, rating, review_title, review_text, review_date, is_verified_purchase, helpful_count) VALUES
(1, 1, 1, 5, 'Amazing phone!', 'The iPhone 15 Pro exceeded my expectations. Camera quality is outstanding.', '2024-01-20 10:00:00', true, 15),
(2, 2, 2, 4, 'Great Android flagship', 'Samsung Galaxy S24 is fantastic, but battery life could be better.', '2024-01-22 14:30:00', true, 8),
(3, 3, 3, 5, 'Best laptop for professionals', 'MacBook Pro is incredibly fast and the display is gorgeous.', '2024-01-25 16:00:00', true, 22),
(5, 2, 2, 5, 'Excellent noise cancellation', 'These headphones are worth every penny. Sound quality is superb.', '2024-01-23 11:00:00', true, 12),
(13, 5, 5, 5, 'Great read!', 'The Midnight Library is a thought-provoking and emotional journey.', '2024-01-28 20:00:00', true, 5),
(1, 6, 6, 4, 'Solid upgrade', 'Good phone, but not a huge leap from iPhone 14 Pro.', '2024-02-07 15:30:00', true, 6),
(4, 8, 8, 5, 'Perfect for work', 'Dell XPS 15 handles everything I throw at it. Highly recommend.', '2024-02-16 18:00:00', true, 9),
(5, 9, 9, 5, 'Best headphones I''ve owned', 'Sony WH-1000XM5 are comfortable and sound incredible.', '2024-02-19 12:00:00', true, 11);
