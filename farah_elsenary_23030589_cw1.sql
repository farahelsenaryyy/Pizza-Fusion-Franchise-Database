REM   Script: Farah Elsenary_23030589_CW1.sql
-- STEP: 1.Q#0



DECLARE
  -- ********** Declaration Section **********
  v_name      VARCHAR2(100) := 'Farah Elsenary';
  v_gaf_id    VARCHAR2(100) := '202301727';
  v_uh_id     VARCHAR2(100) := '23030589';
  v_email     VARCHAR2(100) := 'fm23abp@herts.ac.uk';
  v_username  VARCHAR2(100) := 'Farah Elsenary';
  v_show_data BOOLEAN      := TRUE;

BEGIN
  -- ********** Execution Section **********
  IF v_show_data THEN
    DBMS_OUTPUT.PUT_LINE('Student Details:');
    DBMS_OUTPUT.PUT_LINE('------------------------------------');
    DBMS_OUTPUT.PUT_LINE('Name     : ' || v_name);
    DBMS_OUTPUT.PUT_LINE('GAF ID   : ' || v_gaf_id);
    DBMS_OUTPUT.PUT_LINE('UH ID    : ' || v_uh_id);
    DBMS_OUTPUT.PUT_LINE('Email    : ' || v_email);
    DBMS_OUTPUT.PUT_LINE('Username : ' || v_username);
  ELSE
    DBMS_OUTPUT.PUT_LINE('Display option is turned off.');
  END IF;

EXCEPTION
  -- ********** Exception Handling Section **********
  WHEN OTHERS THEN
    DBMS_OUTPUT.PUT_LINE('An unexpected error occurred: ' || SQLERRM);

END;




-- STEP: 2.Q#1



CREATE OR REPLACE VIEW FranchiseView AS
SELECT
    Name,       -- Franchise name
    Address,    -- Street address
    City,       -- City
    State       -- State
FROM
    FRANCHISES;




-- STEP: 3.Q#2



-- Retrieve all data from the FranchiseView
SELECT *
FROM FranchiseView;




-- STEP: 4.Q#3



CREATE OR REPLACE VIEW IngredientAvailability AS
SELECT
    i.name AS ingredient_name, -- Ingredient name
    s.name AS suppliers_name,   -- Supplier name
    s.CERTIFICATION_STATUS -- Certification status
        
FROM
    Suppliers s
     JOIN Supplier_Ingredients si
        ON s.supplier_id = si.supplier_id  -- Match supplier to the ingredient
     JOIN Ingredients i
        ON si.ingredient_id = i.ingredient_id  -- Match ingredient details
WHERE
    s.certification_status = 'Certified'; -- Only include certified suppliers;




-- STEP: 5.Q#4



CREATE OR REPLACE VIEW OrderSummaryView AS
SELECT
    o.order_id,               -- Order ID
    o.status,                 -- Status of the order (Delivered, Shipped, etc.)
    i.name ,                  -- Ingredient name
    od.quantity,              -- Quantity 
    od.unit_price             -- Price Per Order

FROM
    Orders o
     JOIN Order_Details od
        ON o.order_id = od.order_id       
     JOIN Ingredients i
        ON od.ingredient_id = i.ingredient_id;




-- STEP: 6.Q#5



CREATE SEQUENCE ingredient_seq
    START WITH 1000      -- first value to generate
    INCREMENT BY 1       -- increase by 1 each time
    NOCACHE              -- do not store sequence numbers in memory
    NOCYCLE  ;           -- do not restart the sequence after reaching the max value;




-- STEP: 7.Q#6



SELECT ingredient_seq.NEXTVAL  -- NEXTVAL generates the next number in the sequence
FROM dual;                     -- DUAL is a fake table that Oracle gives us so we can run small tests;




-- STEP: 8.Q#7



INSERT INTO ingredients (
    ingredient_id,       -- auto generated ID
    name,                -- ingredient name
    category,            -- ingredient category
    storage_requirements -- storage info
)
VALUES (
    ingredient_seq.NEXTVAL, -- get next ID from sequence
    'Sunflower Oil',        -- ingredient name
    'Oil',                  -- category
    'Dry Storage'           -- storage requirement
);




-- STEP: 9.Q#8



CREATE OR REPLACE TRIGGER OrderAmountCheck
BEFORE INSERT OR UPDATE ON orders
FOR EACH ROW
BEGIN
  -- If total_amount is negative, reset it to 0
  IF :NEW.total_amount < 0 THEN
    :NEW.total_amount := 0;  -- Correct invalid negative values
  END IF;
EXCEPTION
  WHEN OTHERS THEN
    -- Handle any unexpected errors by setting total_amount to 0
    :NEW.total_amount := 0;
END OrderAmountCheck;




-- STEP: 10.Q#9



