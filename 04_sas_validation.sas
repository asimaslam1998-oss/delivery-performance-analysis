/* Replace the example path with your uploaded file's full path. */
proc import
    datafile="/home/u64431280/delivery_performance/eligible_orders.csv"
    out=work.eligible_orders
    dbms=csv
    replace;
    getnames=yes;
    guessingrows=max;
run;

/* Check the number of rows and distinct orders. */
proc sql;
    select
        count(*) as imported_rows,
        count(distinct order_id) as unique_orders
    from work.eligible_orders;
quit;

/* Preview the first 10 records. */
proc print data=work.eligible_orders(obs=10);
run;
/* Recalculate timing metrics independently in SAS. */
data work.delivery_check;
    set work.eligible_orders;

    if nmiss(actual_days, scheduled_days) = 0 then do;
        sas_delay_days = actual_days - scheduled_days;
        sas_on_time = (actual_days <= scheduled_days);
    end;
    else do;
        sas_delay_days = .;
        sas_on_time = .;
    end;
run;

/* Overall shipping performance. */
proc sql;
    select
        count(*) as eligible_orders,
        sum(sas_on_time) as on_time_orders,
        sum(case
            when sas_delay_days > 0 then 1
            else 0
        end) as late_orders,
        100 * mean(sas_on_time)
            as on_time_percentage format=8.2,
        mean(case
            when sas_delay_days > 0 then sas_delay_days
            else .
        end) as average_days_late format=8.2
    from work.delivery_check;
quit;
/* Summarize shipping performance by method. */
proc sql;
    create table work.shipping_summary as
    select
        shipping_mode,
        count(*) as total_orders,
        sum(case
            when sas_delay_days > 0 then 1
            else 0
        end) as late_orders,
        100 * mean(sas_on_time)
            as on_time_percentage format=8.2,
        mean(actual_days)
            as average_actual_days format=8.2,
        mean(scheduled_days)
            as average_scheduled_days format=8.2
    from work.delivery_check
    group by shipping_mode
    order by on_time_percentage descending;
quit;

/* Display the summary table. */
proc print data=work.shipping_summary noobs;
run;

/* Chart the summarized percentages. */
proc sgplot data=work.shipping_summary;
    hbarparm category=shipping_mode
             response=on_time_percentage /
             datalabel;
    xaxis label="On-Time Shipping Rate (%)"
          min=0 max=100;
    yaxis label="Shipping Method"
          discreteorder=data;
    title "On-Time Shipping Rate by Shipping Method";
run;

title;