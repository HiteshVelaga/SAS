/* Adapted from "TSA Claims SAS/SASProject.sas" (HiteshVelaga/SAS).
   The original opens an ODS PDF and loads TSAClaims2002_2017.csv from a SAS
   Studio /folders/myfolders path via PROC IMPORT. This bundle's runner only
   ever transmits script text (see jenner-check/README.md), so the CSV read
   is replaced by an inline DATA step / DATALINES block built with the same
   columns the original script uses (Claim_Site, Disposition, Claim_Type,
   Date_Received, Incident_Date, State, StateName, Close_Amount, ...),
   including a deliberate duplicate row so the NODUPRECS step has something
   to remove. The ODS PDF wrapper is dropped since the captured listing
   already shows the run. Every DATA step, PROC step and their logic (dedup,
   the ad-hoc value cleanup, the derived Date_Issues flag, the state-level
   FREQ/MEANS) is unchanged from the original. */

options validvarname=v7;

data tsa.claims;
	length Claim_Number $16 Airport_Code $4 Airport_Name $30 Claim_Type $45
		Claim_Site $20 Item_Category $20 Disposition $30 State $2
		StateName $20 County $20 City $20;
	infile datalines dlm='|' dsd missover;
	informat Date_Received Incident_Date mmddyy10.;
	format Date_Received Incident_Date mmddyy10.;
	input Claim_Number Date_Received Incident_Date Airport_Code
		Airport_Name Claim_Type Claim_Site Item_Category
		Close_Amount Disposition State StateName County City;
	datalines;
2002010900105|10/09/2002|09/11/2002|LGA|LaGuardia|Passanger Property Loss|Checked Baggage|Bags|50|Approve in Full|NY|New York|Queens|New York
2002011100064|11/01/2002|10/29/2002|MCO|Orlando Intl|Property Damage|Checked Baggage|-|150.75|Deny|FL|Florida|Orange|Orlando
2002011200233|12/01/2002|11/15/2002|ATL|Hartsfield-Jackson|Passanger Property Loss/Personal Injury|Checkpoint|Electronics|220|Settle|GA|Georgia|Fulton|Atlanta
2003020500011|05/02/2003|04/28/2003|LAX|Los Angeles Intl|Passanger Property Loss|Checked Baggage|Jewelry and Watches|999.99|Approve in Full|CA|California|Los Angeles|Los Angeles
2003030100077|01/03/2003|.|ORD|Chicago O'Hare|Property Damage/Personal Injury|Checkpoint|-|0|Deny|IL|Illinois|Cook|Chicago
2004040100019|10/04/2004|03/20/2004|SFO|San Francisco Intl|Passanger Property Loss|Checked Baggage|Computer|450|losed :Contractor Claim|CA|California|San Mateo|San Francisco
2005050600044|06/05/2005|05/30/2005|JFK|John F Kennedy Intl|Passanger Property Loss|Motor Vehicle|-|75.5|Closed :Canceled|NY|New York|Queens|New York
2006060700055|07/06/2006|06/25/2006|BOS|Logan Intl|Property Damage|Checked Baggage|Bags|.|Approve in Full|MA|Massachusetts|Suffolk|Boston
2007070800066|08/07/2007|07/29/2007|DFW|Dallas Fort Worth|-|-|-|.|Deny|TX|Texas|Tarrant|Dallas
2008080900077|09/08/2008|08/22/2008|DEN|Denver Intl|Passanger Property Injur|Checked Baggage|Electronics|320|Settle|CO|Colorado|Denver|Denver
2009091000088|10/09/2009|09/18/2009|SEA|Seattle-Tacoma|Property Damage|Checkpoint|Bags|60|Approve in Full|WA|Washington|King|Seattle
2010101100099|11/10/2010|10/05/2010|PHX|Phoenix Sky Harbor|Passanger Property Loss|Checked Baggage|Clothing|25|Deny|AZ|Arizona|Maricopa|Phoenix
2011020200100|02/02/2011|01/18/2011|MIA|Miami Intl|Property Damage|Checked Baggage|-|180|Settle|FL|Florida|Miami-Dade|Miami
2012030300111|03/03/2012|02/18/2012|IAH|George Bush Intl|Passanger Property Loss|Checked Baggage|Bags|90|Approve in Full|TX|Texas|Harris|Houston
2013040400122|04/04/2013|04/01/2013|LAS|McCarran Intl|Property Damage|Checkpoint|Electronics|540|Deny|NV|Nevada|Clark|Las Vegas
2014050500133|05/05/2014|04/20/2014|MSP|Minneapolis-St Paul|Passanger Property Loss|Checked Baggage|-|110|Settle|MN|Minnesota|Hennepin|Minneapolis
2015060600144|06/06/2015|05/28/2015|DTW|Detroit Metro|Property Damage|Checked Baggage|Bags|65|Approve in Full|MI|Michigan|Wayne|Detroit
2016070700155|07/07/2016|06/30/2016|PHL|Philadelphia Intl|Passanger Property Loss|Checked Baggage|Jewelry and Watches|410|Deny|PA|Pennsylvania|Philadelphia|Philadelphia
2017080800166|08/08/2017|07/22/2017|CLT|Charlotte Douglas|Property Damage|Checkpoint|-|95|Settle|NC|North Carolina|Mecklenburg|Charlotte
2002010900105|10/09/2002|09/11/2002|LGA|LaGuardia|Passanger Property Loss|Checked Baggage|Bags|50|Approve in Full|NY|New York|Queens|New York
;
run;

