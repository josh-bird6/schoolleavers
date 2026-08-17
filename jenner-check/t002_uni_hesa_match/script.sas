/*********************
Adapted from initial/schoolleaver_uni_initial.sas
(Bringing in names from hesasr directory / matching HESA university
records against the school-leaver register)

Original reads hesasr18.names, hindstu.ay1819cor, work.impw8118 and
work.impw3715 -- all external HESA/SFC libnames not present in this repo.
Replaced with small inline mock datasets carrying the same key columns
(husid, ukprn, fnames/surname, sexid, birthdte, previnst) so the identifier
match + school_type/school_name lookup logic runs unmodified.
*********************/

data hesasr18_names;
  length husid $10 ukprn $8 fnames $20 surname $20;
  input husid $ ukprn $ fnames $ surname $;
  datalines;
H0001 10007762 EWAN FRASER
H0002 10007772 NIAMH DOCHERTY
H0003 10007803 CALLUM REID
H0004 10007852 ANNA MACKAY
H0005 10007800 JACK ROBERTSON
;
run;

PROC SORT DATA=hesasr18_names (KEEP=husid ukprn fnames surname)
OUT=work.names_1819;
BY ukprn husid;
RUN;

data ay1819cor;
  length husid $10 ukprn $8 previnst $8;
  input husid $ ukprn $ sexid birthdte date9. courseaim $ comdate date9. xdomhm01 xlev501 previnst $ yearprg;
  format birthdte date9. comdate date9.;
  datalines;
H0001 10007762 1 03FEB2000 H001 15AUG2018 2 3 10032188 1
H0002 10007772 2 17JUN1999 H002 20AUG2018 2 3 10037587 1
H0003 10007803 1 29SEP2000 H003 10AUG2018 2 3 10050208 1
H0004 10007852 2 11APR2000 H004 05AUG2018 2 3 99999999 1
H0005 10007800 1 22NOV1999 H005 12AUG2018 2 3 10009281 1
;
run;

PROC SORT DATA=ay1819cor
OUT=work.ay_1819;
BY ukprn husid;
RUN;

DATA HESA_merged_names_1819;
MERGE ay_1819 (IN=ay) names_1819;
BY ukprn husid; IF (ay);
RUN;
/***************************
Preparing HESA and school leaver datasets for matching
**************************/
data uni_matching_1819;
set HESA_merged_names_1819;

length Gender $10.;
if sexid = 1 then Gender = "Male";
else if sexid = 2 then Gender = "Female";
else Gender = "Other";

dateob = birthdte;
format dateob ddmmyy10.;

drop birthdte;

surname = upcase(surname);
fnames=upcase(fnames);

name = soundex(surname);
initx=scan(fnames, 1, ' ');
identifier = trim(initx)||''||trim(name)||trim(Gender)||dateob;

run;

data schoolleavers_tomerge_unis_1819;
  length Surname $20 Forename $20 Gender $10;
  input Surname $ Forename $ DateOfBirth date9. Gender $ academic_year $;
  format DateOfBirth date9.;
  datalines;
FRASER EWAN 03FEB2000 Male 2017/18
DOCHERTY NIAMH 17JUN1999 Female 2017/18
REID CALLUM 29SEP2000 Male 2017/18
MACKAY ANNA 11APR2000 Female 2017/18
;
run;

data schoolleavers_tomerge_unis_1819;
set schoolleavers_tomerge_unis_1819;
if academic_year = "2017/18";
schoolleaver=1;

dateob = DateOfBirth;
format dateob ddmmyy10.;
drop DateOfBirth;

surname = upcase(surname);
Forename = upcase(Forename);

name = soundex(surname);
initx = scan(Forename, 1, ' ');
identifier = trim(initx)||''||trim(name)||trim(Gender)||dateob;

run;

proc sort data=uni_matching_1819 out = uni_matching_1819;
by identifier;
run;

proc sort data=schoolleavers_tomerge_unis_1819 out = schoolleavers_tomerge_unis_1819;
by identifier;
run;
/****************
Merging
****************/
data HESA_schoolleavers_1819;
merge uni_matching_1819 schoolleavers_tomerge_unis_1819;
by identifier;

if courseaim ne "";

if schoolleaver ne 1 then schoolleaver = 0;

if comdate >='01AUG2018'd;
if xdomhm01 = 2;
if xlev501 = 3;

drop Gender name initx identifier academic_year Forename;

ukprn_school = previnst;

run;
/********************
Applying the previnst -> school_type / school_name lookup
********************/
data hesa_schoolleavers_FINAL_1819;
set HESA_schoolleavers_1819;

if previnst = "4901" then school_type = "Local Authority";
else if previnst = "4911" then school_type = "Independent";
else if previnst = "4921" then school_type = "FE college";
else if previnst = "9999" then school_type = "Unknown";

if previnst = "10032188"  then do; school_name = "John Taylor High School"; school_type = "Local Authority"; end;
else if previnst = "10037587"  then do; school_name = "Notre Dame High School"; school_type = "Independent"; end;
else if previnst = "10050208"  then do; school_name = "Buchanan High School"; school_type = "Local Authority"; end;
else if previnst = "10009281"  then do; school_name = "Edinburgh College"; school_type = "FE college"; end;

run;

proc print data=hesa_schoolleavers_FINAL_1819 noobs;
  var husid ukprn dateob school_name school_type schoolleaver;
  title "HESA-matched school leavers with previnst-derived school type";
run;
