/* Lab 2, CHIA-HSUAN, HU (chihu824) and CHUN-WU, LIU (chuli964) */

/* Question 1:
 List all employees, i.e., all tuples in the jbemployee relation.  */
SELECT* FROM jbemployee;
/*
| id   | name               | salary | manager | birthyear | startyear |
|------|--------------------|--------|---------|-----------|-----------|
| 10   | Ross, Stanley      | 15908  | 199     | 1927      | 1945      |
| 13   | Edwards, Peter     | 9000   | 199     | 1928      | 1958      |
| 26   | Thompson, Bob      | 13000  | 199     | 1930      | 1970      |
| 32   | Smythe, Carol      | 9050   | 199     | 1929      | 1967      |
| 33   | Hayes, Evelyn      | 10100  | 199     | 1931      | 1963      |
| 55   | James, Mary        | 12000  | 199     | 1920      | 1969      |
| 98   | Williams, Judy     | 9000   | 199     | 1935      | 1969      |
| 129  | Thomas, Tom        | 10000  | 199     | 1941      | 1962      |
| 157  | Jones, Tim         | 12000  | 199     | 1940      | 1960      |
| 430  | Brunet, Paul C.    | 17674  | 129     | 1938      | 1959      |
| 994  | Iwano, Masahiro    | 15641  | 129     | 1944      | 1970      |
| 1523 | Zugnoni, Arthur A. | 19868  | 129     | 1928      | 1949      |
| 1639 | Choy, Wanda        | 11160  | 55      | 1947      | 1970      |
| 5119 | Bono, Sonny        | 13621  | 55      | 1939      | 1963      |
| 1110 | Smith, Paul        | 6000   | 33      | 1952      | 1973      |
| 5219 | Schwarz, Jason B.  | 13374  | 33      | 1944      | 1959      |
| 35   | Evans, Michael     | 5000   | 32      | 1952      | 1974      |
| 4901 | Bailey, Chas M.    | 8377   | 32      | 1956      | 1975      |
| 37   | Raveen, Lemont     | 11985  | 26      | 1950      | 1974      |
| 843  | Schmidt, Herman    | 11204  | 26      | 1936      | 1956      |
| 2398 | Wallace, Maggie J. | 7880   | 26      | 1940      | 1959      |
| 1330 | Onstad, Richard    | 8779   | 13      | 1952      | 1971      |
| 215  | Collins, Joanne    | 7000   | 10      | 1950      | 1971      |
| 11   | Ross, Stuart       | 12067  |         | 1931      | 1932      |
| 199  | Bullock, J.D.      | 27000  |         | 1920      | 1920      | */

/* Question 2:
List the name of all departments in alphabetical order. */
SELECT name FROM jbdept ORDER BY name ASC;
/*
| name             |
|------------------|
| Bargain          |
| Book             |
| Candy            |
| Children's       |
| Children's       |
| Furniture        |
| Giftwrap         |
| Jewelry          |
| Junior Miss      |
| Junior's         |
| Linens           |
| Major Appliances |
| Men's            |
| Sportswear       |
| Stationary       |
| Toys             |
| Women's          |
| Women's          |
| Women's          | */

/* Question 3:
What parts are not in store? Note that such parts have the value 0 (zero)
for the qoh attribute (qoh = quantity on hand). */
SELECT name FROM jbparts WHERE qoh=0;
/* 
| name              |
|-------------------|
| card reader       |
| card punch        |
| paper tape reader |
| paper tape punch  | */

/* Question 4:
List all employees who have a salary between 9000 (included) and
10000 (included) */
SELECT name FROM jbemployee WHERE salary BETWEEN 9000 AND 10000;
/*
| name           |
|----------------|
| Edwards, Peter |
| Smythe, Carol  |
| Williams, Judy |
| Thomas, Tom    | */

