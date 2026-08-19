/*
  Adapted from tableViewer/tableViewer.sas (sashub/scratch).

  The original tableViewer.sas is a SAS Stored Process (STP) that backs a
  Boemska h54s / Handsontable web front end for browsing SAS libraries and
  tables. Its %x driver macro dispatches on STP_ACTION (PICKLIBRARY /
  PICKTABLE / STREAMTABLE), and %assign_lib resolves a libref via a SAS
  Metadata Server (metadata_getnobj / metadata_getattr) before each branch
  runs its real work.

  This bundle exercises that real work directly: the PICKTABLE branch's
  library-member listing (proc datasets lib=...) and the STREAMTABLE
  branch's row-subset + column-list extraction (dictionary.columns),
  copied verbatim from tableViewer.sas. Two changes were needed to run
  standalone: %assign_lib's metadata-server lookup is swapped for a plain
  LIBNAME against small inline sample data (no metadata server to resolve
  against here), and the PICKTABLE listing is read straight from the SAS
  log's directory block instead of through
  `ods output "Library Members" = ...` (the ODS capture of PROC DATASETS'
  default directory listing isn't supported yet, so the listing is shown
  via the procedure's own log output instead).
*/

/* --- substitute for %assign_lib(libref=mockdata) - no metadata server here,
       so point mockdata straight at inline sample tables instead --- */
data work.customers;
  length cust_id 8 cust_name $20 region $10 signup_dt 8;
  format signup_dt yymmdd10.;
  input cust_id cust_name $ region $ signup_dt yymmdd10.;
  datalines;
1 Northwind East 2015-01-12
2 Acme West 2015-03-04
3 Globex South 2015-05-19
4 Initech North 2015-07-02
5 Umbrella East 2015-09-23
6 Hooli West 2015-11-11
7 Soylent South 2016-01-08
8 Stark North 2016-02-14
;
run;

data work.orders;
  length order_id 8 cust_id 8 amount 8 order_dt 8;
  format amount dollar10.2 order_dt yymmdd10.;
  input order_id cust_id amount order_dt yymmdd10.;
  datalines;
101 1 250.00 2016-01-05
102 1 125.50 2016-02-11
103 2 999.99 2016-01-20
104 3 45.00 2016-03-01
105 4 610.25 2016-03-15
106 5 88.00 2016-03-16
107 6 1500.00 2016-04-02
108 7 12.75 2016-04-09
;
run;

/* the STP_LIBRARY value the browser would have posted */
%let STP_LIBRARY = WORK;

/* ===== PICKTABLE branch, from tableViewer.sas =====
   get listing of relevant tables (the browser's library dropdown) */
proc datasets lib = &STP_LIBRARY ; quit;

/* ===== STREAMTABLE branch, verbatim from tableViewer.sas =====
   (LIBDS would have arrived as WORK.CUSTOMERS from the browser's table pick) */
%let libds = WORK.CUSTOMERS;

/* chop it (as could be mahoosive) */
options obs=2000;
data work.sasdata;
  set &libds;
run;

/* get list of variables */
proc sql noprint;
select quote(trim(name)) into: varlist separated by ","
  from dictionary.columns
  where libname='WORK' and memname='SASDATA';
quit;

data sasparams;
  length varlist $32000;
  varlist=symget('varlist');
  LIBDS="&libds";
run;

title "STREAMTABLE: column list + row count that would be sent to Handsontable";
proc print data=sasparams noobs;
run;

proc sql;
  select count(*) as row_count from work.sasdata;
quit;
title;
