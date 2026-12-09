import 'dart:convert';
import 'dart:developer';
import 'package:file_picker/file_picker.dart';
import 'package:get/get_connect/http/src/request/request.dart';
import 'package:ride_sharing_user_app/data/error_response.dart';
import 'package:path/path.dart';
import 'package:ride_sharing_user_app/features/address/domain/models/address_model.dart';
import 'package:ride_sharing_user_app/helper/display_helper.dart';
import 'package:ride_sharing_user_app/util/app_constants.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

class ApiClient extends GetxService {
  final String appBaseUrl;
  final SharedPreferences sharedPreferences;
  static final String noInternetMessage = 'connection_to_api_server_failed'.tr;
  final int timeoutInSeconds = 30;

  late String token;
  late Map<String, String> _mainHeaders;

  /// One shared client for every request so connections are kept alive and
  /// reused instead of opening a new socket/TLS handshake per call.
  final http.Client _client = http.Client();

  /// Response bodies larger than this are decoded on a background isolate.
  static const int _isolateDecodeThresholdBytes = 50 * 1024;

  /// Sent on every request so the server knows whether the app is on screen and can skip the
  /// push for an event the socket already delivered (docs/realtime-contract.md, section 1).
  /// Older servers ignore it.
  static const String appStateHeader = 'X-App-State';
  static const String appStateForeground = 'foreground';
  static const String appStateBackground = 'background';
  String _appState = appStateForeground;

  /// When the last request left the app; the foreground heartbeat only fires when nothing
  /// else was sent recently.
  DateTime? _lastRequestAt;
  DateTime? get lastRequestAt => _lastRequestAt;

  /// Updates the X-App-State header of every following request.
  void setAppForeground(bool isForeground) {
    _appState = isForeground ? appStateForeground : appStateBackground;
    _mainHeaders[appStateHeader] = _appState;
  }

  /// [headers] or the main headers, and notes the request time.
  Map<String, String> _headersFor(Map<String, String>? headers) {
    _lastRequestAt = DateTime.now();
    return headers ?? _mainHeaders;
  }

  ApiClient({required this.appBaseUrl, required this.sharedPreferences}) {
    token = sharedPreferences.getString(AppConstants.token) ?? '';
    customPrint('Token: $token');
    Address? address;
    try {
      address = Address.fromJson(jsonDecode(sharedPreferences.getString(AppConstants.userAddress)!));
      customPrint(address.toJson().toString());
    // ignore: empty_catches
    }catch(e) {}
    updateHeader(token, address);
  }

  void updateHeader(String token, Address? address, {String? zoneId}) {
    Map<String, String> header = {};
    if(address != null) {
      header.addAll({'zoneId': address.zoneId.toString()});
    }
    if(zoneId != null){
      header.addAll({'zoneId': zoneId});
    }
    header.addAll({
      'Content-Type': 'application/json; charset=UTF-8',
      'Accept' : 'application/json',
      AppConstants.localization: sharedPreferences.getString(AppConstants.languageCode) ?? AppConstants.languages[0].languageCode,
      'Authorization': 'Bearer $token',
      appStateHeader: _appState,
    });
    if (kDebugMode) {
      print('====> API Call: Zone: ${address?.zoneId ?? ''}');
    }

    _mainHeaders = header;
  }

  Future<Response> getData(String uri, {Map<String, dynamic>? query, Map<String, String>? headers}) async {
    try {
      if(kDebugMode) {
        print('====> API Call: $uri\nHeader: $_mainHeaders');
      }
      http.Response response = await _client.get(
        Uri.parse(appBaseUrl+uri),
        headers: _headersFor(headers),
      ).timeout(Duration(seconds: timeoutInSeconds));
      return await handleResponse(response, uri);
    } catch (e) {
      return Response(statusCode: 1, statusText: noInternetMessage);
    }
  }

  /// The main headers plus [extra] (extra wins), for calls that need one more header.
  Map<String, String> headersWith(Map<String, String> extra) => {..._mainHeaders, ...extra};

  static const String _etagKeyPrefix = 'etag_';
  static const String _etagBodyKeyPrefix = 'etag_body_';

