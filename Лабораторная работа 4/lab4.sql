USE [MSSQL_LABS]
--a) Процедура без параметров, формирующая список товаров, которые не были выкуплены клиентами в сроки, описанные в договор
CREATE OR ALTER PROCEDURE dbo.usp_OverdueItems
AS
BEGIN
SET NOCOUNT ON

SELECT i.ID AS ItemID, i.ItemType, i.ItemСondition, i.ItemPrice, d.ID AS DealID,
d.DealDate, d.RepaymentDate, c.ID AS ClientID, c.FullName AS ClientFullName
FROM Items i
JOIN Deals d ON d.ID = i.DealID
JOIN Clients c ON c.ID = d.ClientID
WHERE i.SaleID IS NULL
AND i.IsRedeemed = 0
AND d.RepaymentDate < CURRENT_DATE
ORDER BY d.RepaymentDate, i.ID
END
GO

INSERT INTO Clients (FullName, Passport, Adress, PhoneNumber)
VALUES (N'Просроченный Тестовый', N'8888 000001', N'г. Тест', 78888880001)


INSERT INTO Deals (CommissionPercentage, DealDate, Payout, RepaymentDate, ClientID)
VALUES (10.50, DATEADD(DAY, -60, CAST(GETDATE() AS DATE)), 5000.00, DATEADD(DAY, -30, CAST(GETDATE() AS DATE)),
(SELECT ID FROM Clients WHERE Passport = N'8888 000001'))

INSERT INTO Items (ItemType, ItemСondition, ItemPrice, DealID, IsRedeemed, SaleID)
VALUES (N'Кольцо', N'Есть царапины', 5000.00, 
(SELECT d.ID FROM Deals d JOIN Clients c ON c.ID = d.ClientID WHERE c.Passport = N'8888 000001'), 0, NULL)
GO

EXEC dbo.usp_OverdueItems
GO

--b) Процедура, на входе получающая ФИО клиента и формирующая список товаров, которые он когда-либо приносил закладывать в ломбард
CREATE OR ALTER PROCEDURE dbo.usp_ItemsByClient
@FullName NVARCHAR(60)
AS
BEGIN
SET NOCOUNT ON

SELECT c.ID AS ClientID, c.FullName AS ClientFullName, i.ID AS ItemID,
i.ItemType, i.ItemСondition, i.ItemPrice, d.ID AS DealID, d.DealDate,
d.Payout, d.RepaymentDate, i.IsRedeemed, i.SaleID
FROM Clients c
JOIN Deals d ON d.ClientID = c.ID
JOIN Items i ON i.DealID = d.ID
WHERE c.FullName = @FullName
ORDER BY d.DealDate, i.ID
END
GO

EXEC dbo.usp_ItemsByClient @FullName = N'Иванов Иван Иванович'
GO

--c) Процедура, на входе получающая ФИО клиента, выходной параметр – общая сумма денег, которые он получил за все товары, заложенные им в ломбарде
CREATE OR ALTER PROCEDURE dbo.usp_TotalPayoutByClient
@FullName NVARCHAR(60), @TotalPayout MONEY OUTPUT
AS
BEGIN
SET NOCOUNT ON

SELECT @TotalPayout = ISNULL(SUM(d.Payout), 0)
FROM Clients c
JOIN Deals d ON d.ClientID = c.ID
WHERE c.FullName = @FullName
IF @TotalPayout = 0
PRINT N'Клиент не найден или залогов нет'
END
GO

DECLARE @sum MONEY
EXEC dbo.usp_TotalPayoutByClient @FullName = N'Иванов Иван Иванович', @TotalPayout = @sum OUTPUT
PRINT(@sum)
GO

--d) Процедура, вызывающая вложенную процедуру, которая находит самого «дорогого» клиента (с максимальной суммой денег, полученных им от ломбарда). 
--   Главная процедура выводит для этого клиента список товаров, которые он когда-либо приносил в залог, и сведения об их выкупе

CREATE OR ALTER PROCEDURE dbo.usp_TopClientID
@TopClientID INT OUTPUT
AS
BEGIN
SET NOCOUNT ON

SELECT TOP (1) @TopClientID = c.ID
FROM Clients c
JOIN Deals d ON d.ClientID = c.ID
GROUP BY c.ID
ORDER BY SUM(d.Payout) DESC
END
GO

