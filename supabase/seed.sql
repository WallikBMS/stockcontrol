-- Demo catalog data. Run after migration. Auth users must be created separately in Supabase.
insert into public.warehouses(name,address) values
('Центральный склад','ул. Промышленная, 1'),('Склад комплектующих','ул. Заводская, 12'),('Торговый склад','пр. Абая, 25') on conflict(name) do nothing;
insert into public.categories(name) values
('Кабели и адаптеры'),('Компьютерные комплектующие'),('Периферия'),('Электроинструмент'),('Крепёж'),('Расходные материалы'),('Средства защиты'),('Офисные товары') on conflict(name) do nothing;
do $$
declare i int; c uuid; p uuid; w record; nm text; names text[]:=array['Кабель USB','Блок питания','Клавиатура','Мышь','Монитор','Кабель HDMI','SSD накопитель','Оперативная память','Сетевой фильтр','Перчатки рабочие','Дрель','Саморезы','Изолента','Респиратор','Бумага A4'];
begin
 for i in 1..100 loop
  select id into c from public.categories order by name offset ((i-1)%8) limit 1;
  nm:=names[((i-1)%array_length(names,1))+1]||' '||lpad(i::text,3,'0');
  insert into public.products(category_id,name,sku,barcode,unit) values(c,nm,'SKU-'||lpad(i::text,4,'0'),'487000'||lpad(i::text,7,'0'),case when i%5=0 then 'м' else 'шт.' end) on conflict(sku) do nothing;
 end loop;
 for p in select id from public.products loop
  insert into public.product_costs(product_id,purchase_price) values(p,1000+floor(random()*90000)) on conflict(product_id) do nothing;
  for w in select id from public.warehouses loop
   insert into public.stock_balances(product_id,warehouse_id,quantity,min_quantity,location)
   values(p,w.id,case when random()<0.04 then 0 else floor(random()*70)+1 end,10,'Секция '||((floor(random()*8)+1)::int))
   on conflict(product_id,warehouse_id) do nothing;
  end loop;
 end loop;
 insert into public.suppliers(name,contact_name,phone,email)
 select
     'Поставщик ' || s.n,
     'Менеджер ' || s.n,
     '+7 700 000 ' || lpad(s.n::text, 4, '0'),
     'supplier' || s.n || '@example.test'
 from generate_series(1,12) AS s(n);
end $$;