/*Exploring Data*/
/*viewing top 50 rows in the tabel*/
proc print data=tsa.claims (obs=50);
run;
/*high level view of tabel*/
proc contents data=tsa.claims varnum;
run;

/*looking at columns*/
proc freq data=tsa.claims;
	tables claim_site disposition claim_type date_received incident_date / nocum nopercent;
	format date_received incident_date year4.;
run;

/*Preparing Data*/

/*Removing duplicates*/
proc sort data=tsa.claims out=tsa.claims_noDups noduprecs dupout=tsa.duplicates;
	by _all_;
run;

/*Cleaning Data*/
data tsa.claims_cleaned;
	set tsa.claims_nodups;
	if Claim_Site in ('-',' ') then Claim_Site="unknown";
	if Disposition in ('-',' ') then Disposition="unknown";
		else if Disposition="losed :Contractor Claim" then Disposition="Closed:Contractor Claim";
		else if Disposition="Closed :Canceled" then Disposition="Closed:Canceled";
	if Claim_Type in ('-',' ') then Claim_Type="unknown";
		else if Claim_Type="Passanger Property Loss/Personal Injur" then Claim_Type="Passanger Property Loss";
		else if Claim_Type="Passanger Property Loss/Personal Injury" then Claim_Type="Passanger Property Loss";
		else if Claim_Type="Property Damage/Personal Injury" then Claim_Type="Property Damage";
	State=upcase(State);
	StateName=propcase(StateName);
	if(Incident_Date>Date_Received or
		Date_Received=. or
		Incident_Date=. or
		year(Incident_Date)<2002 or
		year(Incident_Date)>2017 or
		year(Date_Received)<2002 or
		year(Date_Received)>2017) then Date_Issues="Needs Review";
	format Incident_Date Date_Received date9. Close_Ammount dollar20.2;
	label Airport_Code="Airport Code"
		Airport_Name="Airport Name"
		Claim_Number="Claim Number"
		Claim_Site="Claim Site"
		Claim_Type="Claim Type"
		Close_Amount="Close Amount"
		Date_Issues="Date Issues"
		Date_Received="Date Received"
		Incident_Date="Incident Date"
		Item_Category="Item Category";
	drop County City;
run;

proc freq data=tsa.claims_cleaned order=freq;
	tables claim_site disposition claim_type Date_Issues / nocum nopercent;
run;

/*Questions in this project*/
/*How many date issues are there in total*/
proc freq data=tsa.claims_cleaned;
	tables Date_Issues / nocum nopercent;
run;

/*How many claims per year of Incident date are there in the data*/
proc freq data=tsa.claims_cleaned;
	tables Incident_Date / nocum nopercent;
	format Incident_Date year4.;
	where Date_Issues is null;
run;

/*What are the frequency values for claim type,claim site and disposition for a selected state.*/
%let state=California;

proc freq data=tsa.claims_cleaned order=freq;
	tables Claim_type Claim_Site Disposition / nocum nopercent;
	where StateName="&state" and Date_Issues is null;
run;

/*What is mean minimum maximum and sum of close amount for a selected state*/
proc means data=tsa.claims_cleaned mean min max sum maxdec=2;
	var Close_Amount;
	where StateName="&state" and Date_Issues is null;
run;