CREATE OR ALTER PROCEDURE dbo.usp_TopClientItems
AS
BEGIN
DECLARE @ClientID INT
EXEC dbo.usp_TopClientID @TopClientID = @ClientID OUTPUT

SELECT C.ID, C.FullName
FROM Clients C
WHERE C.ID = @ClientID

SELECT i.ID AS ItemID, i.ItemType, i.ItemСondition, i.ItemPrice,
d.ID AS DealID, d.DealDate, d.Payout, d.RepaymentDate, i.IsRedeemed, i.SaleID
FROM Items i
JOIN Deals d ON d.ID = i.DealID
WHERE d.ClientID = @ClientID
ORDER BY d.DealDate, i.ID
END
GO

EXEC dbo.usp_TopClientItems
GO

--a) Скалярная функция, подсчитывающая количество товаров, которые д.б. выставлены на продажу (не выкуплены в срок)
CREATE OR ALTER FUNCTION dbo.fn_ItemsForSaleCount()
RETURNS INT
AS
BEGIN

DECLARE @cnt INT
SELECT @cnt = COUNT(*)
FROM Items i
JOIN Deals d ON d.ID = i.DealID
WHERE i.SaleID IS NULL
AND i.IsRedeemed = 0
AND d.RepaymentDate < CURRENT_DATE
RETURN @cnt
END
GO

SELECT dbo.fn_ItemsForSaleCount() ItemsForSale
GO

--b) Inline-функция, возвращающая список клиентов, которые не всегда выкупали свои товары
CREATE OR ALTER FUNCTION dbo.fn_ClientsNotAlwaysRedeem()
RETURNS TABLE
AS
RETURN
(
SELECT c.ID AS ClientID, c.FullName AS ClientFullName
FROM Clients c
JOIN Deals d ON d.ClientID = c.ID
JOIN Items i ON i.DealID = d.ID
GROUP BY c.ID, c.FullName
HAVING SUM(CASE WHEN i.IsRedeemed = 0 THEN 1 ELSE 0 END) > 0
)
GO

SELECT * FROM dbo.fn_ClientsNotAlwaysRedeem()
GO

--c) Multi-statement-функция, выдающая список товаров, состоящих из 3-х и более материалов, и ФИО их владельца
CREATE OR ALTER FUNCTION dbo.fn_ItemsWith3PlusMaterials()
RETURNS @result TABLE
(
ItemID INT, ItemType NVARCHAR(60), MaterialCount INT, OwnerFullName NVARCHAR(60)
)
AS
BEGIN
INSERT INTO @result (ItemID, ItemType, MaterialCount, OwnerFullName)
SELECT i.ID, i.ItemType, COUNT(ml.MaterialID), c.FullName
FROM Items i
JOIN MaterialLists ml ON ml.ItemID = i.ID
JOIN Deals d ON d.ID = i.DealID
JOIN Clients c ON c.ID = d.ClientID
GROUP BY i.ID, i.ItemType, c.FullName
HAVING COUNT(ml.MaterialID) >= 3
RETURN
END
GO


INSERT INTO Items (ItemType, ItemСondition, ItemPrice, SaleID, DealID, IsRedeemed)
VALUES (N'Колье-тест', N'Без повреждений', 7500.00, NULL, 17, 0)
GO

INSERT INTO MaterialLists (ItemID, MaterialID, Weight)
SELECT ID, 1, 10 FROM Items WHERE ItemType = N'Колье-тест'
UNION ALL
SELECT ID, 2, 20 FROM Items WHERE ItemType = N'Колье-тест'
UNION ALL
SELECT ID, 4, 3  FROM Items WHERE ItemType = N'Колье-тест'
GO

SELECT * FROM dbo.fn_ItemsWith3PlusMaterials()
GO


--a) Триггер любого типа на добавление товара – если процент износа > 50, то товар не добавляется, выдается соотв. сообщение
CREATE OR ALTER TRIGGER dbo.trg_Items_Insert
ON dbo.Items
AFTER INSERT
AS
BEGIN
SET NOCOUNT ON
IF EXISTS (SELECT 1 FROM inserted WHERE ItemСondition = N'Сильно повреждён')

