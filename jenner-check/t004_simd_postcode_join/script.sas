/*************************
Adapted from timeseries/universities_smashed.sas
(the closing section: bring in SIMD deprivation-decile lookup by postcode,
collapse school_type down to Independent vs Local Authority)

Original reads simd.gro19_publiclookup (the Scottish Index of Multiple
Deprivation public lookup, an external libname) and merges it onto the
already-matched school-leaver/HESA extract by a compressed postcode key.
Replaced simd.gro19_publiclookup with a small inline mock lookup carrying
postcode/simd16_decile/simd16_quintile, and the upstream merged extract with
a small inline dataset carrying postcode/school_type/match, so the
postcode-compress + left-join + type-collapse logic runs unmodified.
*****************************************/

data merged_FINAL1718;
  length postcode $8 school_type $20;
  input husid $ postcode $ school_type $ match;
  datalines;
H0001 AB101AB Local_Authority 1
H0002 DD26HN Independent 1
H0003 G206LT Local_Authority 1
H0004 EH13AA Local_Authority 1
H0005 KA71DR FE_college 1
;
run;

data merged_FINAL1718;
set merged_FINAL1718;
school_type = tranwrd(school_type, "_", " ");
match =1;
length pcode $8. ;
pcode = compress (postcode) ;
run;
/************
BRINGING IN SIMD
*************/

data simd;
  length postcode $8 pcode $8;
  input postcode $ simd16_decile simd16_quintile;
  datalines;
AB101AB 8 4
DD26HN 3 2
G206LT 1 1
EH13AA 9 5
KA71DR 5 3
;
run;

data simd;
set simd;
length pcode $8. ;
pcode = compress (postcode) ;
run;

proc sort data=merged_FINAL1718 ; by pcode ; run;
proc sort data=simd nodupkey; by pcode; run;

data merged_FINAL_SIMD1718 ;
merge merged_FINAL1718 (in=a) simd (in=b);
by pcode ;
if a ; *left join;
if school_type ne "Independent" then school_type = "Local Authority";
run;

proc print data=merged_FINAL_SIMD1718 noobs;
  var husid pcode school_type simd16_decile simd16_quintile;
  title "School leavers merged with SIMD deprivation decile by postcode";
run;
