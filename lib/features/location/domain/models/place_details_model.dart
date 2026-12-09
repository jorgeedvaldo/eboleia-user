class PlaceDetailsModel {
  String? responseCode;
  String? message;
  int? totalSize;
  int? limit;
  int? offset;
  Data? data;
  List<String>? errors;

  PlaceDetailsModel(
      {this.responseCode,
        this.message,
        this.totalSize,
        this.limit,
        this.offset,
        this.data,
        this.errors});

  PlaceDetailsModel.fromJson(Map<String, dynamic> json) {
    responseCode = json['response_code']?.toString();
    message = json['message']?.toString();
    totalSize = int.tryParse(json['total_size'].toString());
    limit = int.tryParse(json['limit'].toString());
    offset = int.tryParse(json['offset'].toString());
    data = json['data'] is Map<String, dynamic> ? Data.fromJson(json['data']) : null;
    errors = _stringList(json['errors']);
  }

}

class Data {
  String? name;
  String? id;
  List<String>? types;
  String? formattedAddress;
  List<AddressComponents>? addressComponents;
  Location? location;
  Viewport? viewport;
  String? googleMapsUri;
  int? utcOffsetMinutes;
  String? adrFormatAddress;
  String? iconMaskBaseUri;
  String? iconBackgroundColor;
  DisplayName? displayName;
  String? shortFormattedAddress;
  List<Photos>? photos;
  bool? pureServiceAreaBusiness;
  GoogleMapsLinks? googleMapsLinks;
  TimeZone? timeZone;

  Data(
      {this.name,
        this.id,
        this.types,
        this.formattedAddress,
        this.addressComponents,
        this.location,
        this.viewport,
        this.googleMapsUri,
        this.utcOffsetMinutes,
        this.adrFormatAddress,
        this.iconMaskBaseUri,
        this.iconBackgroundColor,
        this.displayName,
        this.shortFormattedAddress,
        this.photos,
        this.pureServiceAreaBusiness,
        this.googleMapsLinks,
        this.timeZone});

  Data.fromJson(Map<String, dynamic> json) {
    name = json['name']?.toString();
    id = json['id']?.toString();
    types = _stringList(json['types']);
    formattedAddress = json['formattedAddress']?.toString();
    if (json['addressComponents'] is List) {
      addressComponents = <AddressComponents>[];
      json['addressComponents'].forEach((v) {
        addressComponents!.add(AddressComponents.fromJson(v));
      });
    }
    location = json['location'] is Map<String, dynamic>
        ? Location.fromJson(json['location'])
        : null;
    viewport = json['viewport'] is Map<String, dynamic>
        ? Viewport.fromJson(json['viewport'])
        : null;
    googleMapsUri = json['googleMapsUri']?.toString();
    utcOffsetMinutes = int.tryParse(json['utcOffsetMinutes'].toString());
    adrFormatAddress = json['adrFormatAddress']?.toString();
    iconMaskBaseUri = json['iconMaskBaseUri']?.toString();
    iconBackgroundColor = json['iconBackgroundColor']?.toString();
    displayName = json['displayName'] is Map<String, dynamic>
        ? DisplayName.fromJson(json['displayName'])
        : null;
    shortFormattedAddress = json['shortFormattedAddress']?.toString();
    if (json['photos'] is List) {
      photos = <Photos>[];
      json['photos'].forEach((v) {
        photos!.add(Photos.fromJson(v));
      });
    }
    pureServiceAreaBusiness = json['pureServiceAreaBusiness'] != null ? (bool.tryParse(json['pureServiceAreaBusiness'].toString()) ?? (json['pureServiceAreaBusiness'].toString() == '1')) : null;
    googleMapsLinks = json['googleMapsLinks'] is Map<String, dynamic>
        ? GoogleMapsLinks.fromJson(json['googleMapsLinks'])
        : null;
    timeZone = json['timeZone'] is Map<String, dynamic>
        ? TimeZone.fromJson(json['timeZone'])
        : null;
  }


}

class AddressComponents {
  String? longText;
  String? shortText;
  List<String>? types;
  String? languageCode;

  AddressComponents(
      {this.longText, this.shortText, this.types, this.languageCode});

  AddressComponents.fromJson(Map<String, dynamic> json) {
    longText = json['longText']?.toString();
    shortText = json['shortText']?.toString();
    types = _stringList(json['types']);
    languageCode = json['languageCode']?.toString();
  }

}

class Location {
  double? latitude;
  double? longitude;

  Location({this.latitude, this.longitude});

  Location.fromJson(Map<String, dynamic> json) {
    latitude = double.tryParse(json['latitude'].toString());
    longitude = double.tryParse(json['longitude'].toString());
  }

}

class Viewport {
  Location? low;
  Location? high;

  Viewport({this.low, this.high});

  Viewport.fromJson(Map<String, dynamic> json) {
    low = json['low'] is Map<String, dynamic> ? Location.fromJson(json['low']) : null;
    high = json['high'] is Map<String, dynamic> ? Location.fromJson(json['high']) : null;
  }

}

class DisplayName {
  String? text;
  String? languageCode;

  DisplayName({this.text, this.languageCode});

  DisplayName.fromJson(Map<String, dynamic> json) {
    text = json['text']?.toString();
    languageCode = json['languageCode']?.toString();
  }

}

class Photos {
  String? name;
  int? widthPx;
  int? heightPx;
  List<AuthorAttributions>? authorAttributions;
  String? flagContentUri;
  String? googleMapsUri;

  Photos(
      {this.name,
        this.widthPx,
        this.heightPx,
        this.authorAttributions,
        this.flagContentUri,
        this.googleMapsUri});

  Photos.fromJson(Map<String, dynamic> json) {
    name = json['name']?.toString();
    widthPx = int.tryParse(json['widthPx'].toString());
    heightPx = int.tryParse(json['heightPx'].toString());
    if (json['authorAttributions'] is List) {
      authorAttributions = <AuthorAttributions>[];
      json['authorAttributions'].forEach((v) {
        authorAttributions!.add(AuthorAttributions.fromJson(v));
      });
    }
    flagContentUri = json['flagContentUri']?.toString();
    googleMapsUri = json['googleMapsUri']?.toString();
  }

}

class AuthorAttributions {
  String? displayName;
  String? uri;
  String? photoUri;

  AuthorAttributions({this.displayName, this.uri, this.photoUri});

  AuthorAttributions.fromJson(Map<String, dynamic> json) {
    displayName = json['displayName']?.toString();
    uri = json['uri']?.toString();
    photoUri = json['photoUri']?.toString();
  }

}

class GoogleMapsLinks {
  String? directionsUri;
  String? placeUri;
  String? photosUri;

  GoogleMapsLinks({this.directionsUri, this.placeUri, this.photosUri});

  GoogleMapsLinks.fromJson(Map<String, dynamic> json) {
    directionsUri = json['directionsUri']?.toString();
    placeUri = json['placeUri']?.toString();
    photosUri = json['photosUri']?.toString();
  }

}

class TimeZone {
  String? id;

  TimeZone({this.id});

  TimeZone.fromJson(Map<String, dynamic> json) {
    id = json['id']?.toString();
  }

}

/// A list of strings from [value], or null when it is missing or not a list (Google's
/// responses omit empty lists).
List<String>? _stringList(dynamic value) => value is List ? value.map((e) => e.toString()).toList() : null;
