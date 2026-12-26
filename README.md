# forecast_rpg

# README

This a sample rails application. It displays the weather based on user entry of address. 

* Ruby version
3.4.3

* Rails version
8.0.4

The user enters a full address and the current conditions are displayed
![UI invokes Forecast API](/public/forecast-UI-API-called.png)

The user requests an address with the same zip code within a 30 minute window, and the Rails' cached data is used and the forecast API is not invoked

The JSON data is cached via the integrated [Rails cache](https://guides.rubyonrails.org/v2.3.9/caching_with_rails.html#:~:text=ActionController::Base.,updated_at%20timestamp%20(if%20available).)

* How to run the test suite

`rspec spec`

* Services 

The `ForcastService` class uses the 
[Open-Meteo](https://open-meteo.com/en/docs?hourly=#api_documentation)
Weather Forecast API. It is free for non-commerical use.
The API requires a longitude and latitude which are retrieved from the address via [geocoding](https://open-meteo.com/en/docs/geocoding-api)

* test page:
http://localhost:3000/forecast

