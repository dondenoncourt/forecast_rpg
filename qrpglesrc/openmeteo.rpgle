**FREE
//  This is a JSON-based web service consumer for the web
//  service provided by the CUST001R example.
//                              Scott Klement, Sept 11, 2018
//
//  - Uses a green-screen display
//  - Uses DATA-INTO to read JSON
//  - Uses DATA-GEN to create JSON
//  - Uses HTTPAPI to consume the service
//
//  Before Compiling:
//   - install HTTPAPI (current version preferred)
//   - install YAJL
//   - make sure both HTTPAPI and YAJL are found in your *LIBL
//   - Update BASEURL constant with the correct URL for
//       your environment.
//
//  To Compile:
//  *> CRTDSPF FILE(CUST002D) SRCFILE(QDDSSRC)
//  *> CRTBNDRPG CUST002R SRCFILE(QRPGLESRC) DBGVIEW(*LIST)
//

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
loadWeather();


// -------------------------------------------------------------------
//   loadWeather(): 
//  Returnss *ON if successful, *OFF if an error occured
// -------------------------------------------------------------------
dcl-proc loadWeather;
   dcl-pi *n ind;
   end-pi;

   dcl-s jsonData varchar(100000);
   dcl-s err int(10);
   dcl-s errMsg varchar(500);

   dcl-s requestUrl varchar(200);

   requestUrl = BASEURL + '/search?name=23192&count=10&language=en&format=json&countryCode=US';
   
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