CREATE OR REPLACE TRIGGER MaxIngredientsPerOrder
BEFORE INSERT ON order_details
FOR EACH ROW
DECLARE
  v_cnt NUMBER;  -- variable to store current ingredient count for the order
BEGIN
  -- count how many ingredients already exist for this order
  SELECT COUNT(*) INTO v_cnt
  FROM order_details
  WHERE order_id = :NEW.order_id;

  -- if 5 or more ingredients, prevent this insert
  IF v_cnt >= 5 THEN
    :NEW.order_id := NULL;  -- invalidate insert by setting order_id to null
  END IF;

EXCEPTION
  WHEN OTHERS THEN
    NULL;  -- ignore any errors
END;




-- STEP: 11.Q#10



CREATE OR REPLACE FUNCTION calculateOrderCost(p_order_id NUMBER) 
RETURN NUMBER 
IS
    v_total NUMBER;  -- stores total cost of the order
BEGIN
    -- calculate sum of (quantity * unit price) for given order
    SELECT SUM(quantity * unit_price)
    INTO v_total
    FROM Order_Details
    WHERE order_id = p_order_id;

    -- if order has no items, set total to 0
    IF v_total IS NULL THEN
        v_total := 0;
    END IF;

    RETURN v_total;  -- return the total cost
END;




-- STEP: 12.Q#11



SELECT 
    order_id,                      -- ID of the order
    calculateOrderCost(order_id) AS total_cost  -- total cost calculated using the function
FROM 
    Orders;




-- STEP: 13.Q#12



CREATE OR REPLACE PROCEDURE PlaceOrder(
    p_order_id      NUMBER,  -- ID for the new order
    p_franchise_id  NUMBER,  -- ID of the franchise placing the order
    p_supplier_id   NUMBER,  -- ID of the supplier
    p_ingredient_id NUMBER   -- ID of the ingredient being ordered
)
IS
    v_count NUMBER;  -- Temporary variable for validation checks
BEGIN
    -- Check if supplier is certified
    SELECT COUNT(*) INTO v_count
    FROM Suppliers
    WHERE supplier_id = p_supplier_id
      AND certification_status = 'Certified';

    -- Exit if supplier is not certified
    IF v_count = 0 THEN
        DBMS_OUTPUT.PUT_LINE('Supplier is not certified.');
        RETURN;
    END IF;

    -- Check if supplier provides the requested ingredient
    SELECT COUNT(*) INTO v_count
    FROM Supplier_Ingredients
    WHERE supplier_id = p_supplier_id
      AND ingredient_id = p_ingredient_id;

    -- Exit if ingredient is not supplied by this supplier
    IF v_count = 0 THEN
        DBMS_OUTPUT.PUT_LINE('Supplier does not supply this ingredient.');
        RETURN;
    END IF;

    -- Insert the new order into Orders table
    INSERT INTO Orders (
        order_id,       -- Order ID
        franchise_id,   -- Franchise placing the order
        supplier_id,    -- Supplier providing the order
        order_date,     -- Current date as order date
        delivery_date,  -- Delivery date (NULL initially)
        total_amount,   -- Total amount (NULL initially)
        status          -- Status of the order
    )
    VALUES (
        p_order_id,
        p_franchise_id,
        p_supplier_id,
        SYSDATE,
        NULL,
        NULL,
        'Placed'
    );

    -- Confirm that order was placed
    DBMS_OUTPUT.PUT_LINE('Order placed successfully.');
END;




-- STEP: 14.Q#13



CREATE INDEX contact_email 
ON Suppliers (email);  -- Creates an index on the email field;




-- STEP: 15.Q#14



CREATE INDEX orders_franchise
ON Orders (franchise_id);  -- Speeds up joins and WHERE filters on franchise_id;




-- STEP: 16.Q#15



CREATE UNIQUE INDEX unique_ingredient_name
ON Ingredients (name);  -- Makes sure no two ingredients have the same name.;




-- STEP: 17.Q#16



CREATE INDEX orders_supplier_date
ON Orders (supplier_id, order_date);  -- Speeds up searches that involve both the supplier and the date.;




-- STEP: 18.Q#17



CREATE OR REPLACE PROCEDURE AddIngredient(
    p_ingredient_id NUMBER,   -- Input: Ingredient ID
    p_name VARCHAR2,          -- Input: Ingredient name
    p_category VARCHAR2,      -- Input: Ingredient category
    p_storage VARCHAR2        -- Input: Storage requirements
)
IS
BEGIN
    -- Insert new ingredient record
    INSERT INTO Ingredients (INGREDIENT_ID, name, category, storage_requirements)
    VALUES (p_ingredient_id, p_name, p_category, p_storage);
    
    -- Show success message
    DBMS_OUTPUT.PUT_LINE('Ingredient added successfully.');
EXCEPTION
    WHEN DUP_VAL_ON_INDEX THEN
        -- Handle duplicate ID error
        DBMS_OUTPUT.PUT_LINE('Ingredient already exists.');
END;




