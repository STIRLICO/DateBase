--вершины
CREATE TABLE ClientNode (
    ClientID    INT,
    FullName    NVARCHAR(60),
    Passport    NVARCHAR(100),
    Adress      NVARCHAR(100),
    PhoneNumber BIGINT,
    Comment     NVARCHAR(20)
) AS NODE

CREATE TABLE DealNode (
    DealID               INT,
    AmountRepaidDebt     MONEY,
    CommissionPercentage MONEY,
    DealDate             DATE,
    Payout               MONEY,
    RepaymentDate        DATE
) AS NODE

CREATE TABLE ItemNode (
    ItemID        INT,
    ItemType      NVARCHAR(60),
    ItemCondition NVARCHAR(60),
    ItemPrice     MONEY,
    IsRedeemed    BIT
) AS NODE

CREATE TABLE PaymentNode (
    PaymentID   INT,
    Total       MONEY,
    PaymentDate DATE
) AS NODE

CREATE TABLE SaleNode (
    SaleID    INT,
    SalePrice MONEY,
    SaleDate  DATE
) AS NODE

CREATE TABLE MaterialNode (
    MaterialID   INT,
    MaterialName NVARCHAR(60)
) AS NODE
GO

--рёбра
CREATE TABLE ClientHasDeal  AS EDGE;
CREATE TABLE DealHasItem    AS EDGE;
CREATE TABLE DealHasPayment AS EDGE;
CREATE TABLE ItemSoldInSale AS EDGE;
CREATE TABLE ItemHasMaterial AS EDGE;
GO

INSERT INTO ClientNode (ClientID, FullName, Passport, Adress, PhoneNumber, Comment)
SELECT ID, FullName, Passport, Adress, PhoneNumber, Comment FROM Clients

INSERT INTO DealNode (DealID, AmountRepaidDebt, CommissionPercentage, DealDate, Payout, RepaymentDate)
SELECT ID, AmountRepaidDebt, CommissionPercentage, DealDate, Payout, RepaymentDate FROM Deals;

INSERT INTO ItemNode (ItemID, ItemType, ItemCondition, ItemPrice, IsRedeemed)
SELECT ID, ItemType, ItemСondition, ItemPrice, IsRedeemed FROM Items

INSERT INTO PaymentNode (PaymentID, Total, PaymentDate)
SELECT ID, Total, PaymentDate FROM Payments

INSERT INTO SaleNode (SaleID, SalePrice, SaleDate)
SELECT ID, SalePrice, SaleDate FROM Sales

INSERT INTO MaterialNode (MaterialID, MaterialName)
SELECT ID, MaterialName FROM Materials
GO

--заполнение рёбер
--Клиент - Договор
INSERT INTO ClientHasDeal ($from_id, $to_id)
SELECT c.$node_id, d.$node_id
FROM ClientNode c
JOIN Deals dl ON dl.ClientID = c.ClientID
JOIN DealNode d ON d.DealID = dl.ID

--Договор - Товар
INSERT INTO DealHasItem ($from_id, $to_id)
SELECT d.$node_id, i.$node_id
FROM DealNode d
JOIN Items it ON it.DealID = d.DealID
JOIN ItemNode i ON i.ItemID = it.ID

--Договор - Платёж
INSERT INTO DealHasPayment ($from_id, $to_id)
SELECT d.$node_id, p.$node_id
FROM DealNode d
JOIN Payments pay ON pay.DealID = d.DealID
JOIN PaymentNode p ON p.PaymentID = pay.ID

--Товар - Продажа
INSERT INTO ItemSoldInSale ($from_id, $to_id)
SELECT i.$node_id, s.$node_id
FROM ItemNode i
JOIN Items it ON it.ID = i.ItemID
JOIN Sales sa ON sa.ID = it.SaleID
JOIN SaleNode s ON s.SaleID = sa.ID

--Товар - Материал
INSERT INTO ItemHasMaterial ($from_id, $to_id)
SELECT i.$node_id, m.$node_id
FROM ItemNode i
JOIN MaterialLists ml ON ml.ItemID = i.ItemID
JOIN MaterialNode m ON m.MaterialID = ml.MaterialID
GO



--a)
--r
SELECT I.ID, I.ItemType, I.ItemСondition, I.ItemPrice
FROM Items I
JOIN Deals D ON I.DealID = D.ID
WHERE CURRENT_DATE > D.RepaymentDate
  AND D.AmountRepaidDebt < D.Payout * (1 + D.CommissionPercentage / 100)
  AND I.SaleID IS NULL

