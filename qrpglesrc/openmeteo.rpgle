**FREE
//  This is a JSON-based web service consumer for the web
//
//  - Uses DATA-INTO to read JSON
//  - Uses DATA-GEN to create JSON
//  - Uses HTTPAPI to consume the service
//
//  Before Compiling:
//   - install HTTPAPI (current version preferred)
//   - install YAJL
//   - make sure both HTTPAPI and YAJL are found in your *LIBL
//
//  To Compile:
//  *> CRTBNDRPG openmeteo SRCFILE(QRPGLESRC) DBGVIEW(*LIST)

ctl-opt dftactgrp(*no) actgrp(*new)
        bnddir('LIBHTTP/HTTPAPI')
        option(*srcstmt:*nodebugio:*noshowcpy);

/INCLUDE HTTPAPI_H
// /INCLUDE LIBHTTP/QRPGLESRC,HTTPAPI_H

dcl-c BASEURL 'http://geocoding-api.open-meteo.com/v1';
dcl-c JOB_CCSID 0;

dcl-ds geoResult_t qualified template;
   id             packed(10:0);
   name           varchar(100);
   latitude       packed(11:8);
   longitude      packed(11:8);
   elevation      packed(9:2);
   feature_code   varchar(10);
   country_code   varchar(2);
   admin1_id      packed(10:0);
   admin2_id      packed(10:0);
   timezone       varchar(50);
   num_postcodes  int(10);
   postcodes      varchar(20) dim(10);
   country_id     packed(10:0);
   country        varchar(100);
   admin1         varchar(100);
   admin2         varchar(100);
end-ds;

dcl-ds geoDocument_t qualified template;
   num_results       int(10);
   results           likeds(geoResult_t) dim(10);
   generationtime_ms packed(9:6);
end-ds;

dcl-ds geoResponse likeds(geoDocument_t) dim(1);

*inlr = *on;

http_debug(*on);
http_setCCSIDs(1208: JOB_CCSID);

// make the GET here
// and return
search();
weather();



// -------------------------------------------------------------------
//   search(): 
//  Returnss *ON if successful, *OFF if an error occured
// -------------------------------------------------------------------
dcl-proc search;
   dcl-pi *n ind;
   end-pi;

   dcl-s jsonData varchar(100000);
   dcl-s err int(10);
   dcl-s errMsg varchar(500);

   monitor;
      jsonData = http_string( 'GET': BASEURL + 
               '/search?name=23192&count=10&language=en&format=json&countryCode=US');

      errMsg = *blanks;
      err = 0;
   on-error;
      errMsg = http_error(err);
   endmon;

   data-into geoResponse
    %data(jsonData : 'case=convert countprefix=num_')
      %parser('YAJLINTO');

   return *on;
end-proc;

dcl-proc weather;
   dcl-pi *n ;
   end-pi;
// https://api.open-meteo.com/v1/forecast?latitude=40.7128&longitude=-74.0060&temperature_unit=fahrenheit&wind_speed_unit=mph&precipitation_unit=inch&current=temperature_2m,weather_code,relative_humidity_2m&hourly=temperature_2m,weather_code,precipitation_probability&timezone=auto&forecast_days=1

// TODO pass lat/long
//           constant for days
//           constands for the _2m stuff

   dcl-ds weatherResponse qualified;
      latitude              packed(9:6);
      longitude             packed(10:6);
      generationtime_ms     float(8);
      utc_offset_seconds    int(10);
      timezone              varchar(50);
      timezone_abbreviation varchar(10);
      elevation             packed(7:1);

      dcl-ds current_units;
         time               varchar(20);
         interval           varchar(20);
         temperature_2m     varchar(10);
         weather_code       varchar(20);
         relative_humidity_2m varchar(10);
      end-ds;

      dcl-ds current;
         time               varchar(20);
         interval           int(10);
         temperature_2m     packed(5:1);
         weather_code       int(10);
         relative_humidity_2m int(10);
      end-ds;

      dcl-ds hourly_units;
         time                     varchar(20);
         temperature_2m           varchar(10);
         weather_code             varchar(20);
         precipitation_probability varchar(10);
      end-ds;

     dcl-ds hourly;
         num_time                     int(10);
         time                         varchar(20) dim(24);
         num_temperature_2m           int(10);
         temperature_2m               packed(5:1) dim(24);
         num_weather_code             int(10);
        weather_code                 int(10) dim(24);
         num_precipitation_probability int(10);
         precipitation_probability   int(10) dim(24);
      end-ds;
   end-ds;

   dcl-s jsonData varchar(2500);
   dcl-s err int(10);
   dcl-s errMsg varchar(500);

   monitor;
      jsonData = http_string( 'GET': 'http://api.open-meteo.com/v1/forecast' + 
         '?latitude=40.7128' + 
         '&longitude=-74.0060' +
         '&temperature_unit=fahrenheit' + 
         '&wind_speed_unit=mph' + 
         '&precipitation_unit=inch&' +
         '&current=temperature_2m,weather_code,relative_humidity_2m' + 
         '&hourly=temperature_2m,weather_code,precipitation_probability' +
         '&timezone=auto'+ 
         '&forecast_days=1');

      errMsg = *blanks;
      err = 0;
   on-error;
      errMsg = http_error(err);
   endmon;

   data-into weatherResponse
      %data(jsonData : 'case=convert countprefix=num_')
      %parser('YAJLINTO');

   dsply weatherResponse.current.temperature_2m;
   
   errMsg = *blanks; // added as a no op for debugging
end-proc;
