--Задание 2 (Первое окно)

--READ UNCOMMITTED (Потерянные изменения)
SET TRANSACTION ISOLATION LEVEL READ UNCOMMITTED

--1. Начало
BEGIN TRANSACTION
	SELECT SalePrice FROM Sales WHERE ID = 1

	--1. переходим ко второму окну
	--3. Начало

	UPDATE Sales SET SalePrice = 8000.00 WHERE ID = 1
COMMIT TRANSACTION
--3. переходим ко второму окну

--Восстановление (после шага 4 во втором окне)
UPDATE Sales SET SalePrice = 7500.00 WHERE ID = 1


--READ UNCOMMITTED (Грязное чтение)
SET TRANSACTION ISOLATION LEVEL READ UNCOMMITTED

--1. Начало
BEGIN TRANSACTION
	UPDATE Sales SET SalePrice = 9999.00 WHERE ID = 1

	--переходим ко второму окну
	--3. Начало

ROLLBACK TRANSACTION
--3. Конец

--Итог: Во втором окне будет прочитано значение 9999, которое затем откатывается

--Итог READ UNCOMMITTED: Самый слабый уровень изоляции, разрешающий читать не сохранённые изменения других пользователей


--READ COMMITTED (Грязное чтение)
SET TRANSACTION ISOLATION LEVEL READ COMMITTED

--1. Начало
BEGIN TRANSACTION
	UPDATE Sales SET SalePrice = 9999.00 WHERE ID = 1

	--1. переходим ко второму окну
	--3. Начало

ROLLBACK TRANSACTION
--3. Конец

--Итог: Второе окно заблокируется, пока первое не выполнит rollback. После этого второе окно получит сохранённое значение 7500


--READ COMMITTED (Неповторяющееся чтение)
SET TRANSACTION ISOLATION LEVEL READ COMMITTED

--1. Начало
BEGIN TRANSACTION
	SELECT SalePrice FROM Sales WHERE ID = 1

	--1. переходим ко второму окну
	--3. Начало

	SELECT SalePrice FROM Sales WHERE ID = 1
COMMIT TRANSACTION
--3. Конец

--Первый селект вернёт 7500, второй 8500, так как между селектами цену обновили во втором окне

--Итог READ COMMITTED: Уровень изоляции по умолчанию, запрещающий читать не сохранённые изменения других пользователей

--Восстановление
UPDATE Sales SET SalePrice = 7500.00 WHERE ID = 1


--REPEATABLE READ (Неповторяющееся чтение)
SET TRANSACTION ISOLATION LEVEL REPEATABLE READ

--1. Начало
BEGIN TRANSACTION
	SELECT SalePrice FROM Sales WHERE ID = 1

	--1. переходим ко второму окну
	--3. Начало

	SELECT SalePrice FROM Sales WHERE ID = 1
COMMIT TRANSACTION
--3. Конец

--Итог: Оба селекта вернут 7500, т.к. изменение во втором окне ждёт завершения транзакции в первом

--Восстановление
UPDATE Sales SET SalePrice = 7500.00 WHERE ID = 1


--REPEATABLE READ (Фантом)
SET TRANSACTION ISOLATION LEVEL REPEATABLE READ

--1. Начало
BEGIN TRANSACTION
	SELECT * FROM Sales WHERE SalePrice > 10000.00

	--1. переходим ко второму окну
	--3. Начало

	SELECT * FROM Sales WHERE SalePrice > 10000.00
COMMIT TRANSACTION
--3. Конец

--Во втором селекте появится новая "фантомная" строка, добавленная во втором окне (было 5 строк, стало 6)
--Итог REPEATABLE READ: гарантирует, что прочитанные в транзакции строки не будут изменены или удалены другими пользователями до её завершения, но не запрещает добавление новых строк

--Восстановление
DELETE FROM Sales WHERE SalePrice = 15000.00 AND SaleDate = '2026-12-23'


--SERIALIZABLE (Фантом)
SET TRANSACTION ISOLATION LEVEL SERIALIZABLE

--1. Начало
BEGIN TRANSACTION
	SELECT * FROM Sales WHERE SalePrice > 10000.00

	--1. переходим ко второму окну
	--3. Начало

	SELECT * FROM Sales WHERE SalePrice > 10000.00
COMMIT TRANSACTION
--3. Конец

--Во втором селекте НЕ появится "фантомная" строка (оба раза 5 строк), вставка во втором окне завершится только после транзакции в первом
--Итог SERIALIZABLE: гарантирует, что параллельные транзакции выполнятся так, словно шли по очереди 

--Восстановление
DELETE FROM Sales WHERE SalePrice = 15000.00 AND SaleDate = '2026-12-23'