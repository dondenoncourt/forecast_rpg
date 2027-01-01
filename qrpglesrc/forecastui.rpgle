**free
// Requires HTTPAPI and YAJL in *LIBL; geocoding accepts place names or postal codes.
ctl-opt dftactgrp(*no) actgrp(*new)
        bnddir('LIBHTTP/HTTPAPI')
        option(*srcstmt:*nodebugio:*noshowcpy);

/INCLUDE HTTPAPI_H

dcl-s sflRrn packed(4:0) inz(0);

dcl-f FORECAST workstn indds(DspfInds) sfile(SFL01: sflRrn);

//dcl-ds indicatorDs;
  // indicators ind dim(99) pos(1);
//end-ds;

dcl-ds DspfInds len(99);
  Exit       ind pos(3);
  Cancel     ind pos(12);
  SflDspCtl  ind pos(32);
  SflDsp     ind pos(31);
  SflClr     ind pos(30);
  SflEnd     ind pos(33);
end-ds;


dcl-c JOB_CCSID 0;

dcl-ds geoResult_t qualified template;
   latitude  packed(11:8);
   longitude packed(11:8);
end-ds;

dcl-ds geoResponse_t qualified template;
   num_results int(10);
   results     likeds(geoResult_t) dim(10);
end-ds;

dcl-ds weatherResponse_t qualified template;
   dcl-ds current;
      time varchar(20);
   end-ds;
   dcl-ds hourly;
      num_time                      int(10);
      time                          varchar(20) dim(50);
      num_temperature_2m            int(10);
      temperature_2m                packed(5:1) dim(50);
      num_relative_humidity_2m      int(10);
      relative_humidity_2m          int(10) dim(50);
   end-ds;
end-ds;

dcl-s latitude    packed(11:8);
dcl-s longitude   packed(11:8);
dcl-s statusText  varchar(60);
dcl-s rowCount    int(10) inz(0);

http_setCCSIDs(1208: JOB_CCSID);
clearSubfile();
statusText = 'Enter a city or postal code, then press Enter.';

dou *off;
   Exit = *off;
   displayScreen();

   if Exit = *on;
      leave;
   endif;

   clearSubfile();
   rowCount = 0;

   if %trim(ADDRESS) = *blanks;
      statusText = 'Enter a city or postal code to search.';
      iter;
   endif;

   if not lookupLocation(ADDRESS: latitude: longitude: statusText);
      iter;
   endif;

   if not loadForecast(latitude: longitude: rowCount: statusText);
      rowCount = 0;
      iter;
   endif;

   statusText = 'Next 3 forecast hours loaded.';
enddo;

*inlr = *on;
return;

dcl-proc clearSubfile;
   sflRrn = 0;
   SflClr = *on;
   SflDsp = *off;
   SflDspCtl = *on;
   write CTL01;
   SflClr = *off;
end-proc;

dcl-proc displayScreen;
   if rowCount > 0;
      SflDsp = *on;
   else;
      SflDsp = *off;
   endif;

   SflDspCtl = *on;
   SflEnd = *off;
   write CMD01;
   exfmt CTL01;
end-proc;

dcl-proc lookupLocation;
   dcl-pi *n ind;
      address   char(50) const;
      latitude  packed(11:8);
      longitude packed(11:8);
      message   varchar(60);
   end-pi;

   dcl-s jsonData varchar(100000);
   dcl-s url      varchar(32767);
   dcl-ds response likeds(geoResponse_t);

   url = 'http://geocoding-api.open-meteo.com/v1/search?name=' +
         http_urlEncode(%trim(address)) +
         '&count=1&language=en&format=json';

   clear response;
   monitor;
      jsonData = http_string('GET': url);
      data-into response
         %data(jsonData : 'case=convert countprefix=num_ allowextra=yes')
         %parser('YAJLINTO');
   on-error;
      message = 'Location lookup failed: ' + %trim(http_error());
      return *off;
   endmon;

   if response.num_results < 1;
      message = 'No match found. Try a city or postal code.';
      return *off;
   endif;

   latitude = response.results(1).latitude;
   longitude = response.results(1).longitude;
   return *on;
end-proc;

dcl-proc loadForecast;
   dcl-pi *n ind;
      latitude  packed(11:8) const;
      longitude packed(11:8) const;
      rowsLoaded int(10);
      message    varchar(60);
   end-pi;

   dcl-s jsonData   varchar(100000);
   dcl-s url        varchar(32767);
   dcl-s startIndex int(10) inz(0);
   dcl-s i          int(10);
   dcl-s hourIndex  int(10);
   dcl-ds response likeds(weatherResponse_t);
   dcl-s hour        int(10);
   dcl-s hour12 packed(2:0);
   dcl-s period char(2);

   rowsLoaded = 0;
   startIndex = 0;
   url = 'http://api.open-meteo.com/v1/forecast?latitude=' +
         %trim(%char(latitude)) +
         '&longitude=' + %trim(%char(longitude)) +
         '&temperature_unit=fahrenheit' +
         '&current=temperature_2m' +
         '&hourly=temperature_2m,relative_humidity_2m' +
         '&timezone=auto&forecast_days=2';

   clear response;
   monitor;
      jsonData = http_string('GET': url);
      data-into response
         %data(jsonData : 'case=convert countprefix=num_ allowextra=yes')
         %parser('YAJLINTO');
   on-error;
      message = 'Forecast request failed: ' + %trim(http_error());
      return *off;
   endmon;

   if response.hourly.num_time < 1 or
      %trim(response.current.time) = *blanks;
      message = 'The weather service returned no hourly forecast.';
      return *off;
   endif;

   for i = 1 to response.hourly.num_time;
      if response.hourly.time(i) >= response.current.time;
         startIndex = i;
         leave;
      endif;
   endfor;

   if startIndex = 0 or
      startIndex + 2 > response.hourly.num_time or
      startIndex + 2 > response.hourly.num_temperature_2m or
      startIndex + 2 > response.hourly.num_relative_humidity_2m;
      message = 'Fewer than 3 future forecast hours are available.';
      return *off;
   endif;

   for i = 0 to 7;
      hourIndex = startIndex + i;
      hour = %int(%subst(response.hourly.time(hourIndex): 12: 2));
      if hour <= 12;
         hour12 = hour;
         if hour12 = 0;
            hour12 = 12;
         endif;
         period = 'AM';
      else;
         hour12 = hour - 12;
         period = 'PM';
      endif;

      AMPM = %editc(hour12: 'Z') + ' ' + period;

      TEMP = response.hourly.temperature_2m(hourIndex);
      HUMIDITY = %char(response.hourly.relative_humidity_2m(hourIndex)) + '%';
      sflRrn = sflRrn + 1;
      write SFL01;
      rowsLoaded = rowsLoaded + 1;
   endfor;

   return *on;
end-proc;
