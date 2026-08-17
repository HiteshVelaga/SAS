/* Adapted from "Tourism SAS/Program.sas" (HiteshVelaga/SAS).
   The original reads data.Tourism and data.country_info from a SAS Studio
   /folders/myfolders libname and writes outpath.cleaned_tourism /
   outpath.final_tourism / outpath.NoCountryFound to another. This bundle's
   runner only ever transmits script text (see jenner-check/README.md), so
   both source tables are replaced with small inline DATA steps built from
   the real column layout of tourism.sas7bdat (A / Country / Series /
   _1995-_2014, one header row per country then an Inbound/Outbound block of
   series rows) and country_info.sas7bdat (Continent / Country). All three
   DATA/PROC steps and their logic (the retained Country_Name/Tourism_Type
   carry-forward, the unit-conversion by Coversion_Type, the country_info
   sort + merge) are unchanged from the original; only the two libnames now
   point at WORK and the source tables are the mock blocks below. */

libname outpath (work);

data tourism;
	length A 8 Country $60 Series $8 _2013 $8 _2014 $8;
	infile datalines dlm='|' dsd missover;
	input A Country Series _2013 _2014;
	datalines;
4|AFGHANISTAN|||
.|Inbound tourism|||
.|Arrivals - Thousands|..|..|..
.|Tourism expenditure in the country - US$ Mn|IMF|..|91
.|Travel - US$ Mn|IMF|..|82
.|Passenger transport - US$ Mn|IMF|..|9
.|Outbound tourism|||
.|Departures - Thousands|..|..|..
.|Tourism expenditure in other countries - US$ Mn|IMF|..|122
.|Travel - US$ Mn|IMF|..|111
.|Passenger transport - US$ Mn|IMF|..|11
8|ALBANIA|||
.|Inbound tourism|||
.|Arrivals - Thousands|VF|..|3673
.|Tourism expenditure in the country - US$ Mn|IMF|..|1849
.|Travel - US$ Mn|IMF|..|1700
.|Passenger transport - US$ Mn|IMF|..|149
.|Outbound tourism|||
.|Departures - Thousands|VF|..|4146
.|Tourism expenditure in other countries - US$ Mn|IMF|..|1689
.|Travel - US$ Mn|IMF|..|1590
.|Passenger transport - US$ Mn|IMF|..|99
;
run;

data country_info;
	length Continent 8 Country $60;
	infile datalines dlm='|' dsd missover;
	input Continent Country;
	datalines;
5|AFGHANISTAN
3|ALBANIA
;
run;

data outpath.cleaned_tourism;
	length Country_Name $50 Tourism_type $20;
	retain Country_Name "" Tourism_type "";
	set tourism;
	if A ne . then Country_Name=Country;
	if lowcase(Country) = "inbound tourism" then Tourism_Type = "inbound tourism";
	else if lowcase(Country) = "outbound tourism" then Tourism_Type = "outbound tourism";
	if Country_Name ne Country and lowcase(Country) ne Tourism_Type;
	series=upcase(series);
	if series=".." then series="";
	Coversion_Type=scan(Country,-1," ");
	if _2014=".." then _2014=".";
	if Coversion_Type="Mn" then do;
		if _2014 ne "." then Y2014=input(_2014,16.)*1000000;
		else Y2014=.;
		Category=cat(scan(Country,1,"-",'r'),' -USD');
	end;
	else if Coversion_Type="Thousands" then do;
		if _2014 ne "." then Y2014=input(_2014,16.)*1000;
		else Y2014=.;
		Category=scan(Country,1,"-",'r');
	end;
	format Y2014 comma25.;
	drop A Coversion_Type Country _2014;
run;

proc format;
	value contIDs
		1 = "North America"
		2 = "South America"
		3 = "Europe"
		4 = "Africa"
		5 = "Asia"
		6 = "Oceania"
		7 = "Antarctica";
run;

proc sort data=country_info(rename=(Country=Country_Name)) out=country_sorted;
	by country_name;
run;

data outpath.final_tourism outpath.NoCountryFound(keep=Country_Name);
	merge cleaned_tourism(in=t) country_sorted(in=c);
	by country_name;
	if t=1 and c=1 then output Final_tourism;
	if t=1 and c=0 and first.Country_Name=1 then output NoCountryFound;
	format continent contIDs.;
run;

proc print data=outpath.cleaned_tourism;
run;

proc print data=outpath.final_tourism;
run;

proc print data=outpath.NoCountryFound;
run;
