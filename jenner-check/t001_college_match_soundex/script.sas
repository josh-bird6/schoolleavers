/*************************
Adapted from initial/schoolleaver_college_initial.sas
(REPLICATING UNI WRANGLING FOR COLLEGES)

Original reads work.impw6792 (school-leaver register) and pmaupdat.postall1819
(college enrolment extract), both external SFC/SDS libnames not present in
this repo. Replaced with small inline mock datasets carrying the same key
columns (Surname, Forename, DateOfBirth, Gender, scno, sclass1) so the
soundex fuzzy-match + subject-code lookup logic runs unmodified.
*****************************************/

data schoolleavers_tomerge;
  length Surname $20 Forename $20 Gender $10 scno $10;
  input Surname $ Forename $ DateOfBirth date9. Gender $ scno $ academic_year $;
  format DateOfBirth date9.;
  datalines;
MACDONALD ALICE 04MAR2002 Female SC0001 2017/18
SMITH ROBERT 12JUL2001 Male SC0002 2017/18
CAMPBELL FIONA 21JAN2002 Female SC0003 2017/18
WALLACE JAMES 09SEP2001 Male SC0004 2016/17
STEWART EMMA 30NOV2001 Female SC0005 2017/18
;
run;

data schoolleavers_tomerge;
set schoolleavers_tomerge;
if academic_year = "2017/18";
schoolleaver=1;

dateob = DateOfBirth;
format dateob ddmmyy10.;
Surname = UPCASE(Surname);
Forename = UPCASE(Forename);

name = soundex(surname);
initx=scan(Forename, 1, ' ');
fullname=trim(initx)||''||trim(name)||trim(Surname)||trim(Gender)||dateob;

drop DateOfBirth name initx;

run;


data postall1819;
  length surname $20 forenames $20 sclass1 $2 scno $10;
  input surname $ forenames $ dateob ddmmyy10. genderx scno $ sclass1 $;
  format dateob ddmmyy10.;
  datalines;
MACDONALD ALICE 04/03/2002 11 SC0001 CA
SMITH ROBERT 12/07/2001 10 SC0002 JA
CAMPBELL FIONA 21/01/2002 11 SC0003 AA
STEWART EMMA 30/11/2001 11 SC0005 PH
BROWN LIAM 15/05/2002 10 SC0006 TA
;
run;

data postall1819;
set postall1819;

length Gender $20.;
Gender = "N/A";
if genderx=10 then Gender = "Male";
if genderx=11 then Gender = "Female";
name = soundex(surname);
initx=scan(forenames, 1, ' ');
fullname=trim(initx)||''||trim(name)||trim(surname)||trim(Gender)||dateob;
run;
/*************************
mERGING FULLNAME
***************************************************************************************************************************************************/
proc sort data=schoolleavers_tomerge out = schoolleavers_tomerge_fullname;
by  fullname ;
run;
proc sort data=postall1819 nodupkey out = postall1819_fullname;
by  fullname ;
run;

data college_schoolleavers_FULLNAME;
merge postall1819_fullname (in=a) schoolleavers_tomerge_fullname ;
by  fullname ;
if a;
if schoolleaver=1;

match =1;

drop Forename Gender;

run;
/***********************************************************************************************************************
Concatenating and applying the subject-code lookup
********************************************/
data college_schoolleavers_MERGED;
set college_schoolleavers_FULLNAME;

if sclass1 IN  ('PC' 'HK' 'HL') Then subject_1 = 'Hairdressing, Beauty and Complementary Therapies';
 else if sclass1 in ('JA' 'JB'  'JC' 'JD' 'JE' 'JF' 'JG' 'JH' 'JK' 'JL' 'JR' 'KE' 'KH' 'TJ' 'WL') Then subject_1 = 'Art and design';
 else if sclass1 IN  ('AA' 'AB' 'AC' 'AD' 'AE' 'AF' 'AG' 'AJ' 'AK' 'AL' 'AY' 'AZ' 'BA' 'BB' 'BC' 'BD' 'BE' 'BF'
						'CY' 'CZ' 'EB' 'EC' 'HE' 'VB' 'VC' 'VD' 'AM' 'VH' 'VJ' 'ZM' 'ZN' 'ZP' ) Then subject_1 = 'Business, management and administration';
 else if sclass1 IN ('HF' 'HH' 'PA' 'PH' 'PJ' 'PK' 'PL' 'PM' 'PN' 'PP' 'PQ' 'PR' 'PS' 'PT' 'PV') Then subject_1 = 'Care';
 else if sclass1 IN ('CA' 'CB' 'CC' 'CD' 'CE' 'CH' 'CX' ) Then subject_1 = 'Computing and ICT';
 else if sclass1 IN ('JP' 'QB' 'QD' 'RG' 'TA' 'TC' 'TD' 'TE' 'TF' 'TG' 'TH' 'TK' 'TL' 'TM' 'WK') Then subject_1 = 'Construction';
 else subject_1 = 'Other';

run;

proc sort data= college_schoolleavers_MERGED nodupkey out = college_schoolleavers_MERGED2;
by scno;
run;

proc print data=college_schoolleavers_MERGED2 noobs;
  var scno fullname sclass1 subject_1 schoolleaver match;
  title "College school-leaver matches with subject-1 classification";
run;
