-- Q1: Which categories had no sales in a given month?
with months as (
				select distinct date_trunc('month', o.order_purchase_timestamp) as month
				from raw.orders o
				)
select ct.product_category_name_english as category, 
	   m.month::date
from raw.category_translation ct 
cross join months m
left join raw.products p using (product_category_name)
left join raw.order_items oi using (product_id)
left join raw.orders o
    on o.order_id = oi.order_id 
    and date_trunc('month', o.order_purchase_timestamp) = m.month 
    and o.order_status = 'delivered'
group by 1, 2
having count(distinct o.order_id) = 0
order by 2, 1;
--  In the early months of the dataset, a large number of product categories had no delivered sales. Categories such as Art, Books Imported, CDs/DVDs/Musicals, and several Construction Tools subcategories appear repeatedly among the inactive categories. By the later months, most categories recorded at least one sale. The last month should be interpreted with caution because the dataset is incomplete.

-- Q2: Which sellers have more than 50,000 in revenue, and what is their average delivery time?
select s.seller_id as seller,
	   sum(oi.price) as total_revenue,
	   round(avg(o.order_delivered_customer_date::date - o.order_purchase_timestamp::date), 0) as avg_delivery_days
from raw.sellers s 
join raw.order_items oi using (seller_id)
join raw.orders o using (order_id)
where o.order_status = 'delivered'
group by 1 
having sum(oi.price) > 50000
order by 2 desc;
-- 38 sellers exceeded 50,000 in revenue. Delivery performance varies among top sellers, with average delivery times ranging from 9 to 22 days. Most high-revenue sellers maintain delivery times around 11–15 days.

-- Q3: What percentage of orders consist of more than one product, and what revenue do they generate?
with orders_stats as (
select oi.order_id,
	   count(*) as num_items,
	   sum(oi.price) as order_value
from raw.order_items oi
join raw.orders o using (order_id) 
where o.order_status = 'delivered'
group by 1)
select round(100.0 * count(*) filter (where num_items > 1) / count(*), 2) as pct_of_orders,
       round(100.0 * sum(order_value) filter (where num_items > 1) / sum(order_value), 2) as pct_of_revenue
from orders_stats;
-- Orders containing more than one product are only 9.99% of all orders but generate 14.81% of total revenue. This indicates that multi-item orders are less common but tend to have a higher order value compared to single-item purchases.

-- Q4: How does delivery time affect the average review score?
select case when o.order_delivered_customer_date - o.order_purchase_timestamp <= interval '7 day' then '0-7 days'
	        when o.order_delivered_customer_date - o.order_purchase_timestamp <= interval '14 day' then '8-14 days'
	        when o.order_delivered_customer_date - o.order_purchase_timestamp <= interval '30 day' then '15-30 days'
	        else '30+ days' end as delivery_time,
	   round(avg(ordr.review_score), 2) as average_score
from raw.order_reviews ordr
join raw.orders o using (order_id)
where o.order_status = 'delivered'
group by 1
order by min(o.order_delivered_customer_date::date - o.order_purchase_timestamp::date);
-- Faster deliveries result in higher customer ratings. Orders delivered within 7 days receive the highest average rating (4.42), while deliveries taking longer than 30 days receive the lowest rating (2.26).

-- Q5: What percentage of orders included products from at least two different product categories?
with order_categories as (
    select oi.order_id,
           count(distinct p.product_category_name) as category_count
    from raw.order_items oi
    join raw.products p using (product_id)
    join raw.orders o using (order_id)
    where o.order_status = 'delivered'
    group by oi.order_id
)
select count(*) filter (where category_count >= 2) as orders_with_multiple_categories,
       count(*) as total_orders,
       round(
           100.0 * count(*) filter (where category_count >= 2) / count(*),
           2
       ) as pct_orders_with_multiple_categories
from order_categories;
-- Only 0.75% of delivered orders contained products from more than one category, suggesting that cross-category purchases are relatively uncommon.