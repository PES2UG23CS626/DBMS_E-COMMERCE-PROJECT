-- =========================================
-- E-COMMERCE DATABASE (FINAL IMPLEMENTATION)
-- Tables + Sample Data + Procedures + Functions + Triggers
-- =========================================

DROP DATABASE IF EXISTS e_commerce_db;
CREATE DATABASE e_commerce_db;
USE e_commerce_db;

-- 1. Customer Table
CREATE TABLE Customer (
    Customer_id INT PRIMARY KEY AUTO_INCREMENT,
    f_name VARCHAR(50) NOT NULL,
    l_name VARCHAR(50) NOT NULL,
    Email VARCHAR(100) NOT NULL UNIQUE,
    DOB DATE,
    StreetName VARCHAR(100),
    City VARCHAR(50),
    DoorNo VARCHAR(20),
    Pincode VARCHAR(10)
);

-- 2. Phone Table
CREATE TABLE phone (
    Customer_id INT,
    phone_no VARCHAR(15) NOT NULL,
    PRIMARY KEY (Customer_id, phone_no),
    FOREIGN KEY (Customer_id) REFERENCES Customer(Customer_id)
        ON DELETE CASCADE
        ON UPDATE CASCADE
);

-- 3. Product Table
CREATE TABLE Product (
    Product_id INT PRIMARY KEY AUTO_INCREMENT,
    ProductName VARCHAR(100) NOT NULL,
    MRP DECIMAL(10, 2) NOT NULL,
    Stock INT NOT NULL
);

-- 4. Cart Table
CREATE TABLE Cart (
    Cart_id INT PRIMARY KEY AUTO_INCREMENT,
    Customer_id INT,
    FOREIGN KEY (Customer_id) REFERENCES Customer(Customer_id)
        ON DELETE SET NULL
        ON UPDATE CASCADE
);

-- 5. CartItem Table
CREATE TABLE CartItem (
    Cart_id INT,
    Product_id INT,
    Quantity INT NOT NULL DEFAULT 1,
    PRIMARY KEY (Cart_id, Product_id),
    FOREIGN KEY (Cart_id) REFERENCES Cart(Cart_id)
        ON DELETE CASCADE
        ON UPDATE CASCADE,
    FOREIGN KEY (Product_id) REFERENCES Product(Product_id)
        ON DELETE CASCADE
        ON UPDATE CASCADE
);

-- 6. Order Table
CREATE TABLE `Order` (
    Order_id INT PRIMARY KEY AUTO_INCREMENT,
    Customer_id INT,
    OrderDate DATE NOT NULL,
    ShippingDate DATE,
    FOREIGN KEY (Customer_id) REFERENCES Customer(Customer_id)
        ON DELETE SET NULL
        ON UPDATE CASCADE
);

-- 7. OrderItem Table
CREATE TABLE OrderItem (
    Order_id INT,
    Product_id INT,
    Quantity INT NOT NULL,
    PriceAtPurchase DECIMAL(10, 2) NOT NULL,
    PRIMARY KEY (Order_id, Product_id),
    FOREIGN KEY (Order_id) REFERENCES `Order`(Order_id)
        ON DELETE CASCADE
        ON UPDATE CASCADE,
    FOREIGN KEY (Product_id) REFERENCES Product(Product_id)
        ON DELETE RESTRICT
        ON UPDATE CASCADE
);

-- 8. Payment Table
CREATE TABLE Payment (
    Payment_id INT PRIMARY KEY AUTO_INCREMENT,
    order_id INT,
    paymentMode VARCHAR(50) NOT NULL,
    DateOfPayment DATE NOT NULL,
    Amount DECIMAL(12, 2) NOT NULL,
    FOREIGN KEY (order_id) REFERENCES `Order`(Order_id)
        ON DELETE RESTRICT
        ON UPDATE CASCADE
);

