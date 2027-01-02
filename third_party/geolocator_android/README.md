# geolocator_android (without Google Play Services)

Copy of [geolocator_android](https://pub.dev/packages/geolocator_android) 5.2.1 by Baseflow (MIT, see `LICENSE`),
changed so that Eureka contains only free software:

- `FusedLocationClient.java` and the `play-services-location` dependency are removed; Android's own `LocationManager` is always used.
- For low accuracy on Android 11 and older, the network provider is preferred over GPS.

`pubspec.yaml` of the app points here with `dependency_overrides`.