  /// GET for rarely changing data (configuration, reason lists, payment methods): sends the ETag
  /// of the copy saved last time and, when the server answers 304 Not Modified, returns that copy
  /// as a 200 response. Endpoints without an ETag behave like [getData].
  Future<Response> getDataWithEtag(String uri) async {
    final String? cachedEtag = sharedPreferences.getString('$_etagKeyPrefix$uri');
    final String? cachedBody = sharedPreferences.getString('$_etagBodyKeyPrefix$uri');
    final bool hasCache = cachedEtag != null && cachedBody != null;

    final Response response = await getData(uri, headers: hasCache ? headersWith({'If-None-Match': cachedEtag}) : null);

    if(response.statusCode == 304) {
      if(hasCache) {
        try {
          return Response(statusCode: 200, body: jsonDecode(cachedBody), bodyString: cachedBody, headers: response.headers);
        } catch (_) {}
      }
      // No usable saved copy: drop it and fetch the full response once (no If-None-Match, so no 304).
      await clearEtagCache(uri);
      return getData(uri);
    }

    final String? etag = response.headers?['etag'];
    if(response.statusCode == 200 && etag != null && etag.isNotEmpty && response.bodyString != null) {
      await sharedPreferences.setString('$_etagKeyPrefix$uri', etag);
      await sharedPreferences.setString('$_etagBodyKeyPrefix$uri', response.bodyString!);
    }
    return response;
  }

  Future<void> clearEtagCache(String uri) async {
    await sharedPreferences.remove('$_etagKeyPrefix$uri');
    await sharedPreferences.remove('$_etagBodyKeyPrefix$uri');
  }

  Future<Response> postData(String uri, dynamic body, {Map<String, String>? headers}) async {
    try {
      if(kDebugMode) {
        print('====> API Call: $uri\nHeader: $_mainHeaders');
        print('====> API Body: $body');
      }
      http.Response response = await _client.post(
        Uri.parse(appBaseUrl+uri),
        body: jsonEncode(body),
        headers: _headersFor(headers),
      ).timeout(Duration(seconds: timeoutInSeconds));
      return await handleResponse(response, uri);
    } catch (e) {
      return Response(statusCode: 1, statusText: noInternetMessage);
    }
  }

  /// Multipart uploads can be large, so they get a longer timeout than plain requests.
  static const int multipartTimeoutInSeconds = 60;

  Future<Response> postMultipartDataConversation(
      String? uri,
      Map<String, String> body,
      List<MultipartBody>? multipartBody,
      {Map<String, String>? headers,PlatformFile? otherFile}) async {
    try {
      if(kDebugMode) {
        print('====> API Call: $uri\nHeader: $_mainHeaders');
        print('====> API Body: $body with ${multipartBody?.length ?? 0} picture');
      }
      http.MultipartRequest request = http.MultipartRequest('POST', Uri.parse(appBaseUrl+uri!));
      request.headers.addAll(_headersFor(headers));

      if(otherFile != null) {
        String fileExtension = extension(otherFile.name).replaceFirst('.', '').toLowerCase();
        bool isAudio = AppConstants.allowedAudioExtensionsForFile.contains(fileExtension);
        final Uint8List bytes = await otherFile.readAsBytes();
        request.files.add(http.MultipartFile.fromBytes(
          isAudio ? 'voice_message' : 'files[${multipartBody?.length ?? 0}]', bytes, filename: basename(otherFile.name),
        ));
      }
      if(multipartBody!=null){
        for(MultipartBody multipart in multipartBody) {
          if(multipart.file != null) {
            final Uint8List bytes = await multipart.file!.readAsBytes();
            request.files.add(http.MultipartFile.fromBytes(
              multipart.key, bytes, filename:'${DateTime.now().toString()}.png',
            ));
          }
        }
      }
      request.fields.addAll(body);
      // The timeout only covers waiting for the response headers; reading the body is not
      // capped, so a large upload on a slow link is not cut off part-way.
      final http.StreamedResponse streamedResponse = await _client.send(request)
          .timeout(const Duration(seconds: multipartTimeoutInSeconds));
      http.Response response = await http.Response.fromStream(streamedResponse);
      return await handleResponse(response, uri);
    } catch (e) {
      return Response(statusCode: 1, statusText: noInternetMessage);
    }
  }