/* Question 5:
List all employees together with the age they had when they started
working? */
SELECT name, (startyear-birthyear) AS age FROM jbemployee;
/*
| name               | age |
|--------------------|-----|
| Ross, Stanley      | 18  |
| Ross, Stuart       | 1   |
| Edwards, Peter     | 30  |
| Thompson, Bob      | 40  |
| Smythe, Carol      | 38  |
| Hayes, Evelyn      | 32  |
| Evans, Michael     | 22  |
| Raveen, Lemont     | 24  |
| James, Mary        | 49  |
| Williams, Judy     | 34  |
| Thomas, Tom        | 21  |
| Jones, Tim         | 20  |
| Bullock, J.D.      | 0   |
| Collins, Joanne    | 21  |
| Brunet, Paul C.    | 21  |
| Schmidt, Herman    | 20  |
| Iwano, Masahiro    | 26  |
| Smith, Paul        | 21  |
| Onstad, Richard    | 19  |
| Zugnoni, Arthur A. | 21  |
| Choy, Wanda        | 23  |
| Wallace, Maggie J. | 19  |
| Bailey, Chas M.    | 19  |
| Bono, Sonny        | 24  |
| Schwarz, Jason B.  | 15  | */

/* Question 6:
List all employees who have a last name ending with “son”. */
SELECT name FROM jbemployee WHERE name LIKE '%son,%';
/*
| name               |
|--------------------|
| Thompson, Bob      | */

/* Question 7:
 Which items have been delivered by a supplier
called Fisher-Price? Formulate this query by using a subquery in the
WHERE clause. */
SELECT name FROM jbitem
WHERE supplier = ( SELECT id FROM jbsupplier WHERE name='Fisher-Price');
/* 
| name            |
|-----------------|
| Maze            |
| The 'Feel' Book |
| Squeeze Ball    | */

/* Question 8:
Formulate the same query as above, but without a subquery. */
SELECT jbitem.name FROM jbitem 
INNER JOIN jbsupplier ON jbitem.supplier = jbsupplier.id 
WHERE jbsupplier.name = 'Fisher-Price';
/* 
| name            |
|-----------------|
| Maze            |
| The 'Feel' Book |
| Squeeze Ball    | */

/* Question 9:
List all cities that have suppliers located in them. Formulate this query
using a subquery in the WHERE clause */
SELECT name FROM jbcity
WHERE id IN (SELECT city FROM jbsupplier);
/* 
| name           |
|----------------|
| Amherst        |
| Boston         |
| New York       |
| White Plains   |
| Hickville      |
| Atlanta        |
| Madison        |
| Paxton         |
| Dallas         |
| Denver         |
| Salt Lake City |
| Los Angeles    |
| San Diego      |
| San Francisco  |
| Seattle        | */

/* Question 10:
What is the name and the color of the parts that are heavier than a card
reader? Formulate this query using a subquery in the WHERE clause. */
SELECT name, color FROM jbparts 
WHERE weight > (SELECT weight FROM jbparts WHERE name= 'card reader');
/*
| name         | color  |
|--------------|--------|
| disk drive   | black  |
| tape drive   | black  |
| line printer | yellow |
| card punch   | gray   | */

/* Question 11:
 Formulate the same query as above, but without a subquery. */
 SELECT p1.name, p1.color FROM jbparts AS p1
 INNER JOIN jbparts AS p2 ON p2.name = 'card reader'
 WHERE p1.weight > p2.weight;
/*
| name         | color  |
|--------------|--------|
| disk drive   | black  |
| tape drive   | black  |
| line printer | yellow |
| card punch   | gray   | */

/* Question 12:
What is the average weight of all black parts? */
SELECT avg(weight) FROM jbparts WHERE color = 'black';
/*
| avg(weight)  |
|--------------|
| 347.2500     | */

/* Question 13:
For every supplier in Massachusetts (“Mass”), retrieve the name and the
total weight of all parts that the supplier has delivered? */
SELECT sr.name, sum(p.weight*s.quan) FROM jbsupplier AS sr
INNER JOIN jbcity AS c ON c.id = sr.city
INNER JOIN jbsupply AS s ON sr.id = s.supplier
INNER JOIN jbparts AS p ON p.id = s. part
WHERE c.state='Mass'
GROUP BY sr.name;
/*
| name         | sum(p.weight*s.quan) |
|--------------|----------------------|
| DEC          | 3120                 |
| Fisher-Price | 1135000              | */

/* Question 14:
Create a new relation with the same attributes as the jbitems relation by
using the CREATE TABLE command where you define every attribute
explicitly (i.e., not as a copy of another table). Then, populate this new
relation with all items that cost less than the average price for all items. */
DROP TABLE IF EXISTS jblowprice;