-- 9. Review Table
CREATE TABLE Review (
    Review_id INT PRIMARY KEY AUTO_INCREMENT,
    Customer_id INT,
    Product_id INT,
    Description TEXT,
    Rating INT CHECK (Rating >= 1 AND Rating <= 5),
    FOREIGN KEY (Customer_id) REFERENCES Customer(Customer_id)
        ON DELETE SET NULL
        ON UPDATE CASCADE,
    FOREIGN KEY (Product_id) REFERENCES Product(Product_id)
        ON DELETE CASCADE
        ON UPDATE CASCADE
);

-- =========================================
-- INSERT SAMPLE DATA
-- =========================================

INSERT INTO Customer (f_name, l_name, Email, DOB, StreetName, City, DoorNo, Pincode) VALUES
('Priya', 'Sharma', 'priya.sharma@example.com', '1995-03-15', 'MG Road', 'Bengaluru', '12A', '560001'),
('Rohan', 'Verma', 'rohan.v@example.com', '1992-08-22', 'Koramangala 4th Block', 'Bengaluru', '34/5', '560034'),
('Anjali', 'Patel', 'anjali.p@email.com', '1998-11-01', 'Indiranagar 100ft Road', 'Bengaluru', '101', '560038'),
('Vikram', 'Singh', 'vikram.singh@example.com', '1989-05-30', 'Jayanagar', 'Bengaluru', '212', '560011'),
('Sneha', 'Gupta', 'sneha.g@email.com', '2000-01-20', 'Whitefield', 'Bengaluru', 'C-404', '560066');

INSERT INTO phone (Customer_id, phone_no) VALUES
(1, '9876543210'),
(2, '9888777666'),
(2, '8123456789'),
(3, '9112233445'),
(4, '9555666777'),
(5, '9333222111');

INSERT INTO Product (ProductName, MRP, Stock) VALUES
('Wireless Mouse', 1200.00, 150),
('Mechanical Keyboard', 4500.00, 75),
('4K Monitor 27-inch', 25000.00, 40),
('USB-C Hub', 2500.00, 120),
('"The Alchemist" by Paulo Coelho', 350.50, 200),
('Yoga Mat', 900.00, 180),
('Bluetooth Speaker', 3500.00, 90),
('Cotton T-Shirt (Large)', 799.00, 300),
('Running Shoes (Size 9)', 3200.00, 110),
('Espresso Coffee Beans 250g', 450.00, 80),
('Smartphone Stand', 499.00, 250),
('Laptop Sleeve 15-inch', 1100.00, 130);

INSERT INTO Cart (Customer_id) VALUES (1),(2),(3),(4),(5);

INSERT INTO CartItem (Cart_id, Product_id, Quantity) VALUES
(1, 1, 1),
(1, 5, 2),
(3, 7, 1);

INSERT INTO `Order` (Customer_id, OrderDate, ShippingDate) VALUES
(1, '2025-10-05', '2025-10-07'),
(2, '2025-10-06', '2025-10-08'),
(4, '2025-10-08', NULL);

INSERT INTO OrderItem (Order_id, Product_id, Quantity, PriceAtPurchase) VALUES
(1, 3, 1, 25000.00),
(1, 4, 1, 2500.00),
(2, 8, 2, 799.00),
(2, 9, 1, 3200.00),
(3, 5, 1, 350.50),
(3, 10, 2, 450.00);

INSERT INTO Payment (order_id, paymentMode, DateOfPayment, Amount) VALUES
(1, 'Credit Card', '2025-10-05', 27500.00),
(2, 'UPI', '2025-10-06', 4798.00),
(3, 'Net Banking', '2025-10-08', 1250.50);

INSERT INTO Review (Customer_id, Product_id, Description, Rating) VALUES
(1, 3, 'Amazing display quality, perfect for my work setup!', 5),
(2, 8, 'The T-shirt is comfortable but the color faded slightly after one wash.', 3),
(1, 4, 'Very useful hub with all the ports I need. Build quality is solid.', 4);

