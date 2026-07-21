-- Q1: How do repeat customers differ from one-time customers, and what percentage of the business do they contribute?
with customer_stats as (
	 select c.customer_unique_id,
			count(distinct o.order_id) as num_orders,
			sum(oi.price) as total_spend
	from raw.customers c
	join raw.orders o using (customer_id)
	join raw.order_items oi using (order_id)
	where o.order_status = 'delivered'
	group by 1
)
select case when num_orders > 1 then 'repeat' else 'one-time' end as customer_type,
	   count(*) as customers,
	   round(100.0 * count(*) / sum(count(*)) over (), 2) as pct_of_customers,
	   round(sum(total_spend), 0) as revenue,
	   round(100.0 * sum(total_spend) / sum(sum(total_spend)) over (), 2) as pct_of_revenue,
	   round(sum(total_spend) / sum(num_orders), 2) as avg_order_value
from customer_stats
group by 1;
-- One-time customers are 97% of customers and they generate 94.49% of total revenue. Repeat customers represented only 3% of the customer base and contributed 5.51% of revenue. The average order value was slightly lower for repeat customers (123.02) than for one-time customers (137.96).

-- Q2: What percentage of customers from each monthly cohort has ever returned?
with customer_stats as (
	select c.customer_unique_id,
		   to_char(min(o.order_purchase_timestamp), 'YYYY-MM') as first_purchase,
		   count(distinct o.order_id) as num_orders
	from raw.customers c 
	join raw.orders o using (customer_id)
	where o.order_status = 'delivered'
	group by 1
)
select first_purchase, 
	   count(*) as customers,
	   round(100.0 * count(*) filter (where num_orders > 1) / count(*), 2) as pct_returning
from customer_stats
group by 1
order by 1;
-- Earlier customer cohorts generally show higher return rates than more recent cohorts. However, the declining percentages for later cohorts should be interpreted with caution, because these customers had less time within the observation period to make a repeat purchase. Excluding the smallest cohorts, return rates for most 2017 cohorts remained relatively stable at around 4-5%.


-- Q3: What is the average time between the first and second purchase?
with order_stats as (
	select o.order_id,
		   o.customer_id,
		   o.order_purchase_timestamp,
		   lead(o.order_purchase_timestamp, 1) over (partition by c.customer_unique_id order by o.order_purchase_timestamp) as next_order_timestamp,
		   row_number() over (partition by c.customer_unique_id order by o.order_purchase_timestamp) as num_order
	from raw.orders o 
	join raw.customers c using (customer_id)
	where o.order_status = 'delivered'
)
select round(avg(next_order_timestamp::date - order_purchase_timestamp::date), 1) as avg_days_to_second_order
from order_stats
where num_order = 1;
-- On average, customers who returned placed their second order 81.2 days after their first purchase, indicating a relatively long interval between purchases.

-- Q4: What percentage of customers generates 80% of revenue?
with customer_stats as (
	select c.customer_unique_id,
		   sum(oi.price) as total_spend
	from raw.customers c
	join raw.orders o using (customer_id)
	join raw.order_items oi using (order_id)
	where o.order_status = 'delivered'
	group by 1
), 
	 running_sum as (
	 select customer_unique_id,
		   100.0 * sum(total_spend) over (order by total_spend desc) / sum(total_spend) over () as cum_revenue_pct
	 from customer_stats
)
select round(100.0 * count(*) filter (where cum_revenue_pct < 80) / count(*), 2) as pct_customers
from running_sum;
--  Around 45% of customers account for 80% of total revenue, indicating a moderate concentration of revenue among the highest-spending customers rather than an extreme 80/20 distribution.

-- Q5: Which product categories are most often purchased together?
with order_items_category as (
	select distinct oi.order_id, 
		   ct.product_category_name_english
	from raw.category_translation ct 
	join raw.products p using (product_category_name)
	join raw.order_items oi using (product_id)
	join raw.orders o using (order_id)
	where o.order_status = 'delivered'
)
select oic_1.product_category_name_english as category_1,
	   oic_2.product_category_name_english as category_2,
	   count(*) as orders_together
from order_items_category oic_1
join order_items_category oic_2
	on oic_1.order_id = oic_2.order_id 
	and oic_1.product_category_name_english < oic_2.product_category_name_english
group by 1, 2
order by 3 desc
limit 10;
-- The most frequently co-purchased categories are bed_bath_table and furniture_decor, appearing together in 70 delivered orders. 