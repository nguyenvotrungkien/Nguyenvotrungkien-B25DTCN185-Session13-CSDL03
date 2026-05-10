USE RikkeiClinicDB;
create table pricechanges (
    log_id int auto_increment primary key,
    medicine_id int,
    old_price decimal(18,2),
    new_price decimal(18,2),
    status varchar(20),
    price_difference decimal(18,2),
    changed_at datetime default current_timestamp
);
-- xóa trigger cũ nếu tồn tại
drop trigger if exists trackmedicinepricechange;
delimiter $$
-- trigger chạy trước khi update để kiểm tra giá mới và lưu log thay đổi giá
create trigger trackmedicinepricechange
before update
on medicines
for each row
begin
    -- nếu giá mới nhỏ hơn hoặc bằng 0 thì chặn cập nhật
    if new.price <= 0 then
        signal sqlstate '45000'
        set message_text = 'loi: gia thuoc moi khong hop le';
    end if;
    -- chỉ lưu log khi giá thực sự thay đổi
    if old.price <> new.price then
        -- trường hợp tăng giá
        if new.price > old.price then
            insert into pricechanges(
                medicine_id,
                old_price,
                new_price,
                status,
                price_difference
            )
            values(
                old.medicine_id,
                old.price,
                new.price,
                'tang gia',
                new.price - old.price
            );
        -- trường hợp giảm giá
        else
            insert into pricechanges(
                medicine_id,
                old_price,
                new_price,
                status,
                price_difference
            )
            values(
                old.medicine_id,
                old.price,
                new.price,
                'giam gia',
                old.price - new.price
            );
        end if;
    end if;
end $$
delimiter ;
-- test tăng giá hợp lệ
update medicines
set price = 20000
where medicine_id = 1;
-- xem log tăng giá
select * from pricechanges;
-- test giảm giá hợp lệ
update medicines
set price = 12000
where medicine_id = 1;
-- xem log giảm giá
select * from pricechanges;
-- test cập nhật tồn kho, giá không đổi nên không sinh log
update medicines
set stock = 300
where medicine_id = 1;
-- kiểm tra log vẫn không thêm dòng mới
select * from pricechanges;
-- test nhập giá âm bị chặn
update medicines
set price = -5000
where medicine_id = 1;