BEGIN
RAISERROR(N'Товар сильно повреждён и не может быть добавлен', 16, 1)
ROLLBACK TRANSACTION
END

END
GO

--b)  Последующий триггер на изменение признака выкупа товара – если срок выкупа истек, то признак выкупа может поменяться только на значение «не выкуплен», если нет, то признак выкупа может поменяться только на значение «выкуплен»
CREATE OR ALTER TRIGGER dbo.trg_Items_UpdateIsRedeemed
ON dbo.Items
AFTER UPDATE
AS
BEGIN
SET NOCOUNT ON
IF EXISTS (
SELECT 1
FROM inserted i
JOIN deleted d ON d.ID = i.ID
JOIN Deals dl ON dl.ID = i.DealID
WHERE i.IsRedeemed <> d.IsRedeemed
AND ((dl.RepaymentDate < CURRENT_DATE AND i.IsRedeemed = 1) OR (dl.RepaymentDate >= CURRENT_DATE AND i.IsRedeemed = 0))
)

BEGIN
RAISERROR(N'Недопустимое изменение признака выкупа', 16, 1)
ROLLBACK TRANSACTION
END

END
GO

--c) Замещающий триггер на операцию удаления владельца товара – если у него по всем договорам товары выкуплены, то удаляем  владельца и все его договора, если нет – ничего не удаляем, выводим сообщение
CREATE OR ALTER TRIGGER dbo.trg_Clients_Delete
ON dbo.Clients
INSTEAD OF DELETE
AS
BEGIN
SET NOCOUNT ON
IF EXISTS (
SELECT 1
FROM deleted dl
JOIN Deals d ON d.ClientID = dl.ID
JOIN Items i ON i.DealID = d.ID
WHERE i.IsRedeemed = 0
)
BEGIN
PRINT N'Нельзя удалить: у клиента есть невыкупленные товары'
RETURN
END
DELETE FROM Deals WHERE ClientID IN (SELECT ID FROM deleted)
DELETE FROM Clients WHERE ID IN (SELECT ID FROM deleted)
END
GO


-- a: должно упасть с сообщением и откатить
INSERT INTO Items (ItemType, ItemСondition, ItemPrice, DealID)
VALUES (N'Кольцо', N'Сильно повреждён', 1000.00, 1)

-- a: должно пройти
INSERT INTO Items (ItemType, ItemСondition, ItemPrice, DealID)
VALUES (N'Кольцо', N'Есть царапины', 1000.00, 1)

-- b: предмет 3 (DealID 3, RepaymentDate 2026-12-26, ещё не истёк) - ставим 0 -> ошибка
UPDATE Items SET IsRedeemed = 0 WHERE ID = 3

-- b: предмет 3 - ставим 1 -> OK
UPDATE Items SET IsRedeemed = 1 WHERE ID = 3
SELECT *
FROM Items I
JOIN Deals D ON D.ID = I.DealID
WHERE I.ID = 3

-- b: предмет 1 (DealID 1, RepaymentDate 2026-12-25, ещё не истёк, уже 1) - ставим 0 -> ошибка
UPDATE Items SET IsRedeemed = 0 WHERE ID = 1

-- c: клиент 11 (Орлов) - все предметы выкуплены -> удалится
INSERT INTO Clients (FullName, Passport, Adress, PhoneNumber)
VALUES (N'Тест Выкупленный', N'9999 000001', N'г. Тест', 79999990001)

INSERT INTO Deals (CommissionPercentage, DealDate, Payout, RepaymentDate, ClientID)
VALUES (10.50, GETDATE(), 1000.00, DATEADD(DAY, 30, GETDATE())
, (SELECT ID FROM Clients WHERE Passport = N'9999 000001'))

INSERT INTO Items (ItemType, ItemСondition, ItemPrice, DealID, IsRedeemed)
VALUES (N'Кольцо', N'Без повреждений', 1000.00
, (SELECT d.ID FROM Deals d JOIN Clients c ON c.ID = d.ClientID WHERE c.Passport = N'9999 000001')
, 1)

DELETE FROM Clients WHERE Passport = N'9999 000001'

-- c: клиент 1 - есть невыкупленные -> отказ с сообщением
DELETE FROM Clients WHERE ID = 1