  Future<Response> postMultipartData(
      String uri,
      Map<String, String> body,
      MultipartBody profile,
      List<MultipartBody> multipartBody,
      {Map<String, String>? headers, Map<String, String>? additionalData}
      ) async {
    try {
      if(kDebugMode) {
        print('====> API Call: $uri\nHeader: $_mainHeaders');
        print('====> API Body: $body with ${multipartBody.length} picture and ${profile.key}');
        print('====> additional Data: $additionalData');
      }
      http.MultipartRequest request = http.MultipartRequest('POST', Uri.parse(appBaseUrl+uri));
      request.headers.addAll(_headersFor(headers));
      if(profile.file != null) {
        final Uint8List bytes = await profile.file!.readAsBytes();
        request.files.add(http.MultipartFile.fromBytes(
          profile.key, bytes, filename: '${DateTime.now().toString()}.png',
        ));
      }

      for(MultipartBody multipart in multipartBody) {
        if(multipart.file != null) {
          final Uint8List bytes = await multipart.file!.readAsBytes();
          request.files.add(http.MultipartFile.fromBytes(
            multipart.key, bytes, filename: multipart.file?.path.split('/').last,
          ));
        }
      }

      if(additionalData != null){
        request.fields.addAll(additionalData);
      }

      request.fields.addAll(body);
      // The timeout only covers waiting for the response headers; reading the body is not
      // capped, so a large upload on a slow link is not cut off part-way.
      final http.StreamedResponse streamedResponse = await _client.send(request)
          .timeout(const Duration(seconds: multipartTimeoutInSeconds));
      http.Response response = await http.Response.fromStream(streamedResponse);
      return await handleResponse(response, uri);

    } catch (e) {
      return Response(statusCode: 1, statusText: noInternetMessage);
    }
  }

  Future<Response> putData(String uri, dynamic body, {Map<String, String>? headers}) async {
    try {
      if(kDebugMode) {
        print('====> API Call: $uri\nHeader: $_mainHeaders');
        print('====> API Body: $body');
      }
      http.Response response = await _client.put(
        Uri.parse(appBaseUrl+uri),
        body: jsonEncode(body),
        headers: _headersFor(headers),
      ).timeout(Duration(seconds: timeoutInSeconds));
      return await handleResponse(response, uri);
    } catch (e) {
      return Response(statusCode: 1, statusText: noInternetMessage);
    }
  }

  Future<Response> deleteData(String uri, {Map<String, String>? headers}) async {
    try {
      if(kDebugMode) {
        print('====> API Call: $uri\nHeader: $_mainHeaders');
      }
      http.Response response = await _client.delete(
        Uri.parse(appBaseUrl+uri),
        headers: _headersFor(headers),
      ).timeout(Duration(seconds: timeoutInSeconds));
      return await handleResponse(response, uri);
    } catch (e) {
      return Response(statusCode: 1, statusText: noInternetMessage);
    }
  }

  @override
  void onClose() {
    _client.close();
    super.onClose();
  }

  Future<Response> handleResponse(http.Response response, String uri) async {
    dynamic body;
    try {
      body = response.bodyBytes.length > _isolateDecodeThresholdBytes
          ? await compute(_decodeJson, response.body)
          : jsonDecode(response.body);
    // ignore: empty_catches
    }catch(e) {}
    Response localResponse = Response(
      body: body ?? response.body, bodyString: response.body.toString(),
      request: Request(headers: response.request!.headers, method: response.request!.method, url: response.request!.url),
      headers: response.headers, statusCode: response.statusCode, statusText: response.reasonPhrase,
    );
    // Any 2xx is a success (e.g. 201 Created / 204 No Content with an empty body). 304 Not Modified
    // has no body by design and is passed through as is, so getDataWithEtag can serve its saved copy.
    final int statusCode = localResponse.statusCode ?? 0;
    final bool isSuccess = (statusCode >= 200 && statusCode < 300) || statusCode == 304;
    if(!isSuccess && localResponse.body != null && localResponse.body is !String) {
      if(localResponse.body.toString().startsWith('{errors: [{code:')) {
        ErrorResponse errorResponse = ErrorResponse.fromJson(localResponse.body);
        localResponse = Response(statusCode: localResponse.statusCode, body: localResponse.body, statusText: errorResponse.errors![0].message);
      }else if(localResponse.body.toString().startsWith('{message')) {
        localResponse = Response(statusCode: localResponse.statusCode, body: localResponse.body, statusText: localResponse.body['message']);
      }
    }else if(!isSuccess && localResponse.body == null) {
      localResponse = Response(statusCode: 0, statusText: noInternetMessage);
    }

    if(kDebugMode) {
      log('====> API Response: [${localResponse.statusCode}] $uri\n${localResponse.body}');
    }

    return localResponse;
  }
}

dynamic _decodeJson(String source) => jsonDecode(source);

class MultipartBody {
  String key;
  XFile? file;

  MultipartBody(this.key, this.file);
}
