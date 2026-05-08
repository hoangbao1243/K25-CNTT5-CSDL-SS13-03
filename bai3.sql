CREATE DATABASE RikkeiClinicDB;
USE RikkeiClinicDB;

-- PHẦN 1: TẠO BẢNG LOG
CREATE TABLE Price_Changes_Log (
    log_id INT AUTO_INCREMENT PRIMARY KEY,
    medicine_id INT NOT NULL,
    old_price DECIMAL(18,2) NOT NULL,
    new_price DECIMAL(18,2) NOT NULL,
    change_type VARCHAR(20) NOT NULL, -- 'TĂNG GIÁ' hoặc 'GIẢM GIÁ'
    difference DECIMAL(18,2) NOT NULL,
    changed_at DATETIME DEFAULT CURRENT_TIMESTAMP,

    FOREIGN KEY (medicine_id)
    REFERENCES Medicines(medicine_id)
);
-- PHẦN 2: PHÂN TÍCH GIẢI PHÁP
-- Trigger dùng BEFORE UPDATE trên bảng Medicines
-- OLD.price  : giá thuốc cũ trước khi cập nhật
-- NEW.price  : giá thuốc mới sau khi cập nhật

-- Logic xử lý:
-- 1. Nếu NEW.price <= 0
--    => Chặn cập nhật và báo lỗi
--
-- 2. Nếu OLD.price = NEW.price
--    => Không sinh log
--
-- 3. Nếu NEW.price > OLD.price
--    => Ghi log "TĂNG GIÁ"
--
-- 4. Nếu NEW.price < OLD.price
--    => Ghi log "GIẢM GIÁ"
-- PHẦN 3: TẠO TRIGGER
DELIMITER //

CREATE TRIGGER TrackMedicinePriceChanges
BEFORE UPDATE ON Medicines
FOR EACH ROW
BEGIN
    IF NEW.price <= 0 THEN

        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Lỗi: Giá thuốc mới không hợp lệ';

    END IF;
    IF NEW.price <> OLD.price THEN
        IF NEW.price > OLD.price THEN

            INSERT INTO Price_Changes_Log
            (
                medicine_id,
                old_price,
                new_price,
                change_type,
                difference
            )
            VALUES
            (
                OLD.medicine_id,
                OLD.price,
                NEW.price,
                'TĂNG GIÁ',
                NEW.price - OLD.price
            );

        END IF;
        IF NEW.price < OLD.price THEN

            INSERT INTO Price_Changes_Log
            (
                medicine_id,
                old_price,
                new_price,
                change_type,
                difference
            )
            VALUES
            (
                OLD.medicine_id,
                OLD.price,
                NEW.price,
                'GIẢM GIÁ',
                OLD.price - NEW.price
            );
            
        END IF;
    END IF;
END //
DELIMITER ;
-- PHẦN 4: KIỂM THỬ
-- 1. Tăng giá hợp lệ
UPDATE Medicines
SET price = 18000
WHERE medicine_id = 1;
-- 2. Giảm giá hợp lệ
UPDATE Medicines
SET price = 12000
WHERE medicine_id = 1;
-- 3. Cập nhật tồn kho (không đổi giá -> không sinh log)
UPDATE Medicines
SET stock = 150
WHERE medicine_id = 1;
-- 4. Giá âm -> bị chặn và báo lỗi
UPDATE Medicines
SET price = -5000
WHERE medicine_id = 1;
-- XEM KẾT QUẢ LOG
SELECT * FROM Price_Changes_Log;