CREATE TABLE jblowprice(
	id INT,
    name VARCHAR(20),
    dept INT,
    price INT,
    qoh INT,
    supplier INT,
    CONSTRAINT pk_lowp PRIMARY KEY (id),
    CONSTRAINT fk_lowp_dept FOREIGN KEY (dept) REFERENCES jbdept(id),
    CONSTRAINT fk_lowp_supplier FOREIGN KEY (supplier) REFERENCES jbsupplier(id)
);

INSERT INTO jblowprice
SELECT * FROM jbitem
WHERE price < (SELECT AVG(price) FROM jbitem);

SELECT* FROM jblowprice;
/*
| id  | name            | dept | price | qoh  | supplier |
|-----|-----------------|------|-------|------|----------|
| 11  | Wash Cloth      | 1    | 75    | 575  | 213      |
| 19  | Bellbottoms     | 43   | 450   | 600  | 33       |
| 21  | ABC Blocks      | 1    | 198   | 405  | 125      |
| 23  | 1 lb Box        | 10   | 215   | 100  | 42       |
| 25  | 2 lb Box, Mix   | 10   | 450   | 75   | 42       |
| 26  | Earrings        | 14   | 1000  | 20   | 199      |
| 43  | Maze            | 49   | 325   | 200  | 89       |
| 106 | Clock Book      | 49   | 198   | 150  | 125      |
| 107 | The 'Feel' Book | 35   | 225   | 225  | 89       |
| 118 | Towels, Bath    | 26   | 250   | 1000 | 213      |
| 119 | Squeeze Ball    | 49   | 250   | 400  | 89       |
| 120 | Twin Sheet      | 26   | 800   | 750  | 213      |
| 165 | Jean            | 65   | 825   | 500  | 33       |
| 258 | Shirt           | 58   | 650   | 1200 | 33       | */

/* Question 15:
Create a view that contains the items that cost less than the average
price for items. */
CREATE OR REPLACE VIEW jblowpriceview AS SELECT* FROM jbitem WHERE price < (SELECT AVG(price) FROM jbitem);
SELECT* FROM jblowpriceview;
/*
| id  | name            | dept | price | qoh  | supplier |
|-----|-----------------|------|-------|------|----------|
| 11  | Wash Cloth      | 1    | 75    | 575  | 213      |
| 19  | Bellbottoms     | 43   | 450   | 600  | 33       |
| 21  | ABC Blocks      | 1    | 198   | 405  | 125      |
| 23  | 1 lb Box        | 10   | 215   | 100  | 42       |
| 25  | 2 lb Box, Mix   | 10   | 450   | 75   | 42       |
| 26  | Earrings        | 14   | 1000  | 20   | 199      |
| 43  | Maze            | 49   | 325   | 200  | 89       |
| 106 | Clock Book      | 49   | 198   | 150  | 125      |
| 107 | The 'Feel' Book | 35   | 225   | 225  | 89       |
| 118 | Towels, Bath    | 26   | 250   | 1000 | 213      |
| 119 | Squeeze Ball    | 49   | 250   | 400  | 89       |
| 120 | Twin Sheet      | 26   | 800   | 750  | 213      |
| 165 | Jean            | 65   | 825   | 500  | 33       |
| 258 | Shirt           | 58   | 650   | 1200 | 33       | */

/* Question 16:
What is the difference between a table and a view? One is static and the
other is dynamic. Which is which and what do we mean by static
respectively dynamic? */

/* Answer: A table is static. Once data is inserted, it remains unchanged
regardless of updates to the original source table.
A view is dynamic. It stores a query definition. So every time the view is accessed,
it executes the query,ensuring the results always reflect the most current data. */

/* Question 17:
Create a view that calculates the total cost of each debit, by considering
price and quantity of each bought item. (To be used for charging
customer accounts). The view should contain the sale identifier (debit)
and the total cost. In the query that defines the view, capture the join
condition in the WHERE clause. */
CREATE OR REPLACE VIEW totalcostview1 AS
SELECT s.debit, sum(i.price*s.quantity) AS totalcost FROM jbsale AS s, jbitem AS i
WHERE s.item = i.id
GROUP BY s.debit;
SELECT * FROM totalcostview1;
/*
| debit  | totalcost |
|--------|-----------|
| 100581 | 2050      |
| 100582 | 1000      |
| 100586 | 13446     |
| 100592 | 650       |
| 100593 | 430       |
| 100594 | 3295      | */

