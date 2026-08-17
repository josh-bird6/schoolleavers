/*************************
Adapted from timeseries/college_combined.sas
(the closing time-series summary: concatenate two academic-year college
extracts and roll up enrolments by academic_year / SIMD quintile / local
authority / college)

Original builds college_schoolleavers_201819 and college_schoolleavers_201718
from work.impw5952 and pmaupdat.postall1819 / postall1718 (external SFC
libnames). Replaced with two small inline datasets shaped like the kept
column list from the original KEEP= statement, so the concatenation and
PROC SUMMARY logic run unmodified.
*****************************************/

data college_schoolleavers_201819;
  length la_name $20 college_name $25 sg_quintile 8 enrol 8;
  input la_name $ college_name $ sg_quintile enrol;
  academic_year = "2018-19";
  datalines;
Aberdeen NESCol 1 42
Aberdeen NESCol 2 55
Fife FifeCollege 3 30
Fife FifeCollege 4 25
Glasgow CityOfGlasgow 1 60
Glasgow CityOfGlasgow 5 18
;
run;

data college_schoolleavers_201718;
  length la_name $20 college_name $25 sg_quintile 8 enrol 8;
  input la_name $ college_name $ sg_quintile enrol;
  academic_year = "2017-18";
  datalines;
Aberdeen NESCol 1 38
Aberdeen NESCol 2 50
Fife FifeCollege 3 33
Fife FifeCollege 4 22
Glasgow CityOfGlasgow 1 57
Glasgow CityOfGlasgow 5 20
;
run;

/***********************************************************************************************************************
FINALLY, CONCATENATING THE TIME SERIES
********************************************/

data college_schoolleavers_FIN;
set college_schoolleavers_201819 college_schoolleavers_201718;
run;

proc summary data = college_schoolleavers_FIN nway missing;
class academic_year sg_quintile la_name college_name;
var enrol;
output out = table1 (drop = _TYPE_ _FREQ_) sum=;
run;

proc print data=table1 noobs;
  title "College enrolments by academic year, SIMD quintile, LA and college";
run;
