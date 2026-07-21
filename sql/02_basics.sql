-- Q1: How did orders, revenue, and AOV change on a monthly basis?
select to_char(o.order_purchase_timestamp, 'YYYY-MM') as order_month,
       count(distinct o.order_id) as num_orders,
       sum(oi.price) as revenue,
       round(sum(oi.price) / count(distinct o.order_id), 2) as aov
from raw.orders o
join raw.order_items oi using (order_id)
where o.order_status = 'delivered'
group by 1
order by 1;
-- The number of orders and revenue grew over time. The best results were recorded in November 2017, most likely due to "Black Friday". The average order value remained relatively stable (around 125-150), indicating that the growth in business was mostly driven by an increase in the number of orders rather than by an increase in the average order value. However, the values for the end of 2016 are not meaningful and the data for the last month of the series is incomplete.

-- Q2: On which day of the week do customers most often make a purchase?
select to_char(o.order_purchase_timestamp, 'FMDay') as day_of_week,
       count(distinct o.order_id) as num_orders
from raw.orders o 
where o.order_status = 'delivered'
group by 1
order by 2 desc;
-- Customers most often make purchases on Monday, while Saturday records the fewest orders. More orders are placed during the first half of the week than on the weekend.

-- Q3: At what time of day do customers most often make a purchase?
select case when extract('hour' from o.order_purchase_timestamp) between 6 and 11 then 'morning'
            when extract('hour' from o.order_purchase_timestamp) between 12 and 17 then 'afternoon'
            when extract('hour' from o.order_purchase_timestamp) between 18 and 21 then 'evening'
            else 'night' end as time_of_day,
       count(*) as num_orders,
       round(100.0 * count(*) / sum(count(*)) over (), 2) as pct_of_orders
from raw.orders o 
where o.order_status = 'delivered'
group by 1
order by 2 desc;
-- The afternoon is the most popular time of day for purchases (38.54% of orders), while night is the least popular (14.79%).

-- Q4: Which categories generated the most revenue?
select ct.product_category_name_english as category,
       sum(oi.price) as revenue,
       round(100 * sum(oi.price) / sum(sum(oi.price)) over (), 2) as pct_of_revenue
from raw.order_items oi
join raw.products p using (product_id)
left join raw.category_translation ct using (product_category_name)
join raw.orders o using(order_id)
where o.order_status = 'delivered'
group by 1
order by 2 desc
limit 10;
-- Health & Beauty generated the highest revenue, contributing 9.33% of total revenue, followed by Watches & Gifts (8.82%) and Bed, Bath & Table (7.74%). No single category dominates sales.

-- Q5: Which state has the most customers and orders?
select c.customer_state as state, 
	   count(distinct o.order_id) as num_orders,
	   count(distinct c.customer_unique_id) as num_customers
from raw.customers c 
left join raw.orders o 
using (customer_id)
where o.order_status = 'delivered'
group by 1 
order by 2 desc, 3 desc;
-- Sao Paulo (SP) has the largest customer base (39,156) and the highest number of orders (40,501), followed by Rio de Janeiro (RJ) and Minas Gerais (MG). Roraima (RR) is the state with fewest customers (40) and orders (45).

-- Q6: Which payment method do customers choose most often?
select payment_type, 
	   count(*) as num_payments,
	   sum(payment_value) as total_amount,
	   round(avg(payment_installments), 2) as average_installments	   
from raw.order_payments op 
join raw.orders o using (order_id)
where o.order_status = 'delivered'
group by 1
order by 2 desc;
-- Customers prefer credit cards, which generate the highest number of transactions and the highest total payment value. Unlike other payment methods, purchases made with a credit card are often paid in installments (an average of 3.50), while payments made with boleto, coupons, and debit cards are typically paid in a single installment.

--Q7: What are the average, median, and maximum order values?
with order_totals as (
    select order_id,
           sum(price) as order_value
    from raw.order_items
    join raw.orders o using (order_id)
    where o.order_status = 'delivered'
    group by 1
)
select round(avg(order_value), 2) as avg_value,
       round(percentile_cont(0.5) within group (order by order_value)::numeric, 2) as median_value,
       max(order_value) as max_value
from order_totals;
-- Results: The mean order value (137.04) is significantly higher than the median (86.58), indicating a right-skewed distribution. This suggests that a relatively small number of high-value orders are raising the mean. The maximum order value is 13,440.