-- =========================================
-- PROCEDURES, FUNCTIONS & TRIGGERS
-- =========================================
DELIMITER $$

-- 1️⃣ Procedure: AddToCart
CREATE PROCEDURE AddToCart(
    IN p_cart_id INT,
    IN p_product_id INT,
    IN p_quantity INT
)
BEGIN
    DECLARE existing_qty INT;

    SELECT Quantity INTO existing_qty
    FROM CartItem
    WHERE Cart_id = p_cart_id AND Product_id = p_product_id;

    IF existing_qty IS NULL THEN
        INSERT INTO CartItem (Cart_id, Product_id, Quantity)
        VALUES (p_cart_id, p_product_id, p_quantity);
    ELSE
        UPDATE CartItem
        SET Quantity = Quantity + p_quantity
        WHERE Cart_id = p_cart_id AND Product_id = p_product_id;
    END IF;
END $$

-- 2️⃣ Function: GetOrderTotal
CREATE FUNCTION GetOrderTotal(p_order_id INT)
RETURNS DECIMAL(12,2)
DETERMINISTIC
BEGIN
    DECLARE total DECIMAL(12,2);
    SELECT SUM(Quantity * PriceAtPurchase)
    INTO total
    FROM OrderItem
    WHERE Order_id = p_order_id;
    RETURN IFNULL(total, 0.00);
END $$

-- 3️⃣ Function: GetProductStockStatus
CREATE FUNCTION GetProductStockStatus(p_product_id INT)
RETURNS VARCHAR(20)
DETERMINISTIC
BEGIN
    DECLARE stock_count INT;
    DECLARE status VARCHAR(20);

    SELECT Stock INTO stock_count FROM Product WHERE Product_id = p_product_id;

    IF stock_count = 0 THEN
        SET status = 'Out of Stock';
    ELSEIF stock_count < 10 THEN
        SET status = 'Low Stock';
    ELSE
        SET status = 'In Stock';
    END IF;

    RETURN status;
END $$

-- 4️⃣ Trigger: AfterInsert_OrderItem
CREATE TRIGGER AfterInsert_OrderItem
AFTER INSERT ON OrderItem
FOR EACH ROW
BEGIN
    UPDATE Product
    SET Stock = Stock - NEW.Quantity
    WHERE Product_id = NEW.Product_id;
END $$

-- 5️⃣ Trigger: AfterDelete_OrderItem
CREATE TRIGGER AfterDelete_OrderItem
AFTER DELETE ON OrderItem
FOR EACH ROW
BEGIN
    UPDATE Product
    SET Stock = Stock + OLD.Quantity
    WHERE Product_id = OLD.Product_id;
END $$

DELIMITER ;

-- ========================================================
-- ============== REVIEW 4 ADDITIONS START ==============
-- ========================================================

-- ========================================================
-- SECTION 1: USER CREATION & PRIVILEGES (FOR REVIEW 4)
-- Fulfills rubric requirement: "Users Creation/Varied Privileges" 
-- ========================================================

-- Create two roles: one for admins, one for customers
CREATE ROLE IF NOT EXISTS 'admin_role', 'customer_role';

-- Grant all privileges on the database to the admin role
GRANT ALL PRIVILEGES ON e_commerce_db.* TO 'admin_role';

-- Grant limited, "varied" privileges to the customer role
-- Customers can't drop tables, but they can select products and place orders.
GRANT SELECT ON e_commerce_db.Product TO 'customer_role';
GRANT SELECT, INSERT ON e_commerce_db.Review TO 'customer_role';
GRANT SELECT ON e_commerce_db.Cart TO 'customer_role';
GRANT SELECT, INSERT, UPDATE, DELETE ON e_commerce_db.CartItem TO 'customer_role';
GRANT SELECT, INSERT ON e_commerce_db.`Order` TO 'customer_role';
GRANT SELECT, INSERT ON e_commerce_db.OrderItem TO 'customer_role';
GRANT SELECT, INSERT ON e_commerce_db.Payment TO 'customer_role';