/* Question 18:
18. Do the same as in the previous point, but now capture the join conditions
in the FROM clause by using only left, right or inner joins. Hence, the
WHERE clause must not contain any join condition in this case. Motivate
why you use type of join you do (left, right or inner), and why this is the
correct one (in contrast to the other types of joins). */
CREATE OR REPLACE VIEW totalcostview2 AS
SELECT debit, sum(price* quantity) AS totalcost FROM jbsale AS s
INNER JOIN jbitem AS i ON s.item = i.id
GROUP BY s.debit;
SELECT * FROM totalcostview2;
/*
Answer: We use an inner join because we need to have both the item and the price for the total cost calculation.
If we use a left join, there might be NULL values for the price if a sale refers to an item 
that doesn't exist in the item table.
If we use a right join, it would include many items that have not been sold at all.
So inner join is the most precise for this purpose.
| debit  | totalcost |
|--------|-----------|
| 100581 | 2050      |
| 100582 | 1000      |
| 100586 | 13446     |
| 100592 | 650       |
| 100593 | 430       |
| 100594 | 3295      | */

/* Question 19:
a) Remove all suppliers in Los Angeles from the jbsupplier table.
b) Explain what you did and why. */

/* 1. Make sale rows disappear automatically when their item is deleted */
ALTER TABLE jbsale
DROP FOREIGN KEY fk_sale_item;

ALTER TABLE jbsale
ADD CONSTRAINT fk_sale_item
FOREIGN KEY (item) REFERENCES jbitem(id)
ON DELETE CASCADE;

/* 2. Make items disappear automatically when their supplier is deleted */
ALTER TABLE jbitem
DROP FOREIGN KEY fk_item_supplier;

ALTER TABLE jbitem
ADD CONSTRAINT fk_item_supplier
FOREIGN KEY (supplier) REFERENCES jbsupplier(id)
ON DELETE CASCADE;

/* 3. Make supply rows disappear automatically when their supplier is deleted */
ALTER TABLE jbsupply
DROP FOREIGN KEY fk_supply_supplier;

ALTER TABLE jbsupply
ADD CONSTRAINT fk_supply_supplier
FOREIGN KEY (supplier) REFERENCES jbsupplier(id)
ON DELETE CASCADE;

/* 4. If jblowprice exists from Q14, it also references jbsupplier */
ALTER TABLE jblowprice
DROP FOREIGN KEY fk_lowp_supplier;

ALTER TABLE jblowprice
ADD CONSTRAINT fk_lowp_supplier
FOREIGN KEY (supplier) REFERENCES jbsupplier(id)
ON DELETE CASCADE;

/* 5. Now delete the Los Angeles supplier */
DELETE FROM jbsupplier
WHERE city = (
    SELECT id
    FROM jbcity
    WHERE name = 'Los Angeles'
);

/*
Question 19b:

Deleting the supplier located in Los Angeles fails at first because that supplier
is referenced by foreign keys from other tables. In particular, the supplier
Koret supplies items such as Earrings and Gold Ring. Some of these items may
also be referenced by sales.

Instead of manually deleting all related tuples, I changed the relevant foreign
key constraints to use ON DELETE CASCADE. This means that when the supplier
tuple is deleted, the DBMS automatically deletes the dependent tuples that
refer to it, while still preserving referential integrity.

After redefining the foreign keys with ON DELETE CASCADE, I only need to
delete the supplier whose city is Los Angeles. I did not use the constants 199
or 900; I retrieved the city id through a subquery using the city name
'Los Angeles'.
*/

/* Question 20
Drop and redefine the jbsale_supply view to also consider suppliers
that have delivered items that have never been sold. */
DROP VIEW IF EXISTS jbsale_supply;

CREATE VIEW jbsale_supply(supplier, item, quantity) AS
SELECT sr.name, i.name, s.quantity 
FROM jbsupplier AS sr
INNER JOIN jbitem AS i ON sr.id = i.supplier
LEFT JOIN jbsale AS s ON i.id = s.item;

SELECT supplier, sum(ifnull(quantity, 0)) AS sum FROM jbsale_supply
GROUP BY supplier;

/*Output:
+--------------+------+
| supplier     | sum  |
+--------------+------+
| Cannon       |    6 |
| Fisher-Price |    0 |
| Levi-Strauss |    1 |
| Playskool    |    2 |
| White Stag   |    4 |
| Whitman's    |    2 |
+--------------+------+
6 rows in set (0.00 sec)
*/