create database rikkeiclinicdb;
use rikkeiclinicdb;

create table patients (
    patient_id int primary key,
    full_name varchar(100),
    phone varchar(15)
);

create table wallets (
    patient_id int primary key,
    balance decimal(18,2),
    status varchar(20),
    foreign key (patient_id) references patients(patient_id)
);

create table patient_invoices (
    patient_id int primary key,
    total_due decimal(18,2),
    foreign key (patient_id) references patients(patient_id)
);

insert into patients values(1, 'nguyen van an', '0901111222');
insert into wallets values(1, 500000, 'active');
insert into patient_invoices values(1, 1500000);


-- tạo procedure lỗi ban đầu
delimiter //
create procedure payhospitalfee(
    in p_patient_id int,
    in p_amount decimal(18,2)
)
begin
    update wallets
    set balance = balance - p_amount
    where patient_id = p_patient_id;

    -- giả lập lỗi hệ thống
    signal sqlstate '45000'
    set message_text = 'lỗi hệ thống giả lập';

    update patient_invoices
    set total_due = total_due - p_amount
    where patient_id = p_patient_id;
end //
delimiter ;



-- phần a: phân tích lỗi

-- gọi procedure để tái hiện lỗi
call payhospitalfee(1, 100000);

-- kiểm tra dữ liệu sau lỗi
select * from wallets
where patient_id = 1;

select * from patient_invoices
where patient_id = 1;

-- giải thích:
-- sự cố này vi phạm tính atomicity trong acid.
-- vì transaction phải thành công toàn bộ hoặc hủy toàn bộ.
-- do tiền đã bị trừ nhưng công nợ chưa giảm nên dữ liệu bị sai lệch.



-- phần b: sửa stored procedure

drop procedure if exists payhospitalfee;

delimiter //
create procedure payhospitalfee(
    in p_patient_id int,
    in p_amount decimal(18,2)
)
begin
    start transaction;

    update wallets
    set balance = balance - p_amount
    where patient_id = p_patient_id;

    -- giả lập lỗi hệ thống
    signal sqlstate '45000'
    set message_text = 'lỗi hệ thống giả lập';

    update patient_invoices
    set total_due = total_due - p_amount
    where patient_id = p_patient_id;

    commit;

end //
delimiter ;



-- test lại sau khi sửa
call payhospitalfee(1, 100000);

select *
from wallets
where patient_id = 1;

select *
from patient_invoices
where patient_id = 1;