-- Grant permission to use the procedures/functions
GRANT EXECUTE ON PROCEDURE e_commerce_db.AddToCart TO 'customer_role';
GRANT EXECUTE ON FUNCTION e_commerce_db.GetOrderTotal TO 'customer_role';
GRANT EXECUTE ON FUNCTION e_commerce_db.GetProductStockStatus TO 'customer_role';

-- Create two example users and assign them the roles
CREATE USER IF NOT EXISTS 'admin_user'@'localhost' IDENTIFIED BY 'admin_pass123';
CREATE USER IF NOT EXISTS 'customer_user'@'localhost' IDENTIFIED BY 'customer_pass456';

GRANT 'admin_role' TO 'admin_user'@'localhost';
GRANT 'customer_role' TO 'customer_user'@'localhost';

-- Make these roles the default for the users
SET DEFAULT ROLE 'admin_role' TO 'admin_user'@'localhost';
SET DEFAULT ROLE 'customer_role' TO 'customer_user'@'localhost';

FLUSH PRIVILEGES;

-- ========================================================
-- SECTION 2: COMPLEX QUERIES (FOR REVIEW 4)
-- Fulfills rubric requirement: "Queries based on Application functionality" 
-- ========================================================

-- ---------------------------------------
-- A. AGGREGATE QUERY (with JOIN)
-- ---------------------------------------
-- Purpose: Get the total sales revenue and total units sold for each product.
-- Demonstrates: Aggregate (SUM, COUNT), Join (Product, OrderItem), Group By
-- ---------------------------------------
SELECT
    p.ProductName,
    SUM(oi.Quantity * oi.PriceAtPurchase) AS TotalRevenue,
    SUM(oi.Quantity) AS TotalUnitsSold
FROM OrderItem oi
JOIN Product p ON oi.Product_id = p.Product_id
GROUP BY p.ProductName
ORDER BY TotalRevenue DESC;


-- ---------------------------------------
-- B. JOIN QUERY (Multiple Tables)
-- ---------------------------------------
-- Purpose: Find all reviews, showing the customer's name and the product's name.
-- Demonstrates: Join (3 tables: Review, Customer, Product)
-- ---------------------------------------
SELECT
    CONCAT(c.f_name, ' ', c.l_name) AS CustomerName,
    p.ProductName,
    r.Rating,
    r.Description
FROM Review r
JOIN Customer c ON r.Customer_id = c.Customer_id
JOIN Product p ON r.Product_id = p.Product_id
WHERE r.Rating > 3;


-- ---------------------------------------
-- C. NESTED QUERY (Subquery in WHERE clause)
-- ---------------------------------------
-- Purpose: Find all customers who have *not* placed any orders yet.
-- Demonstrates: Nested Query (Subquery)
-- ---------------------------------------
SELECT
    Customer_id,
    f_name,
    l_name,
    Email
FROM Customer
WHERE Customer_id NOT IN (
    SELECT DISTINCT Customer_id
    FROM `Order`
    WHERE Customer_id IS NOT NULL
);

-- ---------------------------------------
-- D. COMPLEX QUERY (Using your Function)
-- ---------------------------------------
-- Purpose: Get the total amount for every order, calculated by the GetOrderTotal function.
-- Demonstrates: Using a custom function in a query.
-- ---------------------------------------
SELECT
    Order_id,
    (SELECT CONCAT(f_name, ' ', l_name) FROM Customer WHERE Customer_id = o.Customer_id) AS CustomerName,
    OrderDate,
    GetOrderTotal(Order_id) AS CalculatedTotal
FROM `Order` o;

-- ========================================================
-- ============== REVIEW 4 ADDITIONS END ================
-- ========================================================