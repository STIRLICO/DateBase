--Задание 2 (Второе окно)

--READ UNCOMMITTED (Потерянные изменения)
SET TRANSACTION ISOLATION LEVEL READ UNCOMMITTED

--2. Начало
BEGIN TRANSACTION
	SELECT SalePrice FROM Sales WHERE ID = 1

	--2. переходим к первому окну
	--4. Начало

	UPDATE Sales SET SalePrice = 8100.00 WHERE ID = 1
COMMIT TRANSACTION
--4. Конец

--Итог: цена станет 8100, а не 8000


--READ UNCOMMITTED (Грязное чтение)
SET TRANSACTION ISOLATION LEVEL READ UNCOMMITTED

--2. Начало
SELECT SalePrice FROM Sales WHERE ID = 1
--2. переходим к первому окну


--READ COMMITTED (Грязное чтение)
SET TRANSACTION ISOLATION LEVEL READ COMMITTED

--2. Начало
SELECT SalePrice FROM Sales WHERE ID = 1
--2. переходим к первому окну


--READ COMMITTED (Неповторяющееся чтение)
SET TRANSACTION ISOLATION LEVEL READ COMMITTED

--2. Начало
BEGIN TRANSACTION
	UPDATE Sales SET SalePrice = 8500.00 WHERE ID = 1
COMMIT TRANSACTION
-- переходим к первому окну


--REPEATABLE READ (Неповторяющееся чтение)
SET TRANSACTION ISOLATION LEVEL REPEATABLE READ

--2. Начало
BEGIN TRANSACTION
	UPDATE Sales SET SalePrice = 8500.00 WHERE ID = 1
COMMIT TRANSACTION
--2. переходим к первому окну


--REPEATABLE READ (Фантом)
SET TRANSACTION ISOLATION LEVEL REPEATABLE READ

--2. Начало
BEGIN TRANSACTION
	INSERT INTO Sales (SalePrice, SaleDate)
	VALUES (15000.00, '2026-12-23')
COMMIT TRANSACTION
--2. переходим к первому окну


--SERIALIZABLE (Фантом)
SET TRANSACTION ISOLATION LEVEL SERIALIZABLE

--2. Начало
BEGIN TRANSACTION
	INSERT INTO Sales (SalePrice, SaleDate)
	VALUES (15000.00, '2026-12-23')
COMMIT TRANSACTION
-- переходим к первому окну