--g
SELECT i.ItemID, i.ItemType, i.ItemCondition, i.ItemPrice
FROM ItemNode i, DealNode d, DealHasItem e
WHERE MATCH(d-(e)->i)
  AND CURRENT_DATE > d.RepaymentDate
  AND d.AmountRepaidDebt < d.Payout * (1 + d.CommissionPercentage / 100)
  AND NOT EXISTS (SELECT 1 FROM ItemSoldInSale s WHERE s.$from_id = i.$node_id)

--b)
--r
SELECT D.DealDate, I.ItemType, COUNT(I.ID) AS [Количество]
FROM Items I
JOIN Deals D ON I.DealID = D.ID
WHERE CURRENT_DATE < D.RepaymentDate
  AND D.AmountRepaidDebt < D.Payout * (1 + D.CommissionPercentage / 100)
  AND I.SaleID IS NULL
GROUP BY I.ItemType, D.DealDate

--g
SELECT d.DealDate, i.ItemType, COUNT(*) AS [Количество]
FROM ItemNode i, DealNode d, DealHasItem e
WHERE MATCH(d-(e)->i)
  AND CURRENT_DATE < d.RepaymentDate
  AND d.AmountRepaidDebt < d.Payout * (1 + d.CommissionPercentage / 100)
  AND NOT EXISTS (SELECT 1 FROM ItemSoldInSale s WHERE s.$from_id = i.$node_id)
GROUP BY d.DealDate, i.ItemType


--c)
--r
WITH DealTotals AS (
    SELECT DealID, SUM(ItemPrice) AS TotalDealPrice FROM Items GROUP BY DealID
)
SELECT I.ItemType,
       SUM(P.Total * (D.CommissionPercentage / (100.0 + D.CommissionPercentage))
           * (I.ItemPrice * 1.0 / DT.TotalDealPrice)) AS [Выручка]
FROM Payments P
JOIN Deals D ON P.DealID = D.ID
JOIN Items I ON D.ID = I.DealID
JOIN DealTotals DT ON D.ID = DT.DealID
WHERE YEAR(P.PaymentDate) = YEAR(CURRENT_DATE)
GROUP BY I.ItemType
ORDER BY [Выручка] DESC

--g
WITH DealTotals AS (
    SELECT d.DealID, SUM(i.ItemPrice) AS TotalDealPrice
    FROM ItemNode i, DealNode d, DealHasItem e
    WHERE MATCH(d-(e)->i)
    GROUP BY d.DealID
)
SELECT i.ItemType,
       SUM(p.Total * (d.CommissionPercentage / (100.0 + d.CommissionPercentage))
           * (i.ItemPrice * 1.0 / DT.TotalDealPrice)) AS [Выручка]
FROM PaymentNode p, DealNode d, DealHasPayment e1,
     ItemNode i, DealHasItem e2, DealTotals DT
WHERE MATCH(d-(e1)->p)
  AND MATCH(d-(e2)->i)
  AND d.DealID = DT.DealID
  AND YEAR(p.PaymentDate) = YEAR(CURRENT_DATE)
GROUP BY i.ItemType
ORDER BY [Выручка] DESC

--d)
--r
SELECT C.ID, C.FullName
FROM Clients C
JOIN Deals D ON D.ClientID = C.ID
WHERE CURRENT_DATE > D.RepaymentDate
  AND D.AmountRepaidDebt < D.Payout * (1 + D.CommissionPercentage / 100)

--g
SELECT c.ClientID, c.FullName
FROM ClientNode c, DealNode d, ClientHasDeal e
WHERE MATCH(c-(e)->d)
  AND CURRENT_DATE > d.RepaymentDate
  AND d.AmountRepaidDebt < d.Payout * (1 + d.CommissionPercentage / 100)


--e)
--r
SELECT C.ID, C.FullName, C.PhoneNumber, COUNT(D.ID) AS [Всего]
FROM Clients C
JOIN Deals D ON C.ID = D.ClientID
GROUP BY C.ID, C.FullName, C.PhoneNumber
HAVING COUNT(D.ID) >= 2
   AND SUM(CASE WHEN D.AmountRepaidDebt < D.Payout * (1 + D.CommissionPercentage / 100.0)
                THEN 1 ELSE 0 END) = 0

--g
SELECT c.ClientID, c.FullName, c.PhoneNumber, COUNT(*) AS [Всего]
FROM ClientNode c, DealNode d, ClientHasDeal e
WHERE MATCH(c-(e)->d)
GROUP BY c.ClientID, c.FullName, c.PhoneNumber
HAVING COUNT(*) >= 2
   AND SUM(CASE WHEN d.AmountRepaidDebt < d.Payout * (1 + d.CommissionPercentage / 100.0)
                THEN 1 ELSE 0 END) = 0

